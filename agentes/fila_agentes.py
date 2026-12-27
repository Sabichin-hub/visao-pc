#!/usr/bin/env python3
"""Fila de agentes locais local (PC simples, sem grafica).

Plano aprovado pelo Wagner (2026-12-26): Coordenação local agentes
locais; Visao entra com poder grafico quando preciso.

Regras desta fila:
- Agentes PENSAM/PREPARAM em paralelo (threads, CPU leve, cache).
- So UM usa o rato real de cada vez: todos os pedidos ao Olhos e Maos
  passam por uma fila unica (RatoUnico, 1 worker). Cliques nunca se
  sobrepoem; espera e execucao ficam registadas por agente.
- Painel Olhos e Maos so no tray; rato so se move quando agir
  (idle desligado na v2.5). Nada de vaguear.
- Registo por agente: logs/<agente>.txt + REGISTO-FILA.txt +
  relatorio-fila.json com tempos e prova de serializacao do rato.
- Tudo local, sem tokens de geracao. Liga a equipa de video existente
  (editor_ia.py: realizador/montador/audio/texto/revisor, MLT editavel).

Uso: python fila_agentes.py anuncio.json saida/
"""
import concurrent.futures as cf
import json, os, queue, socket, subprocess, sys, threading, time
import editor_ia as E

OLHOS_DIR = os.environ.get("VISAO_OLHOS_DIR", os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "olhos-maos"))
SHOTCUT = os.environ.get("SHOTCUT_EXE", os.path.join(os.path.expanduser("~"), "ShotcutPortable", "Shotcut", "shotcut.exe"))

# ---------- cliente Olhos e Maos (loopback, token local nunca registado) ----------
def _token():
    for p in (os.path.join(OLHOS_DIR, "token.txt"),
              os.path.join(OLHOS_DIR, "app", "token.txt")):
        if os.path.exists(p):
            return open(p, encoding="utf-8").read().strip()
    raise FileNotFoundError("token.txt do Olhos e Maos nao encontrado")

def olhos(cmd, args=None, timeout=60):
    req = {"cmd": cmd, "args": args or {}, "token": _token()}
    with socket.create_connection(("127.0.0.1", 18765), timeout=timeout) as s:
        s.settimeout(timeout)
        s.sendall(json.dumps(req).encode() + b"\n")
        buf = b""
        while b"\n" not in buf:
            chunk = s.recv(262144)
            if not chunk:
                raise ConnectionError("Olhos e Maos fechou a ligacao")
            buf += chunk
    return json.loads(buf.split(b"\n", 1)[0].decode())

# ---------- fila unica do rato real ----------
class RatoUnico:
    """Um so worker executa pedidos ao Olhos e Maos, um de cada vez."""
    def __init__(self, log):
        self.q = queue.Queue()
        self.log = log
        self.registos = []
        self._ativos = 0
        self.max_simultaneos = 0
        self._lock = threading.Lock()
        self.worker = threading.Thread(target=self._loop, name="RatoUnico",
                                       daemon=True)
        self.worker.start()

    def _loop(self):
        while True:
            item = self.q.get()
            if item is None:
                return
            agente, descricao, cmd, args, fut, t_fila = item
            t0 = time.perf_counter()
            with self._lock:
                self._ativos += 1
                self.max_simultaneos = max(self.max_simultaneos, self._ativos)
            self.log(agente, f"rato: INICIO {descricao} "
                             f"(esperou {t0 - t_fila:.2f}s na fila)")
            try:
                resp = olhos(cmd, args)
                erro = None
            except Exception as e:  # registo honesto, fila continua
                resp, erro = {"ok": False}, f"{type(e).__name__}: {e}"
            t1 = time.perf_counter()
            with self._lock:
                self._ativos -= 1
            reg = {"agente": agente, "descricao": descricao, "cmd": cmd,
                   "espera_fila_s": round(t0 - t_fila, 3),
                   "execucao_s": round(t1 - t0, 3),
                   "inicio": round(t0, 3), "fim": round(t1, 3),
                   "ok": bool(resp.get("ok")), "erro": erro,
                   "cursor": resp.get("cursor") or resp.get("clicked"),
                   "foreground": resp.get("foreground")}
            self.registos.append(reg)
            self.log(agente, f"rato: FIM {descricao} ok={reg['ok']} "
                             f"em {reg['execucao_s']}s")
            fut.set_result((resp, reg))
            self.q.task_done()

    def pedir(self, agente, descricao, cmd, args=None):
        """Enfileira e devolve Future; agentes podem pedir em paralelo."""
        fut = cf.Future()
        self.q.put((agente, descricao, cmd, args or {}, fut,
                    time.perf_counter()))
        self.log(agente, f"rato: pedido enfileirado ({descricao})")
        return fut

    def parar(self):
        self.q.put(None)

