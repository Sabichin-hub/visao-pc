#!/usr/bin/env python3
"""Parar Agente - botao flutuante de emergencia do Olhos e Maos.

Pillula flutuante no canto inferior direito (como a pillula "A pensar"):
circulo vermelho com X + legenda "Parar Agente". Um clique para ja as
acoes do agente (mata o processo do agente; rato/teclado param na hora).
Quando o agente esta parado, a pillula fica verde "Ligar Agente" e um
clique volta a arranca-lo pela tarefa OlhosEMaos.

Tecla global: Ctrl+Alt+P (tambem no atalho do ambiente de trabalho).
Arrastar a pillula move-a; clique sem arrastar para/liga.
Botao direito: menu (Parar/Ligar, Fechar botao).

Uso:
  parar_agente.py          abre a pillula flutuante (instancia unica)
  parar_agente.py parar    para o agente ja (atalho/tecla)
  parar_agente.py ligar    arranca o agente pela tarefa OlhosEMaos
  parar_agente.py alternar para se estiver a correr, liga se estiver parado

Nao altera o olhos_maos.py: fala com o agente por 127.0.0.1:18765
(token local) e, para parar a meio de uma acao, termina esse processo.
"""
import ctypes
import json
import os
import socket
import subprocess
import sys
import threading
import time
from datetime import datetime

ROOT = os.path.dirname(os.path.abspath(__file__))
# Trava persistente (Wagner 2026-12-26): parar nao e so matar o processo.
# Sem este ficheiro, qualquer tarefa/subagente que chamasse OlhosEMaos
# voltava a arrancar o agente segundos depois do clique em Parar.
# O agente recusa arrancar/operar enquanto a trava existir; so o Ligar
# explicito (pillula verde / Ctrl+Alt+P / comando ligar) a remove.
STOPPED_FILE = os.path.join(ROOT, "agente-parado.json")
TOKEN_FILE = os.path.join(ROOT, "token.txt")
LOG = os.path.join(ROOT, "olhos-maos.log")
HOST, PORT = "127.0.0.1", 18765
TASK_AGENT = "OlhosEMaos"
HOTKEY_TEXT = "Ctrl+Alt+P"
CREATE_NO_WINDOW = 0x08000000
VERSION = "1.2.0-menu-seguro"
# Wagner 2026-12-26: Parar Agente fechou o menu Visao PC e deixou-o sem
# acesso as Configuracoes. Causa: taskkill /T matava a ARVORE toda do
# agente; o menu/tray abertos pelo agente (launch) eram filhos dele e
# morriam juntos. Regra nova: parar mata SO o agente e os ajudantes dele
# (uia-worker/olhos_maos), nunca menu, tray, pillula ou Conexoes, e no
# fim garante que menu ou tray continuam acessiveis.
PROTECTED_MARKERS = ("menu-visao-pc", "visao-pc-tray", "uitars-tray",
                     "parar_agente.py", "conexoes-pc")
HELPER_MARKERS = ("uia-worker", "olhos_maos.py")


def log(msg):
    try:
        with open(LOG, "a", encoding="utf-8") as f:
            f.write(f"{datetime.now():%Y-%m-%d %H:%M:%S} {msg}\n")
    except Exception:
        pass


def agent_ping(timeout=2.0):
    """None se o agente nao responder; senao o dict do ping."""
    try:
        token = open(TOKEN_FILE, encoding="utf-8").read().strip()
    except Exception:
        token = ""
    try:
        with socket.create_connection((HOST, PORT), timeout=timeout) as s:
            s.settimeout(timeout)
            s.sendall(json.dumps({"cmd": "ping", "args": {},
                                  "token": token}).encode() + b"\n")
            buf = b""
            while b"\n" not in buf:
                chunk = s.recv(65536)
                if not chunk:
                    return None
                buf += chunk
        resp = json.loads(buf.split(b"\n", 1)[0].decode())
        return resp if resp.get("ok") else None
    except Exception:
        return None


def _exe_name(pid):
    kernel32 = ctypes.windll.kernel32
    h = kernel32.OpenProcess(0x1000, False, int(pid))
    if not h:
        return ""
    try:
        buf = ctypes.create_unicode_buffer(512)
        n = ctypes.c_ulong(512)
        if kernel32.QueryFullProcessImageNameW(h, 0, buf, ctypes.byref(n)):
            return os.path.basename(buf.value).lower()
        return ""
    finally:
        kernel32.CloseHandle(h)


