# Requirements

## System
- Windows 11, administrator account, internet.
- PowerShell 5.1 or later (included with Windows).

## Installed by the menu/installer
- Tailscale (private network), login with your account.
- OpenSSH Server (remote commands), assistant public key.
- UltraVNC (screen, mouse, keyboard), loopback-only through an SSH tunnel.
- Gemini CLI (local agent), needs Node.js 20+.
- UI-TARS Desktop (local graphical agent), optional.
- Unsloth Studio (local model), optional.

## Python (VNC client and proxy)
See `requirements.txt`: cryptography and Pillow.
Install: `pip install -r requirements.txt`

## When enabling access, start everything
1. Tailscale service and tray window.
2. sshd service running.
3. uvnc_service running.
4. UI-TARS open.
5. Local Gemini proxy on port 4000, if used.
6. Visao PC tray icon.

## Check
Run `CHECK-REQUIREMENTS.bat`: shows what is installed,
running or missing, without changing anything.