# ---------- registo por agente ----------
class Registo:
    def __init__(self, saida):
        self.dir_logs = os.path.join(saida, "logs")
        os.makedirs(self.dir_logs, exist_ok=True)
        self.geral = os.path.join(saida, "REGISTO-FILA.txt")
        self._lock = threading.Lock()
        open(self.geral, "w", encoding="utf-8").write(
            "Fila de agentes locais local - registo\n"
            "Pensam/preparam em paralelo | so um clica de cada vez (RatoUnico) "
            "| tray, rato so quando agir | sem tokens de geracao\n\n")

    def __call__(self, agente, msg):
        linha = f"[{time.strftime('%H:%M:%S')}] {agente}: {msg}"
        with self._lock:
            print(linha, flush=True)
            with open(self.geral, "a", encoding="utf-8") as f:
                f.write(linha + "\n")
            with open(os.path.join(self.dir_logs, agente + ".txt"),
                      "a", encoding="utf-8") as f:
                f.write(linha + "\n")

def main():
    t_total = time.perf_counter()
    anuncio = json.load(open(sys.argv[1], encoding="utf-8"))
    saida = sys.argv[2]
    os.makedirs(saida, exist_ok=True)
    log = Registo(saida)
    modelo = json.load(open(anuncio["modelo"], encoding="utf-8"))
    rato = RatoUnico(log)
    tempos, decisoes = {}, {}
    estado = {}

    # Estado do Olhos e Maos pela fila (tray, idle desligado)
    ping, _ = rato.pedir("0-Coordenadora", "ping Olhos e Maos", "ping").result()
    log("0-Coordenadora",
        f"Olhos e Maos {ping.get('version')} {ping.get('status')} "
        f"painel={ping.get('panel')} rato={ping.get('mouse')}")
    if not ping.get("ok") or ping.get("mouse", {}).get("idle"):
        raise SystemExit("Olhos e Maos nao esta em tray/sem idle; parar.")

    # ----- preparacao em paralelo: realizador, audio, texto -----
    def prep_realizador():
        t0 = time.perf_counter()
        clips = [E.analisar(c) for c in anuncio["clips"]]
        for c in clips:
            c["pontuacao"] = E.pontuar(c, modelo)
        clips.sort(key=lambda c: -c["pontuacao"])
        voz = E.analisar(anuncio["voz"])
        estado.update(clips=clips, total=voz["duracao"])
        decisoes["1-Realizador"] = [
            f"{os.path.basename(c['ficheiro'])} nota {c['pontuacao']}"
            for c in clips]
        tempos["1-Realizador"] = round(time.perf_counter() - t0, 3)
        log("1-Realizador", f"{len(clips)} clips pontuados em paralelo; "
                            f"melhor {os.path.basename(clips[0]['ficheiro'])}; "
                            f"duracao pela voz {voz['duracao']}s")
        return clips

    def prep_audio():
        t0 = time.perf_counter()
        voz, mus = E.probe(anuncio["voz"]), E.probe(anuncio["musica"])
        decisoes["3-Audio"] = [f"voz nossa v1 {voz['duracao']}s em A1",
                               f"musica local {mus['duracao']}s em A2 a -18 dB"]
        tempos["3-Audio"] = round(time.perf_counter() - t0, 3)
        log("3-Audio", "; ".join(decisoes["3-Audio"]))
        return voz, mus

    def prep_texto():
        t0 = time.perf_counter()
        banda = (f"SuperOfertas / {anuncio['nome']} / "
                 f"{anuncio['price']} {anuncio.get('discount','')}")
        decisoes["4-Texto-Arte"] = [f"banda inferior: {banda}",
                                    "sem #pub no video"]
        tempos["4-Texto-Arte"] = round(time.perf_counter() - t0, 3)
        log("4-Texto-Arte", banda)
        return banda

    t_par = time.perf_counter()
    with cf.ThreadPoolExecutor(max_workers=3, thread_name_prefix="agente") as ex:
        futuros = [ex.submit(prep_realizador), ex.submit(prep_audio),
                   ex.submit(prep_texto)]
        # Enquanto preparam, os tres pedem o rato ao mesmo tempo:
        # a fila serializa; nenhum clique se sobrepoe.
        pedidos = [
            rato.pedir("1-Realizador", "listar janelas", "windows"),
            rato.pedir("3-Audio", "estado do tray", "panel",
                       {"mode": "status"}),
            rato.pedir("4-Texto-Arte", "ping de confirmacao", "ping"),
        ]
        for f in futuros:
            f.result()
        for p in pedidos:
            p.result()
    tempos["preparacao_paralela_parede"] = round(time.perf_counter() - t_par, 3)
    tempos["preparacao_soma_sequencial"] = round(
        tempos["1-Realizador"] + tempos["3-Audio"] + tempos["4-Texto-Arte"], 3)
    log("0-Coordenadora",
        f"preparacao paralela: parede {tempos['preparacao_paralela_parede']}s "
        f"vs soma sequencial {tempos['preparacao_soma_sequencial']}s")

    # ----- montador: projeto editavel + abrir no Shotcut pelo rato -----
    t0 = time.perf_counter()
    plano, mlt = E.montar(anuncio, modelo, saida)
    estado.update(plano=plano, mlt=os.path.abspath(mlt))
    decisoes["2-Montador"] = [
        f"{os.path.basename(s['ficheiro'])} {s['duracao']}s {s['movimento']}"
        for s in plano["segmentos"]]
    tempos["2-Montador"] = round(time.perf_counter() - t0, 3)
    log("2-Montador", f"{len(plano['segmentos'])} segmentos, "
                      f"projeto editavel {estado['mlt']}")
    rato.pedir("2-Montador", "abrir projeto no Shotcut", "open",
               {"program": f'"{SHOTCUT}" "{estado["mlt"]}"'}).result()
    # esperar janela Shotcut (pedidos tambem pela fila)
    janela = None
    for _ in range(20):
        resp, _ = rato.pedir("2-Montador", "procurar janela Shotcut",
                             "windows").result()
        for w in resp.get("windows", []):
            # janela principal (nao splash): titulo com projeto .mlt
            if w.get("process", "").lower() == "shotcut.exe" \
               and ".mlt" in w.get("title", "").lower() \
               and not w.get("minimized"):
                janela = w
                break
        if janela:
            break
        time.sleep(1)
    if not janela:
        raise SystemExit("janela Shotcut nao apareceu; ver registo")
    log("2-Montador", f"Shotcut visivel: {janela['title']} {janela['rect']}")
    foc, _ = rato.pedir("2-Montador", "trazer Shotcut para a frente", "focus",
                        {"window": janela["title"]}).result()
    log("2-Montador", f"foco verificado={foc.get('verified')} "
                      f"janela={foc.get('focused')}")
    time.sleep(1.5)

    # ----- tres agentes pedem cliques REAIS ao mesmo tempo -----
    # Pontos seguros dentro da janela Shotcut (preview/timeline):
    # clicar move playhead/foco, nao destroi o projeto editavel.
    x0, y0, x1, y1 = janela["rect"]
    pontos = {
        "3-Audio": (x0 + (x1 - x0) // 3, y0 + int((y1 - y0) * 0.82)),
        "4-Texto-Arte": (x0 + (x1 - x0) // 2, y0 + int((y1 - y0) * 0.82)),
        "5-Revisor": (x0 + int((x1 - x0) * 0.66), y0 + int((y1 - y0) * 0.82)),
    }
    with cf.ThreadPoolExecutor(max_workers=3, thread_name_prefix="clique") as ex:
        pedidos = [ex.submit(
            lambda a=a, p=p: rato.pedir(
                a, f"clique real na timeline {p}", "click-xy",
                {"x": p[0], "y": p[1]}).result(), a, p)
            for a, p in pontos.items()]
        for p in pedidos:
            p.result()
    shot = os.path.join(saida, "fila-shotcut.png")
    rato.pedir("5-Revisor", "captura do projeto aberto", "shot",
               {"out": os.path.abspath(shot)}).result()

    # ----- revisor: render + verificacao (CPU, sem rato) -----
    t0 = time.perf_counter()
    mp4 = os.path.join(saida, "anuncio-fila.mp4")
    melt = anuncio.get("melt",
                       os.path.join(os.path.dirname(SHOTCUT), "melt.exe"))
    r = subprocess.run([melt, estado["mlt"], "-consumer",
                        f"avformat:{os.path.abspath(mp4)}", "vcodec=libx264",
                        "crf=23", "preset=veryfast", "threads=4",
                        "acodec=aac", "ab=160k"],
                       capture_output=True, text=True)
    info = E.probe(mp4)
    frames = []
    for t in (1, estado["total"] / 2, estado["total"] - 1):
        fp = os.path.join(saida, f"frame-fila-{int(t)}s.png")
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-ss", str(t),
                        "-i", mp4, "-frames:v", "1", fp], capture_output=True)
        b, d = E.brilho_movimento(fp, 0)
        frames.append({"t": round(t, 1), "brilho": b, "preto": b < 0.03})
    problemas = []
    if info.get("largura") != 1080 or info.get("altura") != 1920:
        problemas.append("resolucao errada")
    if any(f["preto"] for f in frames):
        problemas.append("frame preto")
    if not info.get("audio"):
        problemas.append("sem audio")
    tempos["5-Revisor"] = round(time.perf_counter() - t0, 3)
    decisoes["5-Revisor"] = [f"render melt exit {r.returncode}, {info}",
                             f"frames {frames}",
                             "APROVADO" if not problemas
                             else "CHUMBADO: " + "; ".join(problemas)]
    log("5-Revisor", decisoes["5-Revisor"][-1])
    rato.parar()

    # prova de serializacao: intervalos do rato nao se sobrepoem
    regs = sorted(rato.registos, key=lambda x: x["inicio"])
    sobreposicoes = sum(1 for a, b in zip(regs, regs[1:])
                        if b["inicio"] < a["fim"] - 1e-9)
    relatorio = {
        "coordenacao": "local",
        "plano": "agentes locais em PC simples sem grafica; "
                 "Visao com poder grafico quando preciso",
        "produto": anuncio["nome"],
        "tempos_s": tempos,
        "total_s": round(time.perf_counter() - t_total, 3),
        "decisoes": decisoes,
        "rato": {"pedidos": len(regs),
                 "max_simultaneos": rato.max_simultaneos,
                 "sobreposicoes": sobreposicoes,
                 "registos": regs},
        "olhos_e_maos": {"version": ping.get("version"),
                         "status": ping.get("status"),
                         "panel": ping.get("panel"),
                         "mouse": ping.get("mouse")},
        "saidas": {"mlt_editavel": estado["mlt"],
                   "mp4": os.path.abspath(mp4), "info": info,
                   "frames": frames, "captura_shotcut": os.path.abspath(shot),
                   "aprovado": not problemas, "problemas": problemas},
    }
    with open(os.path.join(saida, "relatorio-fila.json"), "w",
              encoding="utf-8") as f:
        json.dump(relatorio, f, ensure_ascii=False, indent=2)
    log("0-Coordenadora",
        f"fim em {relatorio['total_s']}s; rato: {len(regs)} pedidos, "
        f"max simultaneos {rato.max_simultaneos}, "
        f"sobreposicoes {sobreposicoes}; aprovado={not problemas}")
    print(json.dumps({"aprovado": not problemas, "total_s": relatorio["total_s"],
                      "rato_max_simultaneos": rato.max_simultaneos,
                      "sobreposicoes": sobreposicoes,
                      "mlt": estado["mlt"], "mp4": os.path.abspath(mp4)},
                     ensure_ascii=False))

if __name__ == "__main__":
    main()
