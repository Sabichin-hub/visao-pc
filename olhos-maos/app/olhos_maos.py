#!/usr/bin/env python3
"""Olhos e Maos - ferramenta local para o Visão ver e controlar este PC.

Arquitetura:
  agente  - corre na sessao interativa (consola), recolhido no system tray
            por padrao, escuta JSON em 127.0.0.1:18765 (so loopback).
            Regra Wagner: painel nunca sobreposto durante controlo/captura;
            so a pedido ou brevemente depois de agir, sem tapar o alvo.
  CLI     - cliente fino, chamado por SSH: envia um comando JSON ao agente
            e imprime a resposta JSON.

Sem rede externa, sem passwords. Token local em token.txt (mesma pasta),
gerado pelo agente, exigido em cada pedido.
"""
import ctypes, ctypes.wintypes as wt, json, math, os, queue, random, secrets, shlex
import socket, subprocess, sys, threading, time
from datetime import datetime

VERSION = "2.5-minimizar-tray"
STARTED = time.time()
STATS = {"requests": 0, "cache_hits": 0, "uia_calls": 0, "uia_restarts": 0}
HANDLE_LOCK = threading.Lock()
# Padrao Wagner (2026-12-26, corrigido): rato humano so se move com
# proposito, deslizando ate ao alvo antes de clicar, hover breve e para.
# Sem movimento idle/continuo e sem vaguear enquanto processa.
MOUSE = {"human": True, "idle": False, "task_active": False}
ACTION_ACTIVE = threading.Event()   # clique/escrita a decorrer: idle espera
LAST_TRAJECTORY = []                # amostras (t,x,y) do ultimo movimento
_rng = random.Random(20261226)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
LOG = os.path.join(ROOT, "olhos-maos.log")
TOKEN_FILE = os.path.join(ROOT, "token.txt")
# Trava persistente do botao Parar Agente (Wagner 2026-12-26): enquanto
# existir, o agente recusa arrancar e recusa operar, mesmo que uma tarefa,
# watchdog ou subagente o tente rearrancar. So o Ligar explicito de Wagner
# (pillula verde/Ctrl+Alt+P, via parar_agente.py ligar) remove a trava.
STOPPED_FILE = os.path.join(ROOT, "agente-parado.json")
CAP_DIR = os.path.join(ROOT, "capturas")
HOST, PORT = "127.0.0.1", 18765
# Estado visivel no painel (pedido Wagner 2026-12-26, como na versao do
# Visao): "Olhos e Maos - Visao PC - a correr . 127.0.0.1:(porta)".
# Nunca mostrar token nem segredos, so estado + endereco local + porta real.
AGENT_STATUS = {"state": "parado", "host": HOST, "port": PORT}


def status_text():
    return (f"Olhos e Mãos - Visão PC - {AGENT_STATUS['state']} · "
            f"{AGENT_STATUS['host']}:{AGENT_STATUS['port']}")

user32 = ctypes.windll.user32
kernel32 = ctypes.windll.kernel32
psapi = ctypes.windll.psapi


def log(msg):
    line = f"{datetime.now():%Y-%m-%d %H:%M:%S} {msg}"
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(line + "\n")
    return line


# ---------- caches (invalidacao curta; qualquer acao que muda o ecra limpa) ----------
_cache = {}
_proc_cache = {}


def cache_get(key, ttl):
    hit = _cache.get(key)
    if hit and time.time() - hit[0] < ttl:
        STATS["cache_hits"] += 1
        return hit[1]
    return None


def cache_put(key, value):
    _cache[key] = (time.time(), value)
    return value


def cache_clear():
    _cache.clear()


# ---------- janelas ----------
def proc_name(pid):
    if pid in _proc_cache:
        return _proc_cache[pid]
    h = kernel32.OpenProcess(0x1000, False, pid)  # QUERY_LIMITED_INFORMATION
    if not h:
        return ""
    try:
        buf = ctypes.create_unicode_buffer(512)
        n = wt.DWORD(512)
        if kernel32.QueryFullProcessImageNameW(h, 0, buf, ctypes.byref(n)):
            name = os.path.basename(buf.value)
            _proc_cache[pid] = name
            return name
        return ""
    finally:
        kernel32.CloseHandle(h)


def list_windows(fresh=False):
    if not fresh:
        hit = cache_get("windows", 0.4)
        if hit is not None:
            return hit
    out = []
    cb_type = ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)

    def cb(hwnd, _):
        if not user32.IsWindowVisible(hwnd):
            return True
        title = ctypes.create_unicode_buffer(512)
        user32.GetWindowTextW(hwnd, title, 512)
        if not title.value.strip():
            return True
        rect = wt.RECT()
        user32.GetWindowRect(hwnd, ctypes.byref(rect))
        pid = wt.DWORD()
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
        out.append({
            "hwnd": int(hwnd), "title": title.value,
            "process": proc_name(pid.value), "pid": pid.value,
            "rect": [rect.left, rect.top, rect.right, rect.bottom],
            "minimized": bool(user32.IsIconic(hwnd)),
        })
        return True

    user32.EnumWindows(cb_type(cb), 0)
    return cache_put("windows", out)


def find_window(title_part):
    part = title_part.lower()
    for w in list_windows():
        if part in w["title"].lower():
            return w
    return None


# ---------- captura ----------
def shot(out_path=None, region=None, window=None, scale=None, fmt=None,
         quality="fast"):
    """Captura so a regiao/janela pedida. quality=fast usa PNG nivel 1
    (muito mais rapido, ficheiro maior); quality=small mantem nivel 6.
    scale=0.5 reduz para metade; fmt=jpg grava JPEG."""
    from PIL import Image, ImageGrab
    os.makedirs(CAP_DIR, exist_ok=True)
    ext = ".jpg" if (fmt or "").lower() in ("jpg", "jpeg") else ".png"
    if out_path is None:
        out_path = os.path.join(
            CAP_DIR, f"captura-{datetime.now():%Y%m%d-%H%M%S}{ext}")
    bbox = None
    if window:
        w = find_window(window)
        if not w:
            raise ValueError(f"janela nao encontrada: {window}")
        if w["minimized"]:
            raise ValueError(f"janela minimizada, sem captura util: {w['title']}")
        bbox = tuple(w["rect"])
    elif region:
        bbox = tuple(int(x) for x in region)
    img = ImageGrab.grab(bbox=bbox)
    if scale and float(scale) != 1.0:
        s = float(scale)
        img = img.resize((max(1, int(img.width * s)),
                          max(1, int(img.height * s))), Image.BILINEAR)
    if out_path.lower().endswith((".jpg", ".jpeg")):
        img.convert("RGB").save(out_path, quality=80)
    else:
        img.save(out_path, compress_level=1 if quality == "fast" else 6)
    return {"path": out_path, "size": list(img.size),
            "bbox": list(bbox) if bbox else None,
            "bytes": os.path.getsize(out_path)}


