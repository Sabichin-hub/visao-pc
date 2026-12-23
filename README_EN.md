# Visão PC (English)

Give an AI assistant complete, revocable access to a Windows PC,
replicable with a single installer.

## What it does

With two clicks on one installer, the PC is ready to be operated
remotely by an assistant:

- **Tailscale** — private network between the assistant and the PC,
  with no ports exposed to the internet.
- **OpenSSH Server** — remote commands with key authentication.
- **UltraVNC** — see the screen, move the mouse and type, with the
  firewall restricted to the Tailscale network.
- **Gemini CLI** — local coding agent on the PC.
- **Local Gemini proxy** — translates Google API format to a local
  OpenAI-compatible model (e.g. Unsloth), so Gemini CLI can work
  offline with your own model.
- **On/off scripts** — two clicks to grant access, two clicks to
  cut it.

## Installation

1. Download this repository (Code → Download ZIP).
2. Double-click `INSTALAR-VISAO-PC.bat` and accept administrator.
3. Sign in to Tailscale when the browser opens.
4. Set the VNC password in the UltraVNC Server settings.

## Daily use

- `VISAO-LIGAR-ACESSO-v1.0.0.bat` on the desktop: starts Tailscale,
  SSH, UltraVNC, the local proxy and UI-TARS.
- `VISAO-DESLIGAR-ACESSO-v1.0.0.bat`: stops SSH and UltraVNC and
  disconnects Tailscale. The assistant loses access until you turn
  it on again.

## Full guide

`GUIA-COMPLETO.md` reproduces the whole setup step by step
(Portuguese): installation, SSH key, VNC password, operating the PC
like a browser, Gemini CLI, local model in Unsloth, local proxy,
training builder agents, security and troubleshooting.

## Security

- Everything inside the private Tailscale network; nothing exposed
  to the internet.
- VNC firewall restricted to Tailscale addresses.
- VNC password set by the PC owner.
- Revocable at any time: off script, stopping services, or removing
  the device from Tailscale.
- Assistant rules: never delete without an approved list, never send
  messages or spend money without express authorization.

## Copyright and license

Copyright (c) 2026 Wagner Guimarães Cilento Junior
(GitHub: Sabichin-hub). MIT License. See [LICENSE](LICENSE).
