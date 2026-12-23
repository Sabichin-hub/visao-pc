# Clean PC test checklist

## Before
- [ ] Windows 11 PC, administrator account, internet.
- [ ] Tailscale account ready.
- [ ] Download the repository ZIP and extract it.

## Install
- [ ] Double-click INSTALL-VISAO-PC.bat, accept administrator.
- [ ] Log in to Tailscale when the browser opens.
- [ ] Wait for the end: install-visao-pc.log with no errors.
- [ ] Confirm sshd and uvnc_service are running.
- [ ] Set the VNC password in UltraVNC Server settings.
- [ ] Enable/disable scripts on the desktop.

## Verify
- [ ] Double-click VISAO-ENABLE-ACCESS-v1.0.0.bat.
- [ ] Assistant connects by SSH key, no password.
- [ ] Assistant sees the screen by VNC and clicks as agreed.
- [ ] Gemini CLI answers: gemini --version.
- [ ] Double-click VISAO-DISABLE-ACCESS-v1.0.0.bat.
- [ ] Assistant confirms it can no longer connect.

## Record
- Total install time, errors with screenshots, missing pieces.
