# Connect the AI to a new PC

The installer does the technical part. Only four things are yours,
because they are your accounts and your keys.

## What the installer does
Installs and configures Tailscale, OpenSSH Server, UltraVNC with a
restricted firewall, Gemini CLI if Node.js is present, and puts the
enable/disable scripts on the desktop.

## What only you can do (5 minutes)
1. Log in to Tailscale when the browser opens.
2. Invite the assistant to your Tailscale network.
3. Paste the assistant public SSH key into
   `C:\ProgramData\ssh\administrators_authorized_keys`.
4. Set the VNC password in UltraVNC Server settings and share it
   through a secure channel. Never put it in project files.

## After that
- Double-click `VISAO-ENABLE-ACCESS-v1.0.0.bat`: SSH for commands,
  VNC to see the screen, click and type.
- Double-click `VISAO-DISABLE-ACCESS-v1.0.0.bat`: access cut.
- Local Gemini CLI: `gemini` in a terminal, authenticate with your
  AI Studio API key in its own field.

## Honest requirements
- Windows 11 and an administrator account.
- Node.js 20+ only for Gemini CLI.
- UI-TARS and Unsloth are optional.