# ---------- UI Automation via PowerShell/.NET (processo persistente) ----------
# Antes: um powershell novo por pedido (~0,7-0,9 s). Agora: um worker
# PowerShell vivo com UIAutomationClient ja carregado, pedidos por stdin,
# resposta JSON + marcador. Se falhar/expirar, mata e reinicia uma vez.
PS_UIA_FUNC = r"""
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
function Invoke-Uia([string]$WindowTitle, [string]$Mode, [string]$Name) {
  $root = [System.Windows.Automation.AutomationElement]::RootElement
  $condWin = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
    [System.Windows.Automation.ControlType]::Window)
  $wins = $root.FindAll([System.Windows.Automation.TreeScope]::Children, $condWin)
  $win = $null
  foreach ($w in $wins) { if ($w.Current.Name -like "*$WindowTitle*") { $win = $w; break } }
  if (-not $win) { return (@{error="janela nao encontrada: $WindowTitle"} | ConvertTo-Json -Compress) }
  $els = $win.FindAll([System.Windows.Automation.TreeScope]::Descendants,
    [System.Windows.Automation.Condition]::TrueCondition)
  if ($Mode -eq 'controls') {
    $out = @()
    foreach ($e in $els) {
      $r = $e.Current.BoundingRectangle
      if ($e.Current.Name -or $e.Current.ClassName) {
        $out += @{name=$e.Current.Name; type=$e.Current.ControlType.ProgrammaticName;
          class=$e.Current.ClassName; rect=@([int]$r.X,[int]$r.Y,[int]($r.X+$r.Width),[int]($r.Y+$r.Height));
          enabled=$e.Current.IsEnabled}
      }
      if ($out.Count -ge 300) { break }
    }
    return (@{window=$win.Current.Name; controls=$out} | ConvertTo-Json -Compress -Depth 4)
  } elseif ($Mode -eq 'find') {
    foreach ($e in $els) {
      if ($e.Current.Name -like "*$Name*") {
        $r = $e.Current.BoundingRectangle
        return (@{window=$win.Current.Name; name=$e.Current.Name;
          type=$e.Current.ControlType.ProgrammaticName;
          rect=@([int]$r.X,[int]$r.Y,[int]($r.X+$r.Width),[int]($r.Y+$r.Height))} |
          ConvertTo-Json -Compress)
      }
    }
    return (@{error="elemento nao encontrado: $Name"} | ConvertTo-Json -Compress)
  } elseif ($Mode -eq 'value') {
    $texts = @()
    foreach ($e in $els) {
      try {
        $vp = $e.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern)
        if ($vp.Current.Value) { $texts += $vp.Current.Value }
      } catch {}
      try {
        $tp = $e.GetCurrentPattern([System.Windows.Automation.TextPattern]::Pattern)
        $t = $tp.DocumentRange.GetText(-1)
        if ($t) { $texts += $t }
      } catch {}
    }
    return (@{window=$win.Current.Name; texts=$texts} | ConvertTo-Json -Compress -Depth 3)
  }
  return (@{error="modo UIA desconhecido: $Mode"} | ConvertTo-Json -Compress)
}
Write-Output '__OM_READY__'
"""

_uia_proc = None
_uia_lines = None


def _uia_start():
    global _uia_proc, _uia_lines
    _uia_proc = subprocess.Popen(
        ["powershell", "-NoProfile", "-NoLogo", "-ExecutionPolicy", "Bypass",
         "-Command", "-"],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT, text=True, encoding="utf-8",
        errors="replace", bufsize=1)
    _uia_lines = queue.Queue()

    def reader():
        try:
            for line in _uia_proc.stdout:
                _uia_lines.put(line.rstrip("\n"))
        except Exception:
            pass
        _uia_lines.put(None)

    threading.Thread(target=reader, daemon=True).start()
    _uia_proc.stdin.write(PS_UIA_FUNC + "\n")
    _uia_proc.stdin.flush()
    deadline = time.time() + 30
    while time.time() < deadline:
        line = _uia_lines.get(timeout=max(0.1, deadline - time.time()))
        if line is None:
            raise RuntimeError("worker UIA morreu no arranque")
        if "__OM_READY__" in line:
            return
    raise RuntimeError("worker UIA nao ficou pronto em 30 s")


def _uia_call(window, mode, name, timeout=25):
    global _uia_proc
    if _uia_proc is None or _uia_proc.poll() is not None:
        _uia_start()
    esc = lambda v: str(v).replace("'", "''")
    cmd = ("try { Invoke-Uia '%s' '%s' '%s' } catch { "
           "@{error=$_.Exception.Message} | ConvertTo-Json -Compress }\n"
           "Write-Output '__OM_DONE__'\n") % (esc(window), esc(mode), esc(name))
    _uia_proc.stdin.write(cmd)
    _uia_proc.stdin.flush()
    deadline = time.time() + timeout
    last_json = None
    while time.time() < deadline:
        try:
            line = _uia_lines.get(timeout=max(0.1, deadline - time.time()))
        except queue.Empty:
            break
        if line is None:
            raise RuntimeError("worker UIA terminou a meio do pedido")
        if "__OM_DONE__" in line:
            if last_json is None:
                raise RuntimeError("UIA sem resposta JSON")
            return json.loads(last_json)
        if line.strip().startswith("{"):
            last_json = line.strip()
    raise TimeoutError(f"UIA excedeu {timeout} s ({mode} em '{window}')")


def uia(window, mode, name=""):
    ttl = 0.8 if mode == "value" else 2.0
    key = ("uia", window.lower(), mode, name.lower())
    hit = cache_get(key, ttl)
    if hit is not None:
        out = dict(hit)
        out["cached"] = True
        return out
    STATS["uia_calls"] += 1
    try:
        result = _uia_call(window, mode, name)
    except Exception:
        # worker preso/morto: mata, reinicia e tenta uma unica vez
        STATS["uia_restarts"] += 1
        try:
            if _uia_proc is not None:
                _uia_proc.kill()
        except Exception:
            pass
        globals()["_uia_proc"] = None
        result = _uia_call(window, mode, name)
    if "error" not in result:
        cache_put(key, result)
    return result


