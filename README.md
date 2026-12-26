# Visao PC

[Portugues](README_PT.md) | English

Give an AI assistant complete, revocable access to a Windows PC,
replicable with a single installer.

## What it does

With two clicks on one installer, the PC is ready to be operated
remotely by an assistant:

- **Tailscale** — private network between the assistant and the PC,
  with no ports exposed to the internet.
- **OpenSSH Server** — remote commands with key authentication.
- **UltraVNC** — see the screen, move the mouse and type. It listens
  on localhost only (`127.0.0.1:5900`, web viewer `5800` closed);
  the assistant reaches it through an SSH tunnel over Tailscale.
- **Gemini CLI** — local coding agent on the PC.
- **Local Gemini proxy** — translates Google API format to a local
  OpenAI-compatible model (e.g. Unsloth), so Gemini CLI can work
  offline with your own model.
- **On/off scripts** — two clicks to grant access, two clicks to
  cut it.
- **Olhos e Maos** (`olhos-maos/`) — local vision/control agent on
  `127.0.0.1:18765`: windows, screenshots, UIA controls, human mouse
  only when acting, tray panel, plus the floating red **Parar Agente**
  stop button (Ctrl+Alt+P).
- **Conexoes do PC** (`conexoes-pc/`) — tray alert only on a genuinely
  new inbound SSH/VNC connection, never repeating known ones.
- **Local video** — ffmpeg + yt-dlp, FilmCraft/ArtCraft and Shotcut
  detection, queued local video agents (`agentes/`), editing standard
  (`edicao/`) and local voice v1 (`voz/`). The Install tab shows all
  18 components with real states (ready / stopped / missing).

## Screenshots and demo

Real captures from the installed local version (26 December 2026), no secrets:

![Compact menu, Principal tab](docs/images/visao-pc-menu.jpg)

![Install tab: 18 components with real states](docs/images/visao-pc-instalar.jpg)

![Settings tab: local models and Olhos e Maos (UI-TARS)](docs/images/visao-pc-definicoes.jpg)

![Floating red Parar Agente (stop agent) button](docs/images/parar-agente.jpg)

Olhos e Maos doing a real task (Calculator 12 x 34 = 408, frames after each real click):

![Olhos e Maos calculator task](docs/images/olhos-maos-task.gif)

Compact menu in action (Principal, Install, Settings):

![Compact menu in action](docs/images/visao-pc-menu.gif)

Stop latch: pressing **Parar Agente** writes a persistent stopped latch before
killing the agent; the agent then refuses to start or operate until the user
explicitly presses the green **Ligar Agente** button (synthetic clicks/keys are
ignored), so it never resumes on its own.

![Red Parar Agente button](docs/images/botao-vermelho-x-recorte.png)

![Green Ligar Agente button](docs/images/botao-verde-recorte.png)

Connection type (private Tailscale, SSH key tunnel, VNC/Olhos e Maos loopback only):

![Connection type](docs/images/09-tipo-de-conexao.png)

Local video editing, queued agents and local voice:

![FilmCraft timeline](docs/images/04-filmcraft-timeline.png)

![Shotcut timeline](docs/images/05-shotcut-timeline.png)

![Queued local agents](docs/images/07-agentes-locais-fila.png)

![Local voice](docs/images/08-voz-local.png)

## Installation

1. Download this repository (Code → Download ZIP).
2. Double-click `INSTALL-VISAO-PC.bat` and accept administrator.
3. Sign in to Tailscale when the browser opens.
4. No VNC password to set: UltraVNC listens on 127.0.0.1 only (empty password, driver off) and the assistant enters through an SSH tunnel with key authentication.

## Daily use

- `VISAO-ENABLE-ACCESS-v1.0.0.bat` on the desktop: starts Tailscale,
  SSH, UltraVNC, the local proxy and UI-TARS.
- `VISAO-DISABLE-ACCESS-v1.0.0.bat`: stops SSH and UltraVNC and
  disconnects Tailscale. The assistant loses access until you turn
  it on again.
- Compact menu (`MENU-VISAO-PC-COMPACTO.ps1`, also opened as
  `MENU-VISAO-PC-v1.1.0.ps1` by the tray): tabs **Principal /
  Instalar / Definições**, local-model fields in Definições, a larger
  log beside the buttons, green state dots for local AI services,
  and **Ligar/Fechar UI-TARS relógio** buttons. UI-TARS stays hidden
  by the clock with no taskbar window; `UITARS-TRAY.ps1` shows/hides
  it without killing it. One tray only: `VISAO-PC-TRAY.vbs` starts
  `VISAO-PC-TRAY.ps1`. The assistant-connection / QR module is
  unchanged.

## Clean-PC test status (25 December 2026)

Tested on the clean test PC: Tailscale, SSH by key, menu 1.0.0 with
Stop everything and local-AI checkboxes, Ollama responding.
Running but not yet used end to end: UI-TARS and UltraVNC.
Not working yet there: OpenJarvis (shortcut only, `jarvis` command
missing) and Unsloth Studio (installed, not running/responding, model
on screen unproven). Full checklist: `CLEAN-PC-TEST.md`.

## Full guide

`COMPLETE-GUIDE.md` reproduces the whole setup step by step
(Portuguese): installation, SSH key, VNC password, operating the PC
like a browser, Gemini CLI, local model in Unsloth, local proxy,
training builder agents, security and troubleshooting.

## Security

- Everything inside the private Tailscale network; nothing exposed
  to the internet.
- VNC restricted to localhost, reached only through an SSH tunnel;
  port 5800 closed, no inbound VNC firewall rule needed.
- VNC empty password, loopback only; SSH key + tunnel is the access control. Never expose 5900 beyond localhost.
- Revocable at any time: off script, stopping services, or removing
  the device from Tailscale.
- Assistant rules: never delete without an approved list, never send
  messages or spend money without express authorization.

## Copyright and license

Copyright (c) 2026 Wagner Guimarães Cilento Junior
(GitHub: Sabichin-hub). MIT License. See [LICENSE](LICENSE).

## Created and published by the agent

This entire repository was created, documented and published
automatically by the Visão agent, at Wagner's request, on the night
of 22 December 2026: the agent operated his PC over SSH and VNC,
created the repository on his account, uploaded the files, wrote
the description, topics and this guide, and verified the result. It
is living proof of the process described here.

## UI-TARS

UI-TARS Desktop is part of the process: it is the local graphical
interface agent, launched by the access-on script, for vision and
clicking tasks inside the PC itself with a local model. The full
guide explains where it fits and its limits: the remote assistant's
vision and clicking are done through the VNC client and screenshots,
and UI-TARS remains a complementary local GUI agent.

## Next release

Prepared, not published: compact menu with tabs and larger log,
UI-TARS clock buttons proven on the main PC on 26 December 2026
(close: 0 processes; start again: tray launcher + 4 UI-TARS
processes, no window), Start all services with Windows, existing
startup tasks preserved on Save, section-correct VNC loopback with
socket proof, official Win32-OpenSSH installer and idempotent
installer with verification log. Publish only after Wagner confirms
and the clean-Windows VM test passes. See RELEASE-NOTES-NEXT.md.
