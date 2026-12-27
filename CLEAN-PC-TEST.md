# Clean PC test checklist — Visao PC v1.2.0

## Before
- [ ] Windows 11 PC, administrator account, internet.
- [ ] Tailscale account ready.
- [ ] Download the repository ZIP and extract it.

## Install
- [ ] Double-click INSTALL-VISAO-PC.bat, accept administrator.
- [ ] Log in to Tailscale when the browser opens.
- [ ] Wait for the end: install-visao-pc.log with no errors.
- [ ] Confirm sshd and uvnc_service are running.
- [ ] UltraVNC ini: LoopbackOnly=1, AuthRequired=0, EnableDriver=0, passwd empty.
- [ ] Enable/disable scripts on the desktop.

## Verify
- [ ] Double-click VISAO-ENABLE-ACCESS.bat.
- [ ] Assistant connects by SSH key, no password.
- [ ] VNC listens only on `127.0.0.1:5900`; port `5800` closed
      (`Get-NetTCPConnection -LocalPort 5900,5800 -State Listen`).
- [ ] Assistant opens an SSH tunnel (`-L 5901:localhost:5900`),
      sees the screen by VNC through it and clicks as agreed.
- [ ] VNC via SSH tunnel with empty password. Previously observed RFB security types on the
      clean PC: 17 (Ultra), 117 and 2 (VNC Authentication); type 1
      (None) was not offered, so empty/no-password access is NOT
      proven — never assume it.
- [ ] Gemini CLI answers: gemini --version.
- [ ] Compact menu opens with title **Visão PC v1.2.0** from the single tray icon; tabs Principal /
      Instalar / Definições, larger log and all nine buttons are
      reachable at the VM resolution.
- [ ] Ligar UI-TARS relógio starts `UITARS-TRAY.ps1` hidden by the
      clock with no taskbar window; Fechar UI-TARS relógio closes
      icon and UI-TARS processes; Ligar again restores them.
- [ ] Assistant connection / QR module opens unchanged.
- [ ] Double-click VISAO-DISABLE-ACCESS.bat.
- [ ] Assistant confirms it can no longer connect.

## Record
- Total install time, errors with screenshots, missing pieces.

## Verified on the clean test PC — 25 December 2026

Data supplied by o assistente for improvement; corrections applied by Visão.

Passed / tested:
- [x] Tailscale connected and SSH login by key tested.
- [x] Menu version tested then present, with Stop everything, local-AI service checkboxes
      and the UI-TARS install option.
- [x] Ollama installed and responding locally.

Running, but not yet used/proven end to end:
- [ ] UI-TARS running in the user session — not yet used for a real task.
- [ ] UltraVNC service running — no VNC connection made yet.

Installed, but not working yet:
- [ ] OpenJarvis: only a shortcut exists; the `jarvis` command is missing
      from PATH, so it does not start yet.
- [ ] Unsloth Studio installed, but not running and not responding;
      loading a model on screen is still unproven on this PC
      (no NVIDIA GPU, CPU only).

Do not claim full replication until every box above is checked on the
clean PC with the current ZIP.