def set_stopped_latch(origem):
    """Grava a trava ANTES de matar: nem uma corrida de rearranque passa."""
    data = {"stopped": True, "origem": origem,
            "quando": datetime.now().isoformat(timespec="seconds"),
            "regra": "so ligar explicito remove esta trava"}
    tmp = STOPPED_FILE + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    os.replace(tmp, STOPPED_FILE)
    return data


def clear_stopped_latch(origem):
    try:
        os.remove(STOPPED_FILE)
        log(f"LIGAR AGENTE ({origem}): trava de parado removida (explicito)")
        return True
    except FileNotFoundError:
        return False


def stopped_latch():
    return os.path.exists(STOPPED_FILE)


def _process_table():
    """[(pid, ppid, cmdline)] via CIM; [] se falhar (parar continua)."""
    try:
        ps = ("Get-CimInstance Win32_Process | ForEach-Object { "
              "'{0}|{1}|{2}' -f $_.ProcessId,$_.ParentProcessId,"
              "($_.CommandLine -replace '[\\r\\n|]',' ') }")
        out = subprocess.run(
            ["powershell.exe", "-NoProfile", "-Command", ps],
            capture_output=True, text=True, encoding="utf-8",
            errors="replace", timeout=20,
            creationflags=CREATE_NO_WINDOW).stdout
        rows = []
        for line in out.splitlines():
            parts = line.split("|", 2)
            if len(parts) == 3 and parts[0].strip().isdigit():
                rows.append((int(parts[0]), int(parts[1] or 0),
                             parts[2].lower()))
        return rows
    except Exception:
        return []


def _descendants(rows, root_pid):
    children = {}
    for pid, ppid, cmd in rows:
        children.setdefault(ppid, []).append((pid, cmd))
    found, stack = [], [root_pid]
    while stack:
        for pid, cmd in children.get(stack.pop(), []):
            found.append((pid, cmd))
            stack.append(pid)
    return found


def kill_agent_only(pid):
    """Mata o agente e os ajudantes dele. NUNCA /T: menu/tray abertos
    pelo agente sao filhos dele e tem de sobreviver ao Parar."""
    rows = _process_table()
    killed, spared = [], []
    for dpid, cmd in _descendants(rows, pid):
        if any(m in cmd for m in PROTECTED_MARKERS):
            spared.append(dpid)
        elif any(m in cmd for m in HELPER_MARKERS):
            subprocess.run(["taskkill", "/PID", str(dpid), "/F"],
                           capture_output=True,
                           creationflags=CREATE_NO_WINDOW)
            killed.append(dpid)
    subprocess.run(["taskkill", "/PID", str(pid), "/F"],
                   capture_output=True, creationflags=CREATE_NO_WINDOW)
    killed.append(pid)
    if spared:
        log(f"PARAR AGENTE: menu/tray preservados (pids {spared})")
    return killed, spared


def _menu_or_tray_running(rows=None):
    rows = _process_table() if rows is None else rows
    return any(("menu-visao-pc" in cmd or "visao-pc-tray" in cmd)
               for _, _, cmd in rows)


def _find_tray_script():
    user = os.environ.get("USERNAME", "")
    roots = [os.path.dirname(ROOT), ROOT,
             os.path.join(os.path.expanduser("~"), "Desktop", "Visao-PC")]
    for drive in ("D:", "C:"):
        if user:
            roots.append(os.path.join(drive + os.sep, "Users", user,
                                      "Desktop", "Visao-PC"))
    for root in roots:
        for name in ("VISAO-PC-TRAY.ps1",):
            path = os.path.join(root, name)
            if os.path.isfile(path):
                return path
    return None