# ---------- rato e teclado (visivel, ritmo acompanhavel) ----------
def cursor_pos():
    p = wt.POINT()
    user32.GetCursorPos(ctypes.byref(p))
    return p.x, p.y


def foreground_title():
    hwnd = user32.GetForegroundWindow()
    buf = ctypes.create_unicode_buffer(512)
    user32.GetWindowTextW(hwnd, buf, 512)
    return buf.value


def _ease(t):
    # aceleracao/desaceleracao natural (ease-in-out cubico)
    return 4*t*t*t if t < 0.5 else 1 - ((-2*t + 2) ** 3) / 2


def move_smooth(x, y, fast=False):
    """Desliza ate ao alvo como humano: trajetoria curva (Bezier), ease
    in-out, duracao proporcional a distancia, micro-ajuste no fim.
    Nunca teleporta (exceto --fast expresso). Regista amostras."""
    x0, y0 = cursor_pos()
    dist = math.hypot(x - x0, y - y0)
    if fast or not MOUSE["human"] or dist < 3:
        steps = 6 if dist >= 3 else 1
        for i in range(1, steps + 1):
            user32.SetCursorPos(int(x0 + (x-x0)*i/steps),
                                int(y0 + (y-y0)*i/steps))
            time.sleep(0.01)
        LAST_TRAJECTORY[:] = [(0.0, x0, y0), (0.06, x, y)]
        return LAST_TRAJECTORY
    dur = max(0.35, min(1.15, 0.30 + dist / 1400.0))
    steps = max(14, int(dur * 60))
    # ponto de controlo deslocado perpendicularmente: curva suave, sem exagero
    mx, my = (x0 + x) / 2, (y0 + y) / 2
    if dist > 1:
        px, py = -(y - y0) / dist, (x - x0) / dist
    else:
        px, py = 0, 0
    bend = min(70.0, dist * 0.12) * (1 if _rng.random() < 0.5 else -1)
    cx, cy = mx + px * bend, my + py * bend
    t_start = time.time()
    samples = []
    for i in range(steps + 1):
        t = _ease(i / steps)
        bx = (1-t)**2 * x0 + 2*(1-t)*t * cx + t*t * x
        by = (1-t)**2 * y0 + 2*(1-t)*t * cy + t*t * y
        user32.SetCursorPos(int(bx), int(by))
        if i % 4 == 0 or i == steps:
            samples.append((round(time.time()-t_start, 3),
                            int(bx), int(by)))
        time.sleep(dur / steps)
    user32.SetCursorPos(int(x), int(y))
    LAST_TRAJECTORY[:] = samples
    return samples


def hover_pause(fast=False):
    """Hover breve e parado sobre o alvo antes de clicar."""
    time.sleep(0.08 if fast or not MOUSE["human"] else 0.35)

class _BusyMouse(threading.Thread):
    """Compatibilidade: ja nao mexe no rato enquanto processa.
    Movimento sem proposito foi desligado a pedido do Wagner."""
    def __init__(self, radius=14):
        super().__init__(daemon=True)
        self.stop_flag = threading.Event()
    def run(self):
        self.stop_flag.wait()
    def stop(self):
        self.stop_flag.set()

_idle_thread = None


def _idle_loop():
    return  # movimento continuo desligado por padrao


def set_idle(on):
    # idle/task ja nao ligam movimento continuo: rato so com proposito.
    MOUSE["idle"] = False
    return {"idle": False, "idle_movement": "desligado",
            "human": MOUSE["human"], "task_active": MOUSE["task_active"],
            "cursor": list(cursor_pos())}

def click_xy(x, y, fast=False):
    ACTION_ACTIVE.set()
    try:
        traj = move_smooth(x, y, fast)
        hover_pause(fast)
        user32.mouse_event(0x0002, 0, 0, 0, 0)  # LEFTDOWN
        time.sleep(0.05 if fast else 0.09)
        user32.mouse_event(0x0004, 0, 0, 0, 0)  # LEFTUP
        time.sleep(0.1 if fast else 0.3)
    finally:
        ACTION_ACTIVE.clear()
    cache_clear()
    return {"clicked": [x, y], "cursor": list(cursor_pos()),
            "foreground": foreground_title(),
            "trajectory_samples": traj, "human": MOUSE["human"]}


KEYS = {"enter": 0x0D, "tab": 0x09, "esc": 0x1B, "space": 0x20,
        "backspace": 0x08, "delete": 0x2E, "home": 0x24, "end": 0x23,
        "up": 0x26, "down": 0x28, "left": 0x25, "right": 0x27,
        "ctrl": 0x11, "alt": 0x12, "shift": 0x10, "win": 0x5B}


def tap(vk):
    scan = user32.MapVirtualKeyW(vk, 0)
    user32.keybd_event(vk, scan, 0, 0)
    time.sleep(0.05)
    user32.keybd_event(vk, scan, 2, 0)
    time.sleep(0.05)


def type_text(text, fast=False):
    ACTION_ACTIVE.set()
    try:
        for ch in text:
            if ch == "\n":
                tap(0x0D)
            elif ch == "\t":
                tap(0x09)
            else:
                user32.keybd_event(0, ord(ch), 0x0004, 0)
                time.sleep(0.005 if fast else 0.01)
                user32.keybd_event(0, ord(ch), 0x0004 | 0x0002, 0)
            if fast or not MOUSE["human"]:
                time.sleep(0.005 if fast else 0.012)
            else:
                # ritmo humano acompanhavel: varia, pausa em espaco/pontuacao
                d = _rng.uniform(0.028, 0.075)
                if ch in " .,;:!?":
                    d += _rng.uniform(0.05, 0.14)
                time.sleep(d)
    finally:
        ACTION_ACTIVE.clear()
    cache_clear()
    return {"typed": len(text), "foreground": foreground_title(),
            "human": MOUSE["human"]}


def press_keys(spec):
    parts = [p.strip().lower() for p in spec.split("+")]
    vks = []
    for p in parts:
        if p in KEYS:
            vks.append(KEYS[p])
        elif len(p) == 1:
            vks.append(ord(p.upper()))
        else:
            raise ValueError(f"tecla desconhecida: {p}")
    for vk in vks:
        user32.keybd_event(vk, user32.MapVirtualKeyW(vk, 0), 0, 0)
        time.sleep(0.06)
    for vk in reversed(vks):
        user32.keybd_event(vk, user32.MapVirtualKeyW(vk, 0), 2, 0)
        time.sleep(0.06)
    return {"pressed": spec}


