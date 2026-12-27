# Connecting an assistant to a Visao PC

This is the installation and configuration process for connecting an
assistant to a PC that already runs Visao PC, without sharing
secrets. It contains no addresses, keys or passwords: every value
below is created on your own machines and stays there.
Follow the steps in order and verify each one before continuing.

## Before you start

- The PC already has Visao PC installed and the owner can approve
  devices and paste public keys.
- The assistant has its own Tailscale device and SSH key pair; only
  the public key is shared.
  - Nothing is published or deleted without the owner's confirmation.
- Keep approval links, addresses and keys private; never publish
  them. Share them only through a secure channel.
  - Revoking access is described at the end of this document.

After configuration, verify the connection with a real SSH login
and keep a log of the result (**STATUS / PROOF / MISSING / NEXT**).
Fix any failure before relying on the connection.

## The two Tailscale approvals (separate!)

Connecting an assistant needs **two different approvals** in
Tailscale. Confusing them is the most common failure:

1. **The PC** signs in to Tailscale and is approved as a device.
2. **The assistant's device** is approved on the tailnet.

Approving one does not approve the other. If the assistant cannot
see the PC, check both. A pending device appears under
**Machines** in the Tailscale admin console
(`https://login.tailscale.com/admin/machines`); there is no
separate "approve" page. Approval links are private: send them by
a secure channel, never publish them.

Ping/ICMP does not prove anything here: the assistant reaches the
PC over TCP through the Tailscale proxy. Only a real TCP
connection (SSH answering) proves the path works.

## Assistant connection module and QR code

The menu's **Assistant connection** module does the checks for you:

- verifies PC name, user/administrator, Tailscale state, SSH state
  and whether a public key is already saved;
- if Tailscale is signed out, opens the sign-in/approval page in
  the browser (with a timeout, so the installer never hangs);
- has a field to paste the assistant's **public** SSH key and a
  **Save key** button — it validates the format, saves it to the
  right authorized-keys file for administrator or normal accounts,
  never duplicates it, and fixes file permissions;
- generates a local **QR code** and a copyable summary with the PC
  name, user, Tailscale state/address, SSH state and whether the
  key is saved — **no passwords and no private keys, ever**;
- has an **Approve in Tailscale** button that opens the Machines
  page.

The public key goes on the PC; the private key never leaves the
assistant. There is no SSH approval popup: the saved public key
*is* the approval, and removing that line revokes it.

## SSH: full key vs tunnel-only key

- The **main assistant** uses a normal key: shell access for
  commands, plus port forwarding for the VNC tunnel.
- A **second assistant** that only needs to see the screen gets a
  **restricted key**: tunnel-only to `127.0.0.1:5900`, no shell.
  If that key ever leaks, it cannot run commands.

Always confirm the target before acting: `hostname` and `whoami`
over SSH, non-interactively, with the key. Test installs on the
clean test PC, never on the working PC.

## VNC through the SSH tunnel

UltraVNC listens on **localhost only** (`127.0.0.1:5900`), the web
viewer port `5800` is closed, and there is no VNC password to
share: the SSH key + tunnel over Tailscale is the access control.
Never expose port 5900 beyond localhost and never add an inbound
VNC firewall rule for it.

Proof that it is right: the socket list shows `5900` bound to
`127.0.0.1` (or `::1`) only, `5800` closed, and the tunnel answers
with the RFB banner. A VNC session arriving through the tunnel
shows up locally as "this PC (local tunnel)"; who actually
connected is visible on the SSH line.

## Seeing what is connected

The **PC Connections** monitor shows who is connected right now
(SSH, VNC, RDP and the local AI services), with the device name
when it comes through Tailscale. Sound and popup alerts fire
**only for genuinely new connections**: whoever is already
connected at startup is the baseline (no alert), new sessions from
the same device do not re-alert, and a device that leaves and
returns within 10 minutes does not alert again. Entries and exits
are logged with the time.

## UI-TARS and background services

UI-TARS runs hidden by the clock, with no taskbar window, and is
shown/hidden from the tray without being killed. Background
services (Unsloth, ComfyUI, Ollama, OpenJarvis) start without
visible windows; the assistant's work itself stays visible on
screen so the owner can follow and learn.

## Security rules

- Never publish or commit: private keys, passwords, API keys,
  Tailscale approval links, or the tailnet addresses of real
  machines. Public keys are pasted through the menu module, not
  committed to the repository.
- Revoke at any time: remove the assistant's line from the
  authorized-keys file, stop `sshd` / `uvnc_service`, use the
  menu's disable-access option, or remove the device in Tailscale.
- The assistant never deletes without an approved list, never
  sends messages and never spends money without express
  authorization.
- If the owner is remote, do not touch Tailscale, SSH or VNC
  settings in a way that could cut the connection; verify the
  connection before and after any change.
