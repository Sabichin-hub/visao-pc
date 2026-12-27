# Visão PC v1.2.0 — release notes

Coherent v1.2.0 package. Download the release ZIP, extract it, then
double-click `START-HERE.bat` (English) or `START-HERE.bat`
(Português) to open the menu titled **Visão PC v1.2.0**, or run
`INSTALL-VISAO-PC.bat` / `INSTALL-VISAO-PC.bat` for the direct
installer.

## What is in this version

- **One compact menu**: `app/MENU-VISAO-PC.ps1` with tabs
  **Principal / Instalar / Definições**, 18 install components with
  real states, local-model settings, assistant-connection/QR module,
  and **Ligar/Fechar UI-TARS relógio** buttons.
- **One tray icon**: `app/VISAO-PC-TRAY.vbs` starts `app/VISAO-PC-TRAY.ps1`;
  double-clicking the tray icon opens the same v1.2.0 menu.
- **Current launchers, no old version suffixes**:
  `START-HERE.bat`, `START-HERE.bat`, `INSTALL-VISAO-PC.bat`,
  `INSTALL-VISAO-PC.bat`, `app\enable-access.ps1`,
  `app\disable-access.ps1`, `app\enable-access.ps1`,
  `app\disable-access.ps1`, `app\check-requirements.ps1` and
  `app\check-requirements.ps1`. Old duplicate menus and tray scripts
  were removed so a download cannot open an older interface.
- **Corrected Portuguese accents** in the interface and scripts
  (UTF-8 BOM where Windows PowerShell 5.1 needs it).
- **FilmCraft/Shotcut detection** from their real installed paths,
  including per-user installs, without reinstalling what already
  exists.
- **Detached services**: services started by the menu/tray do not
  live inside a closable prompt, and the tray tools never hide or
  close the user's own prompts or applications.
- **Parar Agente stop latch**: pressing stop writes a persistent
  stopped latch before terminating only the agent and its helpers.
  The menu, tray and settings stay open; the agent refuses to start
  or operate until the user explicitly presses **Ligar Agente**.
  Synthetic clicks/keys do not clear the latch.
- **Olhos e Mãos** local agent on `127.0.0.1:18765`, **Conexões do
  PC** new-connection alerts, local video/voice/agents folders, and
  the Gemini local proxy.
- **Security model unchanged**: Tailscale private network, SSH by
  key, UltraVNC loopback-only on `127.0.0.1:5900` with web viewer
  `5800` closed, reached through an SSH tunnel. No VNC password to
  set or share. Never expose port 5900 beyond localhost.
- **Installer**: official Win32-OpenSSH source with signature/hash
  checks, Tailscale-only SSH firewall rule, section-correct
  UltraVNC loopback configuration with socket proof, idempotent
  re-runs and a verification log (`install-visao-pc.log`).

## Honest test status

Proven on the main PC: v1.2.0 menu, 18 install items, tray,
Olhos e Mãos, Parar Agente latch/menu-safe stop, UI-TARS by the
clock, FilmCraft/Shotcut detection and accent fixes.

Not yet proven: a full clean Windows VM install from zero with this
exact v1.2.0 ZIP. Use `CLEAN-PC-TEST.md` /
`docs/pt/CLEAN-PC-TEST_PT.md` for that test and do not claim full
replication until every box passes.
