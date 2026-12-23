# Complete guide

## 1. What this is
Visao PC gives an AI assistant complete, revocable access to a
Windows PC: SSH for commands, VNC to see the screen, move the mouse
and type, all inside a private Tailscale network.

## 2. Requirements
Windows 11, administrator account, internet. Node.js 20+ only for
Gemini CLI. UI-TARS and Unsloth are optional. See REQUIREMENTS.md.

## 3. Install
1. Download the repository ZIP and extract it.
2. Double-click START-HERE.bat for the menu, or INSTALL-VISAO-PC.bat.
3. Accept administrator, choose what to install, sign in to Tailscale.
4. Set the VNC password in UltraVNC Server settings.

## 4. SSH key
Paste the assistant public key into
`C:\ProgramData\ssh\administrators_authorized_keys`.

## 5. Daily use
VISAO-ENABLE-ACCESS-v1.0.0.bat starts Tailscale, SSH, UltraVNC,
UI-TARS and the tray icon. VISAO-DISABLE-ACCESS-v1.0.0.bat cuts it.

## 6. Menu and tray
MENU-VISAO-PC-v1.0.0.ps1 installs chosen components, enables or
disables access, starts everything, checks status and saves local
model settings. Double-clicking the tray icon opens the menu.

## 7. Local models
Unsloth at http://127.0.0.1:8888/v1, Ollama at
http://127.0.0.1:11434/v1, model name fast-chat, Gemini model
gemini-3.5-flash-lite. Settings are saved in visao-pc-config.json.

## 8. Gemini CLI
Local coding agent. Authenticate with your AI Studio API key in its
own field. Never put keys in project files.

## 9. VNC client
vnc.py is a minimal Python VNC client: authentication, screenshots,
mouse and keyboard. Install dependencies with
`pip install -r requirements.txt`.

## 10. Security
Nothing exposed to the internet. VNC firewall restricted to
Tailscale addresses. Revoke anytime: disable script, stop sshd and
uvnc_service, or remove the device from Tailscale. Never delete
without an approved list; never send messages or spend money
without express authorization.

## 11. Troubleshooting
Run CHECK-REQUIREMENTS-v1.0.0.bat. Check Tailscale login, sshd and
uvnc_service services, VNC password and firewall scope.

## 12. UI-TARS in detail
Local graphical agent launched by the enable script. Remote vision
and clicking are SSH, screenshots and VNC; UI-TARS is complementary
and works in its native Thought/Action format.

## 13. Automated publishing
This repository was created and published by the agent itself, at
the owner request, operating the PC by SSH and VNC and the browser
with his session, verified through the GitHub API.