def ensure_menu_access():
    """Depois de parar, Configuracoes tem de continuar acessivel:
    se nem menu nem tray estiverem a correr, arranca so o tray
    (icone junto ao relogio, sem abrir janela)."""
    if _menu_or_tray_running():
        return {"menu_acessivel": True, "tray_arrancado": False}
    tray = _find_tray_script()
    if not tray:
        log("PARAR AGENTE: menu/tray ausentes e tray nao encontrado")
        return {"menu_acessivel": False, "tray_arrancado": False}
    subprocess.Popen(
        ["powershell.exe", "-NoProfile", "-WindowStyle", "Hidden",
         "-ExecutionPolicy", "Bypass", "-File", tray],
        creationflags=CREATE_NO_WINDOW | 0x00000200,  # NEW_PROCESS_GROUP
        close_fds=True)
    log(f"PARAR AGENTE: tray arrancado para manter Configuracoes ({tray})")
    return {"menu_acessivel": True, "tray_arrancado": True}


def stop_agent(origem="botao flutuante"):
    """Para ja: trava persistente + termina o processo do agente.
    E a unica forma de interromper um clique/escrita a meio, porque o
    comando 'panel stop' espera a acao atual acabar. A trava fica ate
    Wagner ligar explicitamente: tarefa/watchdog/subagente nao rearranca."""
    set_stopped_latch(origem)
    ping = agent_ping()
    if not ping:
        log(f"PARAR AGENTE ({origem}): ja parado; trava persistente ativa")
        return {"ok": True, "already_stopped": True, "latch": True,
                **ensure_menu_access()}
    pid = int(ping["pid"])
    exe = _exe_name(pid)
    if not exe.startswith("python"):
        return {"ok": False, "error": f"pid {pid} nao e python ({exe}); nao matei"}
    log(f"PARAR AGENTE ({origem}): a terminar pid {pid} v{ping.get('version')} "
        f"(so agente, sem arvore; menu/tray preservados)")
    kill_agent_only(pid)
    for _ in range(20):
        if agent_ping(timeout=0.5) is None:
            log(f"PARAR AGENTE ({origem}): agente parado; trava persistente ativa")
            return {"ok": True, "stopped_pid": pid, "latch": True,
                    **ensure_menu_access()}
        time.sleep(0.15)
    return {"ok": False, "error": "agente continua a responder apos taskkill"}


def start_agent(origem="botao flutuante"):
    """Ligar EXPLICITO de Wagner: unico caminho que remove a trava."""
    clear_stopped_latch(origem)
    if agent_ping():
        return {"ok": True, "already_running": True}
    log(f"LIGAR AGENTE ({origem}): tarefa {TASK_AGENT}")
    subprocess.run(["schtasks", "/Run", "/TN", TASK_AGENT],
                   capture_output=True, creationflags=CREATE_NO_WINDOW)
    for _ in range(40):
        ping = agent_ping(timeout=0.5)
        if ping:
            log(f"LIGAR AGENTE ({origem}): a correr pid {ping['pid']} "
                f"v{ping.get('version')}")
            return {"ok": True, "pid": ping["pid"],
                    "version": ping.get("version")}
        time.sleep(0.25)
    return {"ok": False, "error": "agente nao respondeu apos arrancar a tarefa"}


def toggle_agent(origem="botao flutuante"):
    # Com trava ativa, alternar e o ligar explicito de Wagner (pillula
    # verde/Ctrl+Alt+P). Sem trava e a correr, alternar para e trava.
    if stopped_latch():
        return start_agent(origem)
    return stop_agent(origem) if agent_ping() else start_agent(origem)


