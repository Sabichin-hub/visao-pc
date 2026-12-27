#!/usr/bin/env python3
"""Constroi reel no FilmCraft via filmcraft-cli. Uso: fc_build.py config.json"""
import json, os, subprocess, sys

_FC_CANDIDATOS = [
    r"D:\ARTCRAFT\filmcraft\filmcraft-cli.exe",
    r"C:\Program Files\ArtCraft\FilmCraft\filmcraft-cli.exe",
    r"C:\Program Files\FilmCraft\filmcraft-cli.exe",
]
FC = next((c for c in _FC_CANDIDATOS if os.path.exists(c)), _FC_CANDIDATOS[0])
TICKS = 254016000000
cfg = json.load(open(sys.argv[1], encoding="utf-8"))
proj = cfg["project"]
dur = cfg["duration"]

def run(args, check=True):
    r = subprocess.run([FC] + args, capture_output=True, text=True, encoding="utf-8", errors="replace")
    out = (r.stdout or "").strip()
    if check and r.returncode != 0:
        print("FALHOU", args, out, r.stderr); sys.exit(1)
    return out

def exec_cmd(cid, params=None):
    args = ["--project", proj, "--save", "exec", cid]
    if params is not None:
        args.append(json.dumps(params))
    out = run(args)
    try:
        return json.loads(out)
    except Exception:
        print("resposta nao-JSON", cid, out); return {}

# projeto novo
if os.path.exists(proj):
    os.remove(proj)
run(["exec", "file.newProject", json.dumps({"name": cfg["name"]}), "--save-as", proj])
media = cfg["media"]  # lista de ficheiros; ids 1..N por ordem de import
out = run(["--project", proj, "--save", "import"] + media)
print("import", out)
items = json.loads(out)["items"]
item_of = {path: items[i] for i, path in enumerate(media)}

exec_cmd("file.newSequence", {"name": "Reel", "width": 1080, "height": 1920, "fps": 30, "video": 12, "audio": 2})

# fundo navy (matte) V1
matte = exec_cmd("file.newColorMatte", {"color": "#0d1628", "seconds": dur})
print("matte", matte)
matte_item = matte.get("item") or matte.get("id")
if matte_item:
    exec_cmd("timeline.place", {"item": matte_item, "track": "V1", "seconds": 0,
                                "duration": {"seconds": dur}, "audio": False})

# segmentos V2
t = 0.0
clip_ids = []
for seg in cfg["segments"]:
    res = exec_cmd("timeline.place", {
        "item": item_of[seg["file"]], "track": "V2", "seconds": t,
        "sourceIn": {"seconds": seg.get("in", 0)},
        "duration": {"seconds": seg["dur"]}, "audio": False})
    clip = res["clips"][0]
    clip_ids.append(clip)
    base = seg["scale"]
    zoom = seg.get("zoom", 1.08)
    exec_cmd("effects.setParam", {"clip": clip, "effect": "motion", "param": "position",
                                  "value": [540, 675]})
    exec_cmd("effects.setParam", {"clip": clip, "effect": "motion", "param": "scale",
                                  "value": base, "keyframe": True, "time": int(t * TICKS)})
    exec_cmd("effects.setParam", {"clip": clip, "effect": "motion", "param": "scale",
                                  "value": base * zoom, "keyframe": True,
                                  "time": int((t + seg["dur"]) * TICKS)})
    if clip_ids and len(clip_ids) > 1:
        exec_cmd("sequence.applyVideoTransition",
                 {"clip": clip, "effect": "cross_dissolve", "frames": 8, "edge": "in"})
    t += seg["dur"]

# faixa inferior solida V3 + textos V4
_track = [2]
def next_track():
    _track[0] += 1
    return _track[0] - 1
band = exec_cmd("graphics.newRectangle", {"position": [540, 1635], "size": [1080, 570],
                                          "seconds": dur, "track": next_track()})
print("band", band)
exec_cmd("graphics.set", {"clip": band["clip"], "props": {"fill_color": "#0d1628"}})
line = exec_cmd("graphics.newRectangle", {"position": [540, 1355], "size": [1080, 10],
                                          "seconds": dur, "track": next_track()})
exec_cmd("graphics.set", {"clip": line["clip"], "props": {"fill_color": "#ffb020"}})

def text(txt, x, y, size, color, bold=True):
    r = exec_cmd("graphics.newText", {"text": txt, "position": [x, y], "size": size,
                                      "seconds": dur, "track": next_track(),
                                      "fontStyle": "Bold" if bold else "Regular"})
    exec_cmd("graphics.set", {"clip": r["clip"],
                              "props": {"fill_color": color, "align": "left"}})
    return r["clip"]

text("SuperOfertas", 56, 1420, 46, "#ffb020")
text(cfg["title"], 56, 1505, 74, "#ffffff")
y = 1585
for b in cfg["benefit"]:
    text("•  " + b, 56, y, 47, "#c4d2e6", bold=False)
    y += 68
price_clip = text(cfg["price"], 96, 1875, 150, "#ffffff")
# preco desliza a entrar (keyframe de posicao na faixa)
exec_cmd("graphics.set", {"clip": price_clip, "props": {"position": [-420, 1875]},
                          "keyframe": True, "time": int(0.4 * TICKS)})
exec_cmd("graphics.set", {"clip": price_clip, "props": {"position": [96, 1875]},
                          "keyframe": True, "time": int(1.1 * TICKS)})
if cfg.get("old"):
    text(cfg["old"], 700, 1875, 56, "#96a3ba", bold=False)
    strike = exec_cmd("graphics.newRectangle", {"position": [795, 1852], "size": [200, 7],
                                                "seconds": dur, "track": next_track()})
    exec_cmd("graphics.set", {"clip": strike["clip"], "props": {"fill_color": "#eb5757"}})
if cfg.get("discount"):
    badge = exec_cmd("graphics.newRectangle", {"position": [925, 1412], "size": [240, 96],
                                               "seconds": dur, "track": next_track()})
    exec_cmd("graphics.set", {"clip": badge["clip"], "props": {"fill_color": "#eb5757"}})
    text(cfg["discount"], 845, 1438, 62, "#ffffff")

# voz A1 + cama synth A2
voice = exec_cmd("timeline.place", {"item": item_of[cfg["voice"]], "track": "A1",
                                    "seconds": 0.5, "duration": {"seconds": dur - 0.5},
                                    "video": False})
if cfg.get("pad"):
    pad = exec_cmd("timeline.place", {"item": item_of[cfg["pad"]], "track": "A2",
                                      "seconds": 0, "duration": {"seconds": dur},
                                      "video": False})
    exec_cmd("clip.audioGain", {"clips": [pad["clips"][0]], "mode": "set", "db": -30})

# exportar H.264
res = exec_cmd("file.exportMedia", {"path": cfg["out"], "format": "h264", "width": 1080,
                                    "height": 1920, "fps": 30, "crf": 20,
                                    "range": "custom", "startSeconds": 0,
                                    "endSeconds": dur, "wait": True})
print("export", res)
print("OK", cfg["out"])