# ---------- painel recolhido no tray ----------
class Painel:
    """Tray por padrao. O painel nunca fica sobreposto durante controlo
    ou captura: e escondido antes de cada acao e so reaparece brevemente
    depois (canto inferior direito, sem topmost) ou quando o Wagner o abre
    pelo menu do icone. Fechar/minimizar recolhe para o tray, nao para."""
    def __init__(self):
        self.lines = []
        self.lock = threading.Lock()
        self.root = None
        self.label = None
        self.status_label = None
        self.visible = False
        self.user_open = False
        self.brief_generation = 0
        self._hiding = False
        self._ready = threading.Event()

    def state(self):
        return {"mode": "tray", "visible": self.visible,
                "user_open": self.user_open, "tray": True}

    def show(self, msg):
        with self.lock:
            self.lines = (self.lines + [msg])[-8:]
        if self.root is not None:
            self.root.after(0, self._render)

    def set_status(self, state):
        AGENT_STATUS["state"] = state
        if self.root is not None:
            self.root.after(0, self._render)
        tray.update_tooltip()

    def _render(self):
        if self.status_label is not None:
            running = AGENT_STATUS["state"] == "a correr"
            self.status_label.config(
                text=status_text(),
                fg="#0a7a2f" if running else "#b00020")
            self.root.title(status_text())
        if self.label is not None:
            with self.lock:
                self.label.config(text="\n".join(self.lines))

    def _place_bottom_right(self):
        self.root.update_idletasks()
        w = max(self.root.winfo_width(), 560)
        h = max(self.root.winfo_height(), 210)
        x = max(0, self.root.winfo_screenwidth() - w - 24)
        y = max(0, self.root.winfo_screenheight() - h - 72)
        self.root.geometry(f"{w}x{h}+{x}+{y}")

    def _show_now(self, user=False, brief=False):
        self.brief_generation += 1
        gen = self.brief_generation
        self.user_open = bool(user)
        self._place_bottom_right()
        self.root.deiconify()
        self.root.lift()
        self.visible = True
        self._render()
        if brief and not user:
            self.root.after(2600, lambda: self._auto_hide(gen))

    def _auto_hide(self, gen):
        if gen == self.brief_generation and not self.user_open:
            self._hide_now()

    def _hide_now(self):
        self.brief_generation += 1
        if self.root is not None:
            self._hiding = True
            # Alpha 0 antes de withdraw: evita o painel fantasma da
            # animacao do DWM entrar na captura seguinte.
            try:
                self.root.attributes("-alpha", 0.0)
                self.root.update_idletasks()
            except Exception:
                pass
            self.root.withdraw()
            try:
                self.root.attributes("-alpha", 1.0)
            except Exception:
                pass
            self._hiding = False
        self.visible = False

    def request_show(self, user=True):
        if self.root is None:
            return self.state()
        done = threading.Event()
        def do():
            self._show_now(user=user, brief=not user)
            done.set()
        self.root.after(0, do)
        done.wait(2)
        return self.state()

    def request_hide(self):
        """Esconde e espera confirmacao: usado antes de captura/clique."""
        was = self.visible
        if self.root is None:
            return was
        done = threading.Event()
        def do():
            self._hide_now()
            done.set()
        self.root.after(0, do)
        done.wait(2)
        # dar tempo ao DWM para retirar a janela do ecra por completo
        if was:
            time.sleep(0.45)
        return was

    def show_brief(self):
        if self.root is None or self.user_open:
            return
        self.root.after(0, lambda: self._show_now(user=False, brief=True))

    def restore_user_open(self):
        if self.user_open:
            self.request_show(user=True)

    def stop_now(self):
        AGENT_STATUS["state"] = "parado"
        try:
            log(f"agente parado pelo tray · {HOST}:{PORT}")
        except Exception:
            pass
        tray.remove()
        if self.root is not None:
            self.root.destroy()
        os._exit(0)

    def request_stop(self):
        if self.root is not None:
            self.root.after(0, self.stop_now)
        else:
            self.stop_now()

    def run(self):
        import tkinter as tk
        self.root = tk.Tk()
        self.root.title(status_text())
        # Sem topmost: nunca deve ficar sobreposto ao trabalho.
        self.root.attributes("-topmost", False)
        self.root.geometry("560x210+30+30")
        self.status_label = tk.Label(
            self.root, text=status_text(),
            font=("Segoe UI", 12, "bold"))
        self.status_label.pack(anchor="w", padx=8, pady=(6, 0))
        tk.Label(self.root, text="Visão a ver/controlar este PC (registo visível)",
                 font=("Segoe UI", 10)).pack(anchor="w", padx=8, pady=2)
        self.label = tk.Label(self.root, text="", font=("Consolas", 9),
                              justify="left", anchor="nw")
        self.label.pack(fill="both", expand=True, padx=8)
        tk.Label(self.root,
                 text="Fechar/minimizar recolhe para o system tray. Parar: menu do icone.",
                 font=("Segoe UI", 9)).pack(anchor="w", padx=8, pady=(0, 6))

        def on_close():
            self.user_open = False
            self._hide_now()
            announce("painel recolhido para o system tray")

        def on_unmap(event):
            if (event.widget is self.root and self.visible
                    and not self._hiding
                    and self.root.state() == "iconic"):
                self.user_open = False
                self.root.after(0, self._hide_now)

        self.root.protocol("WM_DELETE_WINDOW", on_close)
        self.root.bind("<Unmap>", on_unmap)
        self._render()
        self.root.withdraw()  # tray por padrao, ecra livre
        self.visible = False
        self._ready.set()
        self.root.mainloop()

painel = Painel()