# ---------- pillula flutuante ----------
class Pill:
    W, H = 196, 54

    def __init__(self):
        import tkinter as tk
        self.tk = tk
        self.running = None      # True/False/None (a verificar)
        self.busy = False
        self._drag = None
        self._moved = False
        self._last_injected = 0.0   # clique/tecla sinteticos (VNC/agente)

        root = tk.Tk()
        self.root = root
        root.title("Parar Agente")
        root.overrideredirect(True)                 # sem moldura
        root.attributes("-topmost", True)
        root.attributes("-transparentcolor", "#ff00ff")
        root.configure(bg="#ff00ff")
        # canto inferior direito do monitor principal, acima da barra
        sw = root.winfo_screenwidth()
        sh = root.winfo_screenheight()
        root.geometry(f"{self.W}x{self.H}+{sw - self.W - 18}+{sh - self.H - 64}")

        self.canvas = tk.Canvas(root, width=self.W, height=self.H,
                                bg="#ff00ff", highlightthickness=0, bd=0)
        self.canvas.pack()
        self._draw()

        for seq, fn in (("<ButtonPress-1>", self._press),
                        ("<B1-Motion>", self._motion),
                        ("<ButtonRelease-1>", self._release),
                        ("<ButtonPress-3>", self._menu)):
            self.canvas.bind(seq, fn)

        root.update_idletasks()
        self._no_activate()
        self._hotkey_thread()
        self._injected_guard_thread()
        threading.Thread(target=self._poll, daemon=True).start()

    def _no_activate(self):
        """Nao rouba o foco nem aparece na barra de tarefas."""
        user32 = ctypes.windll.user32
        hwnd = user32.GetParent(self.root.winfo_id()) or self.root.winfo_id()
        GWL_EXSTYLE = -20
        style = user32.GetWindowLongW(hwnd, GWL_EXSTYLE)
        # WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW
        user32.SetWindowLongW(hwnd, GWL_EXSTYLE, style | 0x08000000 | 0x00000080)

    def _rounded(self, x0, y0, x1, y1, r, **kw):
        pts = [x0 + r, y0, x1 - r, y0, x1, y0, x1, y0 + r, x1, y1 - r,
               x1, y1, x1 - r, y1, x0 + r, y1, x0, y1, x0, y1 - r,
               x0, y0 + r, x0, y0]
        return self.canvas.create_polygon(pts, smooth=True, **kw)

    def _draw(self):
        c = self.canvas
        c.delete("all")
        # sombra suave + corpo da pillula (escuro, como "A pensar")
        self._rounded(3, 4, self.W - 1, self.H - 1, 24, fill="#000000")
        self._rounded(1, 1, self.W - 3, self.H - 3, 24,
                      fill="#232329", outline="#3a3a42", width=1)
        cy = self.H // 2 - 1
        if self.running is False:
            # parado: circulo verde com play -> Ligar Agente
            c.create_oval(10, cy - 16, 42, cy + 16, fill="#1d9e4b", outline="")
            c.create_polygon(22, cy - 8, 22, cy + 8, 34, cy, fill="white")
            titulo = "Ligar Agente"
        else:
            # a correr (ou a verificar): circulo vermelho com X branco
            c.create_oval(10, cy - 16, 42, cy + 16, fill="#d92323", outline="")
            c.create_line(19, cy - 7, 33, cy + 7, fill="white", width=4,
                          capstyle="round")
            c.create_line(33, cy - 7, 19, cy + 7, fill="white", width=4,
                          capstyle="round")
            titulo = "Parar Agente" if self.running else "Agente..."
        c.create_text(52, cy - 8, text=titulo, anchor="w",
                      fill="white", font=("Segoe UI", 12, "bold"))
        c.create_text(52, cy + 11, text=HOTKEY_TEXT, anchor="w",
                      fill="#9a9aa5", font=("Segoe UI", 8))

    def _set_running(self, running):
        if running != self.running:
            self.running = running
            self._draw()

    def _poll(self):
        while True:
            if not self.busy:
                running = (not stopped_latch()) and agent_ping(timeout=1.0) is not None
                self.root.after(0, self._set_running, running)
            time.sleep(2.5)

    def _toggle(self, origem="botao flutuante"):
        if self.busy:
            return
        self.busy = True

        def work():
            try:
                toggle_agent(origem)
            finally:
                running = (not stopped_latch()) and agent_ping(timeout=1.0) is not None
                self.busy = False
                self.root.after(0, self._set_running, running)
        threading.Thread(target=work, daemon=True).start()

    # arrastar move; clique sem arrastar para/liga
    def _press(self, e):
        self._drag = (e.x_root, e.y_root,
                      self.root.winfo_x(), self.root.winfo_y())
        self._moved = False

    def _motion(self, e):
        if not self._drag:
            return
        dx, dy = e.x_root - self._drag[0], e.y_root - self._drag[1]
        if abs(dx) + abs(dy) > 5:
            self._moved = True
            self.root.geometry(f"+{self._drag[2] + dx}+{self._drag[3] + dy}")

    def _release(self, e):
        if self._drag and not self._moved:
            if time.time() - self._last_injected < 1.5:
                # Clique sintetico (VNC/Olhos e Maos/UI-TARS): nao para
                # nem liga. So o clique fisico de Wagner alterna.
                log("PARAR AGENTE: clique sintetico ignorado na pillula")
            else:
                self._toggle()
        self._drag = None

    def _injected_guard_thread(self):
        """Hooks LL: marca input injetado (LLMHF_INJECTED/LLKHF_INJECTED).
        Sem isto, um agente via VNC podia clicar no verde e religar-se."""
        def loop():
            user32 = ctypes.windll.user32
            kernel32 = ctypes.windll.kernel32
            HOOKPROC = ctypes.WINFUNCTYPE(
                ctypes.c_longlong, ctypes.c_int,
                ctypes.c_ulonglong, ctypes.c_longlong)
            def mouse_proc(code, wparam, lparam):
                if code >= 0 and wparam in (0x0201, 0x0202):  # L down/up
                    flags = ctypes.cast(lparam + 12,
                                        ctypes.POINTER(ctypes.c_ulong))[0]
                    if flags & 0x3:  # INJECTED | LOWER_IL_INJECTED
                        self._last_injected = time.time()
                return user32.CallNextHookEx(None, code, wparam, lparam)
            def key_proc(code, wparam, lparam):
                if code >= 0:
                    vk = ctypes.cast(lparam,
                                     ctypes.POINTER(ctypes.c_ulong))[0]
                    flags = ctypes.cast(lparam + 8,
                                        ctypes.POINTER(ctypes.c_ulong))[0]
                    if vk == 0x50 and flags & 0x10:  # P injetado
                        self._last_injected = time.time()
                return user32.CallNextHookEx(None, code, wparam, lparam)
            self._mouse_cb = HOOKPROC(mouse_proc)
            self._key_cb = HOOKPROC(key_proc)
            hmod = kernel32.GetModuleHandleW(None)
            user32.SetWindowsHookExW(14, self._mouse_cb, hmod, 0)
            user32.SetWindowsHookExW(13, self._key_cb, hmod, 0)
            msg = ctypes.create_string_buffer(48)
            while user32.GetMessageW(msg, None, 0, 0) > 0:
                pass
        threading.Thread(target=loop, daemon=True).start()

    def _menu(self, e):
        m = self.tk.Menu(self.root, tearoff=0)
        m.add_command(label="Parar Agente" if self.running else "Ligar Agente",
                      command=self._toggle)
        m.add_separator()
        m.add_command(label="Fechar botão", command=self.root.destroy)
        m.tk_popup(e.x_root, e.y_root)

    def _hotkey_thread(self):
        """Ctrl+Alt+P global. Se o atalho do ambiente de trabalho ja tiver
        registado a tecla, o registo falha e quem trata e o atalho."""
        def loop():
            user32 = ctypes.windll.user32
            MOD_CONTROL, MOD_ALT, MOD_NOREPEAT = 0x2, 0x1, 0x4000
            if not user32.RegisterHotKey(None, 1,
                                         MOD_CONTROL | MOD_ALT | MOD_NOREPEAT,
                                         0x50):  # P
                return
            msg = ctypes.create_string_buffer(48)
            while user32.GetMessageW(msg, None, 0, 0) > 0:
                if int.from_bytes(msg[8:12], "little") == 0x0312:  # WM_HOTKEY
                    if time.time() - self._last_injected < 1.5:
                        log("PARAR AGENTE: Ctrl+Alt+P sintetico ignorado")
                    else:
                        self.root.after(0, self._toggle, "tecla Ctrl+Alt+P")
        threading.Thread(target=loop, daemon=True).start()

    def run(self):
        self.root.mainloop()


def single_instance():
    """True se esta e a primeira pillula; False se ja houver uma."""
    kernel32 = ctypes.windll.kernel32
    kernel32.CreateMutexW(None, False, "OlhosMaosPararAgentePill")
    return kernel32.GetLastError() != 183  # ERROR_ALREADY_EXISTS


def main(argv):
    cmd = argv[0].lower() if argv else ""
    if cmd in ("parar", "stop"):
        print(json.dumps(stop_agent("atalho/tecla"), ensure_ascii=False))
        return 0
    if cmd in ("ligar", "start"):
        print(json.dumps(start_agent("atalho/tecla"), ensure_ascii=False))
        return 0
    if cmd in ("alternar", "toggle"):
        print(json.dumps(toggle_agent("atalho/tecla"), ensure_ascii=False))
        return 0
    if not single_instance():
        return 0
    Pill().run()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
