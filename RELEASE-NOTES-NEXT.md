# Visão PC — Release notes (next release, prepared 25 Dec 2026)

Not published yet. Publish only after Wagner confirms and the clean-PC
test passes on Windows.

## Changes

- **Menu: Start with Windows checkboxes** for Ollama, ComfyUI, OpenJarvis,
  Unsloth and UI-TARS. Applied on **Save settings** as per-user logon
  scheduled tasks (`Visao<service>Start`); unchecking removes only our
  task. Choices persist in `visao-pc-config.json`.
- **Unsloth scheduled task**: the menu and installer create/replace
  `VisaoUnslothStart` when `visao-local\Unsloth.bat` exists, instead of
  telling the user to open Unsloth manually.
- **ComfyUI CPU mode**: new menu checkbox creates
  `visao-local\ComfyUI-CPU.bat` (`main.py --cpu --listen 127.0.0.1
  --port 8188`) from the portable install found on disk, for PCs without
  a usable GPU. Slow by design; GPU mode remains the default.
- **UltraVNC loopback, empty password**: `ultravnc.ini` now gets
  `LoopbackOnly=1`, `AllowLoopback=1`, `HTTPConnect=0`,
  `AuthRequired=0`, `EnableDriver=0`, `passwd=` and `passwd2=` empty,
  `PortNumber=5900`. This is safe only because VNC listens on
  127.0.0.1 alone: SSH key authentication plus the SSH tunnel is the
  access control. Never expose port 5900 beyond localhost. Web viewer
  5800 stays closed and inbound VNC firewall rules stay disabled.
- **UI-TARS preset**: installer/menu create
  `visao-local\ui-tars-preset.json` (local endpoint
  `http://127.0.0.1:8888/v1`, model `fast-chat`, no keys) and never
  overwrite an existing preset or user settings.
- **Screenshot shortcut unchanged**: the system default capture
  shortcut is kept exactly as it is — not removed and not changed.
  No custom Ctrl+Alt+S shortcut is configured. Screenshots taken by
  the assistant through VNC/SSH on request remain available.
- **Idempotent installer with verification log**: re-running the
  installer is safe; it ends with a verification section (services,
  listening ports, VNC loopback check, Unsloth task, UI-TARS preset)
  written to `install-visao-pc.log`.

## Verification still needed on Windows

- Menu opens, startup checkboxes create/remove the logon tasks.
- ComfyUI CPU launcher starts on a PC without GPU.
- UltraVNC listens only on 127.0.0.1:5900, 5800 closed, tunnel login
  with empty VNC password works.
- Installer re-run produces the verification log without errors.
