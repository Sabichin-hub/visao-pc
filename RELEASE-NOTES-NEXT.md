# Visão PC — Release notes (next release, prepared 25 Dec 2026)

Not published yet. Publish only after Wagner confirms and the clean-PC
VM test passes on Windows.

## Changes

- **Menu v1.1.0** (`MENU-VISAO-PC-v1.1.0.ps1`): **Start all services
  with Windows** checkbox plus per-service Start-with-Windows checkboxes.
  Existing `Visao<service>Start` tasks are reflected when the menu opens
  and are never deleted by Save settings unless the user explicitly
  unchecks a service that was checked.
- **Unsloth**: launcher `visao-local\start-unsloth.ps1` (changes to the
  user folder, runs `unsloth studio -p 8888`, logs to
  `visao-local\unsloth-start.log`); logon task `VisaoUnslothStart` runs it.
- **ComfyUI**: launcher `visao-local\ComfyUI.bat` running
  `visao-local\ComfyUI\main.py --cpu --listen 127.0.0.1 --port 8188`
  on PCs without a usable GPU (slow by design).
- **OpenJarvis**: menu/installer create `visao-local\OpenJarvis.bat`
  when `jarvis.cmd`/`jarvis.exe` exists, instead of only logging
  "not found".
- **UltraVNC loopback**: section-correct `ultravnc.ini` —
  `passwd=`/`passwd2=` empty under `[UltraVNC]`; `LoopbackOnly=1`,
  `AllowLoopback=1`, `HTTPConnect=0`, `AuthRequired=0`,
  `EnableDriver=0`, `PortNumber=5900` under `[admin]`. Wrong-section
  duplicates are removed. Proven on the clean PC: security types
  [17, 117, 1], tunnel entry works, 5800 closed. SSH key + tunnel is
  the access control; never expose 5900 beyond localhost.
- **UI-TARS + Unsloth (proven)**: preset "Hugging Face for
  UI-TARS-1.5", base URL `http://127.0.0.1:8888/v1`, model
  `fast-chat`, API key created inside Unsloth (Settings > API),
  Check Model Availability must pass. CPU/no-GPU model:
  Qwen2.5-VL-3B-Instruct GGUF Q4_K_M + mmproj-F16.
- **Installer**: idempotent, verification log, writes
  `visao-local\.visao-pc-configured` marker at the end. No power-plan
  or registry priority tweaks are applied or promised.

## Verification still needed

- Clean Windows VM: full install from zero, menu checkboxes, startup
  tasks preserved on Save, VNC loopback + tunnel, launchers created.