# ---------- icone nativo no system tray (Win32, sem dependencias) ----------
class TrayIcon:
    WM_TRAY = 0x8000 + 20  # WM_APP + 20
    ID_STATUS, ID_SHOW, ID_HIDE, ID_STOP = 1001, 1002, 1003, 1004

    class NOTIFYICONDATAW(ctypes.Structure):
        _fields_ = [
            ("cbSize", wt.DWORD), ("hWnd", wt.HWND), ("uID", wt.UINT),
            ("uFlags", wt.UINT), ("uCallbackMessage", wt.UINT),
            ("hIcon", wt.HICON), ("szTip", wt.WCHAR * 128),
            ("dwState", wt.DWORD), ("dwStateMask", wt.DWORD),
            ("szInfo", wt.WCHAR * 256), ("uTimeoutOrVersion", wt.UINT),
            ("szInfoTitle", wt.WCHAR * 64), ("dwInfoFlags", wt.DWORD),
            ("guidItem", ctypes.c_byte * 16), ("hBalloonIcon", wt.HICON),
        ]

    def __init__(self):
        self.hwnd = None
        self.nid = None
        self.thread = None
        self.ready = threading.Event()
        self.error = None
        self._wndproc = None

    def _icon_path(self):
        path = os.path.join(ROOT, "olhos-maos.ico")
        if not os.path.exists(path):
            try:
                from PIL import Image, ImageDraw
                img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
                d = ImageDraw.Draw(img)
                d.ellipse((4, 4, 60, 60), fill=(124, 58, 237, 255))
                d.ellipse((14, 20, 50, 44), fill=(255, 255, 255, 255))
                d.ellipse((25, 25, 39, 39), fill=(30, 27, 75, 255))
                d.ellipse((29, 28, 35, 34), fill=(255, 255, 255, 255))
                img.save(path, sizes=[(64, 64), (48, 48), (32, 32), (16, 16)])
            except Exception:
                return None
        return path

    def _load_icon(self):
        path = self._icon_path()
        if path:
            h = user32.LoadImageW(None, path, 1, 0, 0, 0x10)  # IMAGE_ICON, LR_LOADFROMFILE
            if h:
                return h
        return user32.LoadIconW(None, ctypes.cast(32512, wt.LPCWSTR))  # IDI_APPLICATION

    def start(self):
        if self.thread and self.thread.is_alive():
            return
        self.thread = threading.Thread(target=self._run, daemon=True,
                                       name="olhos-maos-tray")
        self.thread.start()
        self.ready.wait(5)

    def _run(self):
        try:
            shell32 = ctypes.windll.shell32
            # Assinaturas 64-bit explicitas: sem isto handles transbordam.
            user32.CreateWindowExW.argtypes = [
                wt.DWORD, wt.LPCWSTR, wt.LPCWSTR, wt.DWORD,
                ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int,
                wt.HWND, wt.HMENU, wt.HINSTANCE, wt.LPVOID]
            user32.CreateWindowExW.restype = wt.HWND
            user32.RegisterClassW.restype = wt.ATOM
            user32.LoadImageW.argtypes = [wt.HINSTANCE, wt.LPCWSTR, wt.UINT,
                                          ctypes.c_int, ctypes.c_int, wt.UINT]
            user32.LoadImageW.restype = wt.HANDLE
            user32.LoadIconW.argtypes = [wt.HINSTANCE, wt.LPCWSTR]
            user32.LoadIconW.restype = wt.HICON
            user32.CreatePopupMenu.restype = wt.HMENU
            user32.TrackPopupMenu.argtypes = [wt.HMENU, wt.UINT, ctypes.c_int,
                                              ctypes.c_int, ctypes.c_int,
                                              wt.HWND, wt.LPVOID]
            user32.TrackPopupMenu.restype = ctypes.c_int
            user32.PostMessageW.argtypes = [wt.HWND, wt.UINT, wt.WPARAM, wt.LPARAM]
            user32.DefWindowProcW.argtypes = [wt.HWND, wt.UINT, wt.WPARAM, wt.LPARAM]
            user32.DefWindowProcW.restype = ctypes.c_ssize_t
            shell32.Shell_NotifyIconW.argtypes = [wt.DWORD, ctypes.c_void_p]
            shell32.Shell_NotifyIconW.restype = wt.BOOL
            WNDPROC = ctypes.WINFUNCTYPE(
                ctypes.c_ssize_t, wt.HWND, wt.UINT, wt.WPARAM, wt.LPARAM)
            class WNDCLASSW(ctypes.Structure):
                _fields_ = [("style", wt.UINT), ("lpfnWndProc", WNDPROC),
                            ("cbClsExtra", ctypes.c_int),
                            ("cbWndExtra", ctypes.c_int),
                            ("hInstance", wt.HINSTANCE), ("hIcon", wt.HICON),
                            ("hCursor", wt.HANDLE),
                            ("hbrBackground", wt.HBRUSH),
                            ("lpszMenuName", wt.LPCWSTR),
                            ("lpszClassName", wt.LPCWSTR)]
            self._wndproc = WNDPROC(self._proc)
            wc = WNDCLASSW()
            wc.lpfnWndProc = self._wndproc
            wc.hInstance = kernel32.GetModuleHandleW(None)
            wc.lpszClassName = "OlhosMaosTrayWindow"
            user32.RegisterClassW(ctypes.byref(wc))
            self.hwnd = user32.CreateWindowExW(
                0, wc.lpszClassName, "Olhos e Mãos Tray", 0,
                0, 0, 0, 0, None, None, wc.hInstance, None)
            if not self.hwnd:
                raise OSError("CreateWindowExW falhou para o tray")
            nid = self.NOTIFYICONDATAW()
            nid.cbSize = ctypes.sizeof(nid)
            nid.hWnd = self.hwnd
            nid.uID = 1
            nid.uFlags = 0x1 | 0x2 | 0x4  # MESSAGE | ICON | TIP
            nid.uCallbackMessage = self.WM_TRAY
            nid.hIcon = self._load_icon()
            nid.szTip = status_text()[:127]
            self.nid = nid
            if not shell32.Shell_NotifyIconW(0, ctypes.byref(nid)):  # NIM_ADD
                raise OSError("Shell_NotifyIconW NIM_ADD falhou")
            self.ready.set()
            msg = wt.MSG()
            while user32.GetMessageW(ctypes.byref(msg), None, 0, 0) > 0:
                user32.TranslateMessage(ctypes.byref(msg))
                user32.DispatchMessageW(ctypes.byref(msg))
        except Exception as e:
            self.error = f"{type(e).__name__}: {e}"
            self.ready.set()
            try:
                log(f"ERRO tray: {self.error}")
            except Exception:
                pass

    def update_tooltip(self):
        if self.nid is not None and self.hwnd:
            self.nid.szTip = status_text()[:127]
            try:
                ctypes.windll.shell32.Shell_NotifyIconW(
                    1, ctypes.byref(self.nid))  # NIM_MODIFY
            except Exception:
                pass

    def remove(self):
        if self.nid is not None:
            try:
                ctypes.windll.shell32.Shell_NotifyIconW(
                    2, ctypes.byref(self.nid))  # NIM_DELETE
            except Exception:
                pass
            self.nid = None

    def show_menu(self, x=None, y=None):
        if not self.hwnd:
            return {"ok": False, "error": self.error or "tray nao pronto"}
        if x is None or y is None:
            x, y = cursor_pos()
        # WM_TRAY com lParam=WM_RBUTTONUP abre o menu na posicao dada
        user32.PostMessageW(self.hwnd, self.WM_TRAY,
                            (int(y) << 16) | (int(x) & 0xFFFF), 0x0205)
        return {"ok": True, "menu_at": [int(x), int(y)], "status": status_text()}

    def _menu(self, x, y):
        menu = user32.CreatePopupMenu()
        MF_STRING, MF_DISABLED, MF_GRAYED, MF_SEPARATOR = 0, 2, 1, 0x800
        user32.AppendMenuW(menu, MF_STRING | MF_DISABLED | MF_GRAYED,
                           self.ID_STATUS, status_text())
        user32.AppendMenuW(menu, MF_SEPARATOR, 0, None)
        user32.AppendMenuW(menu, MF_STRING, self.ID_SHOW, "Mostrar painel")
        user32.AppendMenuW(menu, MF_STRING, self.ID_HIDE, "Ocultar")
        user32.AppendMenuW(menu, MF_SEPARATOR, 0, None)
        user32.AppendMenuW(menu, MF_STRING, self.ID_STOP, "Parar")
        user32.SetForegroundWindow(self.hwnd)
        cmd = user32.TrackPopupMenu(
            menu, 0x0100 | 0x0002, x, y, 0, self.hwnd, None)  # RETURNCMD|RIGHTBUTTON
        user32.PostMessageW(self.hwnd, 0, 0, 0)
        user32.DestroyMenu(menu)
        if cmd == self.ID_SHOW:
            painel.request_show(user=True)
            announce("painel mostrado pelo menu do tray")
        elif cmd == self.ID_HIDE:
            painel.user_open = False
            painel.request_hide()
            announce("painel ocultado pelo menu do tray")
        elif cmd == self.ID_STOP:
            painel.request_stop()

    def _proc(self, hwnd, msg, wparam, lparam):
        if msg == self.WM_TRAY:
            event = lparam & 0xFFFF
            if event == 0x0205:  # WM_RBUTTONUP
                x = ctypes.c_short(wparam & 0xFFFF).value
                y = ctypes.c_short((wparam >> 16) & 0xFFFF).value
                if x <= 0 and y <= 0:
                    x, y = cursor_pos()
                self._menu(x, y)
            elif event == 0x0203:  # WM_LBUTTONDBLCLK
                painel.request_show(user=True)
            return 0
        if msg == 0x0010:  # WM_CLOSE
            self.remove()
            user32.DestroyWindow(hwnd)
            return 0
        return user32.DefWindowProcW(hwnd, msg, wparam, lparam)


