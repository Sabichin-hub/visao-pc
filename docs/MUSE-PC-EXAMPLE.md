# Example: configure Muse to operate your PC

Muse is a personal AI agent. With your permission it can operate
your Windows PC over SSH through your private Tailscale network,
take screenshots, and verify what it did. This is the setup used in
this repository.

## 1. Install Tailscale and sign in

Install [Tailscale](https://tailscale.com/download) on the PC, sign
in, and note the PC's Tailscale address (for example
`100.x.y.z`) and name.

![Connect Muse](images/muse-connect.png)

## 2. Enable OpenSSH Server on Windows

In an administrator PowerShell:

```powershell
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
Set-Service sshd -StartupType Automatic
Start-Service sshd
```

## 3. Authorise Muse's key

Ask Muse for its SSH public key. Add that one line to
`C:\ProgramData\ssh\administrators_authorized_keys` on the PC.
Never share a private key or a password.

## 4. Test it

![Test Muse](images/muse-test.png)

Ask Muse: "Connect to my PC over SSH and run `hostname`."
Then ask for a small verified task, for example creating a test
file and showing a screenshot.

## Rules that keep you in control

- No deletions without your approved list.
- No messages or spending without your express say-so.
- Hidden prompts, no loose files on the desktop, and every window
  opened gets closed and confirmed.
- Revoke any time: remove Muse's key line, stop `sshd`, or remove
  the device from Tailscale.
