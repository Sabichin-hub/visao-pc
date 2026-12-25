# Visão PC — Release notes (next release, prepared 25 Dec 2026)

Not published yet. Publish only after Wagner confirms and the clean-PC
VM test passes on Windows.

## Changes

- **Menu v1.1.0** (`MENU-VISAO-PC-v1.1.0.ps1`): approved layout kept
  exactly — **Local AI services (Start/Stop/Check)** row (Ollama,
  ComfyUI, OpenJarvis, Unsloth), then **Start with Windows** beside
  **Start all services with Windows**. No per-service Start-with-Windows
  checkboxes are shown and no loose ComfyUI CPU option; to stop a
  service starting, uninstall or disable it. Existing
  `Visao<service>Start` tasks are never deleted by Save settings
  unless Start all is explicitly unchecked after being checked.
  Single tray launcher: `VISAO-PC-TRAY.vbs` (hidden) starts
  `VISAO-PC-TRAY-v1.0.0.ps1`; no alternative menus.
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
  duplicates are removed. Clean-VM test found 5900 still on 0.0.0.0 and
  5800 open when the ini was written while the service ran, so the
  installer/menu now stop `uvnc_service` first, write both ini files
  (creating them if missing), start the service and prove the sockets:
  5900 on 127.0.0.1/::1 only and 5800 closed, logged as VNC PROOF;
  on failure it stops, rewrites and retries once, then logs VNC FAIL.
  SSH key + tunnel is the access control; never expose 5900.
- **UI-TARS + Unsloth (proven)**: preset "Hugging Face for
  UI-TARS-1.5", base URL `http://127.0.0.1:8888/v1`, model
  `fast-chat`, API key created inside Unsloth (Settings > API),
  Check Model Availability must pass. CPU/no-GPU model:
  Qwen2.5-VL-3B-Instruct GGUF Q4_K_M + mmproj-F16.
- **OpenSSH Server**: primary source is the official
  `PowerShell/Win32-OpenSSH` GitHub release (MSI `ADDLOCAL=Server`,
  ZIP fallback for the machine architecture), with download progress,
  300s download/install timeouts, SHA256 checked against the GitHub
  asset digest when present, and Microsoft Authenticode signature
  required (MSI, or `sshd.exe` in the ZIP). Windows Capability is
  only a last resort (600s timeout). An already-running `sshd` is
  never reinstalled or stopped. Firewall rule
  `VisaoPC-OpenSSH-Tailscale` allows TCP 22 only from Tailscale
  `100.64.0.0/10`; broader OpenSSH rules are disabled after it exists.
- **Installer**: idempotent, verification log, writes
  `visao-local\.visao-pc-configured` marker at the end. No power-plan
  or registry priority tweaks are applied or promised.

## Verification still needed

- Clean Windows VM: full install from zero, menu checkboxes, startup
  tasks preserved on Save, VNC loopback + tunnel, launchers created.