tray = TrayIcon()


def announce(msg):
    line = log(msg)
    painel.show(line)
    return line


# ---------- agente ----------
def stopped_latch():
    return os.path.exists(STOPPED_FILE)


def handle(req):
    cmd = req.get("cmd")
    a = req.get("args", {})
    STATS["requests"] += 1
    if stopped_latch() and cmd not in ("ping", "stats", "log"):
        # Parado por Wagner: nao operar, nem se este processo tiver sido
        # rearrancado por tarefa/subagente com a trava ativa.
        return {"ok": False, "stopped_by_user": True,
                "error": "agente parado por Wagner (trava ativa); "
                         "so o Ligar explicito o volta a ativar"}
    if cmd == "ping":
        return {"ok": True, "agent": "olhos-e-maos", "version": VERSION,
                "status": status_text(), "state": AGENT_STATUS["state"],
                "address": f"{AGENT_STATUS['host']}:{AGENT_STATUS['port']}",
                "pid": os.getpid(),
                "session": kernel32.WTSGetActiveConsoleSessionId(),
                "uptime_s": round(time.time() - STARTED, 1), "mouse": dict(MOUSE),
                "panel": painel.state(), "tray_error": tray.error,
                "cursor": list(cursor_pos())}
    if cmd == "stats":
        return {"ok": True, "version": VERSION, "status": status_text(),
                "state": AGENT_STATUS["state"],
                "address": f"{AGENT_STATUS['host']}:{AGENT_STATUS['port']}",
                **STATS,
                "cache_entries": len(_cache),
                "uia_worker_pid": _uia_proc.pid if _uia_proc else None,
                "uptime_s": round(time.time() - STARTED, 1), "mouse": dict(MOUSE),
                "panel": painel.state(), "tray_error": tray.error}
    if cmd == "batch":
        results = []
        for item in a.get("items", []):
            t0 = time.perf_counter()
            try:
                r = handle({"cmd": item.get("cmd"), "args": item.get("args", {})})
            except Exception as e:
                r = {"ok": False, "error": f"{type(e).__name__}: {e}"}
            r["cmd"] = item.get("cmd")
            r["ms"] = round((time.perf_counter() - t0) * 1000, 1)
            results.append(r)
            if not r.get("ok") and a.get("stop_on_error"):
                break
        return {"ok": all(r.get("ok") for r in results), "results": results}
    if cmd == "windows":
        announce("listar janelas")
        return {"ok": True, "windows": list_windows()}
    if cmd == "shot":
        announce(f"capturar ecra {a}")
        # Captura exclui o painel (ja escondido pelo wrapper de acoes);
        # excecao: captura explicita da janela do painel, a pedido.
        explicit_panel = bool(a.get("window")) and (
            "olhos e" in str(a["window"]).lower()
            or "127.0.0.1" in str(a["window"]))
        if explicit_panel:
            painel.request_show(user=True)
            time.sleep(0.25)
        try:
            result = shot(a.get("out"), a.get("region"), a.get("window"),
                          a.get("scale"), a.get("format"),
                          a.get("quality", "fast"))
        finally:
            if explicit_panel:
                painel.user_open = False
                painel.request_hide()
        return {"ok": True, "panel_excluded": not explicit_panel,
                "panel_visible_during_shot": explicit_panel, **result}
    if cmd == "controls":
        announce(f"ler controlos de '{a['window']}'")
        return {"ok": True, **uia(a["window"], "controls")}
    if cmd == "value":
        announce(f"ler texto de '{a['window']}'")
        return {"ok": True, **uia(a["window"], "value")}
    if cmd == "focus":
        w = find_window(a["window"])
        if not w:
            raise ValueError(f"janela nao encontrada: {a['window']}")
        announce(f"trazer para a frente: {w['title']}")
        if w["minimized"]:
            user32.ShowWindow(w["hwnd"], 9)  # SW_RESTORE
        user32.SetForegroundWindow(w["hwnd"])
        t0 = time.time()
        verified = False
        while time.time() - t0 < 0.8:
            if user32.GetForegroundWindow() == w["hwnd"]:
                verified = True
                break
            time.sleep(0.05)
        cache_clear()
        return {"ok": True, "focused": w["title"], "verified": verified,
                "waited_ms": round((time.time() - t0) * 1000)}
    if cmd == "minimize":
        w = find_window(a["window"])
        if not w:
            raise ValueError(f"janela nao encontrada: {a['window']}")
        announce(f"minimizar apenas: {w['title']}")
        user32.ShowWindow(w["hwnd"], 6)  # SW_MINIMIZE, nao fecha
        time.sleep(0.4)
        cache_clear()
        w2 = find_window(a["window"])
        return {"ok": True, "minimized_window": w["title"],
                "minimized": bool(w2 and w2["minimized"]),
                "foreground": foreground_title()}
    if cmd == "click-name":
        el = uia(a["window"], "find", a["name"])
        if "error" in el:
            raise ValueError(el["error"])
        x = (el["rect"][0] + el["rect"][2]) // 2
        y = (el["rect"][1] + el["rect"][3]) // 2
        announce(f"clicar em '{el['name']}' ({el['type']}) em {x},{y}")
        return {"ok": True, "element": el, **click_xy(x, y, bool(a.get("fast")))}
    if cmd == "click-xy":
        announce(f"clicar em {a['x']},{a['y']}")
        return {"ok": True, **click_xy(int(a["x"]), int(a["y"]), bool(a.get("fast")))}
    if cmd == "type":
        announce(f"escrever {len(a['text'])} caracteres")
        return {"ok": True, **type_text(a["text"], bool(a.get("fast")))}
    if cmd == "key":
        announce(f"teclas {a['keys']}")
        r = press_keys(a["keys"])
        cache_clear()
        return {"ok": True, **r, "foreground": foreground_title()}
    if cmd == "open":
        announce(f"abrir {a['program']}")
        before = {w["hwnd"]: w["title"] for w in list_windows(fresh=True)}
        subprocess.Popen(a["program"], shell=True)
        t0 = time.time()
        new = None
        while time.time() - t0 < 4:
            time.sleep(0.15)
            fresh = list_windows(fresh=True)
            cand = [w for w in fresh
                    if w["hwnd"] not in before
                    or before[w["hwnd"]] != w["title"]]
            if cand:
                new = cand[0]["title"]
                break
        cache_clear()
        return {"ok": True, "opened": a["program"], "new_window": new,
                "waited_ms": round((time.time() - t0) * 1000)}
    if cmd == "mouse":
        mode = str(a.get("mode", "")).lower()
        if mode in ("human", "humano", "on"):
            MOUSE["human"] = True
        elif mode in ("fast", "off", "rapido"):
            MOUSE["human"] = False
        announce(f"rato humano={'ligado' if MOUSE['human'] else 'desligado'}")
        return {"ok": True, **set_idle(MOUSE["idle"])}
    if cmd == "idle":
        on = str(a.get("mode", "")).lower() in ("on", "ligar", "sim", "true")
        announce("movimento continuo desligado: rato so com proposito")
        return {"ok": True, **set_idle(on)}
    if cmd == "task":
        on = str(a.get("mode", "")).lower() in ("start", "inicio", "on")
        MOUSE["task_active"] = on
        announce(f"tarefa {'ativa: rato move-se so ate aos alvos' if on else 'terminada: rato para'}")
        return {"ok": True, **set_idle(False)}
    if cmd == "move":
        announce(f"mover rato para {a['x']},{a['y']}")
        ACTION_ACTIVE.set()
        try:
            traj = move_smooth(int(a["x"]), int(a["y"]), bool(a.get("fast")))
        finally:
            ACTION_ACTIVE.clear()
        return {"ok": True, "cursor": list(cursor_pos()),
                "trajectory_samples": traj, "human": MOUSE["human"]}
    if cmd == "hover":
        secs = max(0.2, min(10.0, float(a.get("seconds", 1.5))))
        announce(f"hover visivel {secs} s")
        time.sleep(secs)  # hover breve e parado, sem vaguear
        return {"ok": True, "hovered_s": secs, "cursor": list(cursor_pos())}
    if cmd in ("panel", "tray"):
        mode = str(a.get("mode", "status")).lower()
        if mode in ("show", "mostrar", "open", "abrir"):
            announce("painel mostrado a pedido")
            return {"ok": True, "panel": painel.request_show(user=True),
                    "status": status_text()}
        if mode in ("hide", "ocultar", "minimize", "minimizar"):
            painel.user_open = False
            was = painel.request_hide()
            announce("painel recolhido para o system tray")
            return {"ok": True, "was_visible": was, "panel": painel.state(),
                    "status": status_text()}
        if mode in ("menu",):
            x = a.get("x"); y = a.get("y")
            return {"panel": painel.state(), **tray.show_menu(x, y)}
        if mode in ("stop", "parar"):
            announce("parar pedido pelo comando panel stop")
            threading.Timer(0.2, painel.request_stop).start()
            return {"ok": True, "stopping": True, "status": status_text()}
        return {"ok": True, "panel": painel.state(), "status": status_text(),
                "tray_error": tray.error}
    if cmd == "log":
        with open(LOG, "rb") as f:
            f.seek(0, 2)
            f.seek(max(0, f.tell() - 65536))
            tail = f.read().decode("utf-8", "replace")
        return {"ok": True, "log": tail.splitlines()[-30:]}
    raise ValueError(f"comando desconhecido: {cmd}")


