# Connect the AI to a new PC — Visao PC v1.2.0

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
4. No VNC password to set or share: UltraVNC listens only on
   127.0.0.1 and the assistant reaches it through an SSH tunnel.

## After that
- Double-click `VISAO-ENABLE-ACCESS.bat`: SSH for commands,
  VNC to see the screen, click and type.
- Double-click `VISAO-DISABLE-ACCESS.bat`: access cut.
- Local Gemini CLI: `gemini` in a terminal, authenticate with your
  AI Studio API key in its own field.

## Honest requirements
- Windows 11 and an administrator account.
- Node.js 20+ only for Gemini CLI.
- UI-TARS and Unsloth are optional.