def serve():
    if stopped_latch():
        log("ARRANQUE RECUSADO: trava de parado ativa (Wagner parou o agente); so o Ligar explicito remove a trava")
        return
    os.makedirs(CAP_DIR, exist_ok=True)
    if not os.path.exists(TOKEN_FILE):
        with open(TOKEN_FILE, "w") as f:
            f.write(secrets.token_hex(16))
    token = open(TOKEN_FILE).read().strip()
    srv = socket.socket()
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind((HOST, PORT))
    srv.listen(5)
    AGENT_STATUS["port"] = srv.getsockname()[1]  # porta real em escuta
    painel.set_status("a correr")
    tray.start()
    announce(f"{status_text()} (pid={os.getpid()}) · tray por padrao, painel recolhido")

    def serve_conn(conn):
        # ligacao reutilizavel: varios pedidos JSON-lines na mesma ligacao
        buf = b""
        with conn:
            while True:
                while b"\n" not in buf:
                    chunk = conn.recv(262144)
                    if not chunk:
                        return
                    buf += chunk
                line, buf = buf.split(b"\n", 1)
                if not line.strip():
                    continue
                try:
                    req = json.loads(line.decode())
                    if req.get("token") != token:
                        raise ValueError("token invalido")
                    busy = None
                    cmd_name = req.get("cmd")
                    # Regra Wagner: painel nunca sobreposto durante
                    # controlo/captura. Esconder antes de qualquer acao
                    # (exceto leitura de estado/log e comandos do painel),
                    # mostrar brevemente depois, sem tapar o alvo.
                    passive = cmd_name in ("ping", "stats", "log",
                                           "panel", "tray", "task",
                                           "idle", "mouse")
                    # Trava unica sobre esconder+agir+repor: sem isto,
                    # uma acao simultanea podia repor o painel a meio de
                    # uma captura de outra ligacao.
                    lock_needed = cmd_name not in ("ping", "stats", "log")
                    if lock_needed:
                        HANDLE_LOCK.acquire()
                    try:
                        was_visible = False
                        user_open_before = painel.user_open
                        if not passive:
                            was_visible = painel.request_hide()
                        # Sem _BusyMouse: nada de vaguear enquanto processa.
                        resp = handle(req)
                        if not passive and isinstance(resp, dict):
                            resp.setdefault("panel_hidden_during_action", True)
                            resp.setdefault("panel_was_visible", was_visible)
                            if user_open_before:
                                painel.restore_user_open()
                            # Sem reaparecer breve: so tray durante o
                            # video/trabalho, painel so a pedido.
                    finally:
                        if lock_needed:
                            HANDLE_LOCK.release()
                except Exception as e:
                    resp = {"ok": False, "error": f"{type(e).__name__}: {e}"}
                    announce(f"ERRO {resp['error']}")
                conn.sendall(json.dumps(resp, ensure_ascii=False).encode() + b"\n")

    def loop():
        while True:
            conn, _ = srv.accept()
            threading.Thread(target=serve_conn, args=(conn,),
                             daemon=True).start()

    threading.Thread(target=loop, daemon=True).start()
    painel.run()


# ---------- CLI ----------
def parse_command(argv):
    """Um comando CLI -> (cmd, args). Compativel com a v1 + opcoes novas."""
    cmd, rest = argv[0], list(argv[1:])
    args = {}
    if "--fast" in rest:
        args["fast"] = True
        rest.remove("--fast")
    if cmd == "shot":
        i = 0
        while i < len(rest):
            if rest[i] == "--window":
                args["window"] = rest[i + 1]; i += 2
            elif rest[i] == "--region":
                args["region"] = [int(x) for x in rest[i + 1].split(",")]; i += 2
            elif rest[i] == "--scale":
                args["scale"] = float(rest[i + 1]); i += 2
            elif rest[i] == "--format":
                args["format"] = rest[i + 1]; i += 2
            elif rest[i] == "--quality":
                args["quality"] = rest[i + 1]; i += 2
            else:
                args["out"] = rest[i]; i += 1
    elif cmd in ("controls", "value", "focus", "minimize"):
        args["window"] = " ".join(rest)
    elif cmd == "click-name":
        args["window"], args["name"] = rest[0], " ".join(rest[1:])
    elif cmd == "click-xy":
        args["x"], args["y"] = int(rest[0]), int(rest[1])
    elif cmd == "type":
        args["text"] = " ".join(rest)
    elif cmd == "key":
        args["keys"] = rest[0]
    elif cmd == "open":
        args["program"] = " ".join(rest)
    elif cmd in ("mouse", "idle", "task", "panel", "tray"):
        args["mode"] = rest[0] if rest else ""
    elif cmd == "move":
        args["x"], args["y"] = int(rest[0]), int(rest[1])
    elif cmd == "hover":
        args["seconds"] = float(rest[0]) if rest else 1.5
    return cmd, args


def send_requests(requests, timeout):
    """Varios pedidos numa so ligacao reutilizada (keepalive)."""
    token = open(TOKEN_FILE).read().strip() if os.path.exists(TOKEN_FILE) else ""
    try:
        s = socket.create_connection((HOST, PORT), timeout=timeout)
    except OSError as e:
        raise SystemExit(json.dumps(
            {"ok": False, "error": f"agente nao responde em {HOST}:{PORT}: {e}. "
             "Arranca a tarefa OlhosEMaos na sessao interativa."},
            ensure_ascii=False))
    s.settimeout(timeout)
    out, buf = [], b""
    with s:
        for cmd, args in requests:
            t0 = time.perf_counter()
            s.sendall(json.dumps({"cmd": cmd, "args": args,
                                  "token": token}).encode() + b"\n")
            while b"\n" not in buf:
                try:
                    chunk = s.recv(262144)
                except socket.timeout:
                    raise SystemExit(json.dumps(
                        {"ok": False, "error": f"timeout de {timeout} s no "
                         f"comando '{cmd}'"}, ensure_ascii=False))
                if not chunk:
                    raise SystemExit(json.dumps(
                        {"ok": False, "error": "agente fechou a ligacao"},
                        ensure_ascii=False))
                buf += chunk
            line, buf = buf.split(b"\n", 1)
            resp = json.loads(line.decode())
            resp["ms"] = round((time.perf_counter() - t0) * 1000, 1)
            out.append(resp)
    return out


def cli(argv):
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    except Exception:
        pass
    if not argv:
        print(__doc__)
        print("Novos: stats | batch cmd... ;; cmd... | shot --scale 0.5 "
              "--format jpg --quality fast|small | --fast | --timeout N")
        print("Rato humano (padrao): mouse human|fast | idle on|off | "
              "task start|stop | move X Y | hover [segundos]")
        print("Tray (padrao, ecra livre): panel show|hide|menu|status|stop")
        return 2
    timeout = 30
    if argv[0] == "--timeout":
        timeout, argv = float(argv[1]), argv[2:]
    if argv[0] == "batch":
        # batch ping ;; windows ;; controls "Titulo"  (uma ligacao, um arranque)
        groups, cur = [], []
        for tok in argv[1:]:
            if tok == ";;":
                groups.append(cur); cur = []
            else:
                cur.append(tok)
        groups.append(cur)
        requests = [parse_command(g) for g in groups if g]
        resps = send_requests(requests, timeout)
        print(json.dumps(resps, ensure_ascii=False, indent=1))
        return 0 if all(r.get("ok") for r in resps) else 1
    resp = send_requests([parse_command(argv)], timeout)[0]
    print(json.dumps(resp, ensure_ascii=False, indent=1))
    return 0 if resp.get("ok") else 1


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "agent":
        serve()
    else:
        sys.exit(cli(sys.argv[1:]))
