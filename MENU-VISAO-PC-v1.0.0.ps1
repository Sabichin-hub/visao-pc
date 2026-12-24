# Visao PC - Menu configuravel de instalacao v1.0.0
# Copyright (c) 2026 Wagner Guimaraes Cilento Junior (GitHub: Sabichin-hub)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Visao PC v1.0.0 - Installation Menu'
$form.Size = New-Object System.Drawing.Size(560,960)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Segoe UI',10)

$titulo = New-Object System.Windows.Forms.Label
$titulo.Text = 'Visao PC - give the assistant access'
$titulo.Font = New-Object System.Drawing.Font('Segoe UI',14,[System.Drawing.FontStyle]::Bold)
$titulo.Location = New-Object System.Drawing.Point(20,15)
$titulo.AutoSize = $true
$form.Controls.Add($titulo)

$sub = New-Object System.Windows.Forms.Label
$sub.Text = 'Choose what to install. Everything inside the private Tailscale network.'
$sub.Location = New-Object System.Drawing.Point(20,50)
$sub.AutoSize = $true
$form.Controls.Add($sub)

$lang = New-Object System.Windows.Forms.ComboBox
$lang.Items.AddRange(@('English','Portugues'))
$lang.SelectedIndex = 0
$lang.Location = New-Object System.Drawing.Point(430,10)
$lang.Size = New-Object System.Drawing.Size(100,25)
$form.Controls.Add($lang)
$opcoes = @(
  @('Tailscale (private network)',$true),
  @('OpenSSH Server (remote commands)',$true),
  @('UltraVNC (screen, mouse and keyboard)',$true),
  @('Gemini CLI (local agent, needs Node.js)',$true),
  @('Local Gemini proxy (Unsloth local model)',$true),
  @('Enable/disable scripts on desktop',$true),
  @('UI-TARS Desktop (local graphical agent)',$true),
  @('Unsloth Studio (local models)',$true)
)
$checks = @()
$y = 90
foreach ($o in $opcoes) {
  $c = New-Object System.Windows.Forms.CheckBox
  $c.Text = $o[0]; $c.Checked = $o[1]
  $c.Location = New-Object System.Drawing.Point(30,$y)
  $c.AutoSize = $true
  $form.Controls.Add($c); $checks += $c; $y += 32
}

$log = New-Object System.Windows.Forms.TextBox
$log.Multiline = $true; $log.ReadOnly = $true
$log.ScrollBars = 'Vertical'
$log.Location = New-Object System.Drawing.Point(20,590)
$log.Size = New-Object System.Drawing.Size(500,130)
$form.Controls.Add($log)
function Registar($m){ $log.AppendText($m + "`r`n") }

function Instalar {
  Registar 'Installing selected...'
  if ($checks[0].Checked) {
    if (-not (Test-Path 'C:\Program Files\Tailscale\tailscale.exe')) {
      winget install --id Tailscale.Tailscale --exact --silent --accept-package-agreements --accept-source-agreements
    }
    Registar 'Tailscale installed. Opening sign-in in the browser...'
    $log.Refresh()
    Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe' -ErrorAction SilentlyContinue
    $job = Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }
    if (Wait-Job $job -Timeout 20) { Receive-Job $job | Out-Null; Registar 'Tailscale connected.' }
    else { Stop-Job $job; Registar 'Tailscale sign-in pending in the browser. Finish sign-in, then press Check everything is OK. Continuing install...' }
    Remove-Job $job -Force -ErrorAction SilentlyContinue
  }
  if ($checks[1].Checked) {
    $cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1
    if ($cap.State -ne 'Installed') { Add-WindowsCapability -Online -Name $cap.Name }
    Set-Service sshd -StartupType Automatic; Start-Service sshd
    Registar 'SSH running.'
  }
  if ($checks[2].Checked) {
    if (-not (Test-Path 'C:\Program Files\uvnc\UltraVNC\winvnc.exe')) {
      winget install --id uvncbvba.UltraVNC --exact --silent --accept-package-agreements --accept-source-agreements
    }
    & 'C:\Program Files\uvnc\UltraVNC\winvnc.exe' -install
    Start-Sleep -Seconds 3
    Get-NetFirewallRule -DisplayName 'UltraVNC Server*' -ErrorAction SilentlyContinue | ForEach-Object {
      $_ | Get-NetFirewallAddressFilter | Set-NetFirewallAddressFilter -RemoteAddress '100.64.0.0/10'
    }
    Get-NetFirewallRule -DisplayName 'UltraVNC Viewer*' -ErrorAction SilentlyContinue | Disable-NetFirewallRule
    Registar 'UltraVNC running, firewall Tailscale only. Set the VNC password in settings.'
  }
  if ($checks[3].Checked) {
    if (Get-Command node -ErrorAction SilentlyContinue) {
      if (-not (Get-Command gemini -ErrorAction SilentlyContinue)) { npm install -g @google/gemini-cli }
      Registar ('Gemini CLI: ' + (gemini --version))
    } else { Registar 'Node.js not found. Install Node 20+ and run again.' }
  }
  if ($checks[4].Checked) {
    Copy-Item (Join-Path $PSScriptRoot 'proxy-gemini-unsloth.py') $env:USERPROFILE -Force -ErrorAction SilentlyContinue
    Registar 'Local Gemini proxy copied to your folder.'
  }
  if ($checks[5].Checked) {
    $desktop = [Environment]::GetFolderPath('Desktop')
    foreach ($f in 'VISAO-ENABLE-ACCESS-v1.0.0.bat','VISAO-DISABLE-ACCESS-v1.0.0.bat','visao-enable-access-v1.0.0.ps1','visao-disable-access-v1.0.0.ps1') {
      Copy-Item (Join-Path $PSScriptRoot $f) $desktop -Force -ErrorAction SilentlyContinue
    }
    Registar 'Enable/disable scripts on desktop.'
  }
  if ($checks[6].Checked) {
    $uitars = Join-Path $env:LOCALAPPDATA 'UiTars\UI-TARS.exe'
    if (-not (Test-Path $uitars)) {
      Registar 'Installing UI-TARS Desktop...'
      $log.Refresh()
      winget install --id ByteDance.UI-TARS --exact --silent --accept-package-agreements --accept-source-agreements
    }
    if (Test-Path $uitars) { Registar 'UI-TARS installed.' } else { Registar 'UI-TARS install did not finish. Check winget and try again.' }
  }
  if ($checks[7].Checked) {
    if (PortaAberta 8888) { Registar 'Unsloth already running.' }
    else {
      Registar 'Installing Unsloth Studio (official installer, this can take a while)...'
      $log.Refresh()
      irm https://unsloth.ai/install.ps1 | iex
      Registar 'Unsloth Studio installed. Open it and load a model.'
    }
  }
  Registar '=== DONE === Now read CONNECT-TO-AI.md.'
}

$btnInstalar = New-Object System.Windows.Forms.Button
$btnInstalar.Text = 'Install selected'
$btnInstalar.Location = New-Object System.Drawing.Point(20,735)
$btnInstalar.Size = New-Object System.Drawing.Size(200,40)
$btnInstalar.Add_Click({ Instalar })
$form.Controls.Add($btnInstalar)

$btnLigar = New-Object System.Windows.Forms.Button
$btnLigar.Text = 'Enable access'
$btnLigar.Location = New-Object System.Drawing.Point(235,735)
$btnLigar.Size = New-Object System.Drawing.Size(130,40)
$btnLigar.Add_Click({ Start-Process (Join-Path $PSScriptRoot 'VISAO-ENABLE-ACCESS-v1.0.0.bat') })
$form.Controls.Add($btnLigar)

$btnDesligar = New-Object System.Windows.Forms.Button
$btnDesligar.Text = 'Disable access'
$btnDesligar.Location = New-Object System.Drawing.Point(380,735)
$btnDesligar.Size = New-Object System.Drawing.Size(140,40)
$btnDesligar.Add_Click({ Start-Process (Join-Path $PSScriptRoot 'VISAO-DISABLE-ACCESS-v1.0.0.bat') })
$form.Controls.Add($btnDesligar)

function IniciarTudo {
  Registar '=== INICIAR TUDO ==='
  $job = Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }; if (-not (Wait-Job $job -Timeout 20)) { Stop-Job $job; Registar 'Tailscale sign-in pending in the browser.' }; Remove-Job $job -Force -ErrorAction SilentlyContinue
  Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe' -ErrorAction SilentlyContinue
  Registar 'Tailscale open.'
  foreach ($s in 'sshd','uvnc_service') { try { Start-Service $s -ErrorAction Stop; Registar "$s a correr." } catch { Registar "$s ja estava a correr ou precisa de administrador." } }
  if (-not (Get-Process 'UI-TARS' -ErrorAction SilentlyContinue)) { Start-Process (Join-Path $env:LOCALAPPDATA 'UiTars\UI-TARS.exe') -ErrorAction SilentlyContinue }
  Registar 'UI-TARS open.'
  Start-Process 'powershell.exe' -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $PSScriptRoot 'VISAO-PC-TRAY-v1.0.0.ps1')
  Registar 'Tray icon started.'
  IniciarServicosIA
  Registar 'Everything enabled.'
}
function PararPorPadrao($nome, $padroes) {
  $achou = $false
  Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
    Where-Object { $proc = $_; $proc.ProcessId -ne $PID -and $proc.CommandLine -notlike '*MENU-VISAO-PC*' -and (@($padroes | Where-Object { $proc.CommandLine -like $_ -or $proc.ExecutablePath -like $_ }).Count -gt 0) } |
    ForEach-Object { $achou = $true; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue; Registar "$nome stopped (PID $($_.ProcessId))." }
  if (-not $achou) { Registar "$nome was not running." }
}
function PararPorPorta($nome, $porta) {
  $achou = $false
  Get-NetTCPConnection -LocalPort $porta -State Listen -ErrorAction SilentlyContinue |
    Select-Object -ExpandProperty OwningProcess -Unique |
    Where-Object { $_ -ne $PID } |
    ForEach-Object { $achou = $true; Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue; Registar "$nome stopped (port $porta, PID $_)." }
  if (-not $achou) { Registar "$nome was not listening on port $porta." }
}
function PararTudo {
  $pt = ($lang.SelectedIndex -eq 1)
  if ($pt) { $msg = 'Parar tudo descarrega/para o Unsloth, ComfyUI, Ollama/OpenJarvis e OpenCode, fecha o UI-TARS e o icone do relogio e para UltraVNC, SSH e Tailscale. Liberta RAM e VRAM para jogar. O assistente perde o acesso a este PC ate carregares em Iniciar tudo. Continuar?' ; $tit = 'Parar tudo' }
  else { $msg = 'Stop everything unloads/stops Unsloth, ComfyUI, Ollama/OpenJarvis and OpenCode, closes UI-TARS and the tray icon and stops UltraVNC, SSH and Tailscale. It frees RAM and VRAM for gaming. The assistant loses access to this PC until you press Start everything. Continue?' ; $tit = 'Stop everything' }
  $r = [System.Windows.Forms.MessageBox]::Show($msg, $tit, 'YesNo', 'Warning')
  if ($r -ne 'Yes') { Registar 'Stop everything cancelled.'; return }
  Registar '=== STOP EVERYTHING ==='
  # 1. Unsloth (only if selected): try to unload the model via API, then stop the server (frees VRAM)
  if ($checksIA[3].Checked) {
  $unloaded = $false
  foreach ($u in 'http://127.0.0.1:8888/models/unload','http://127.0.0.1:8888/v1/models/unload','http://127.0.0.1:8888/unload') {
    try {
      $h = @{}; if ($env:UNSLOTH_API_KEY) { $h['Authorization'] = 'Bearer ' + $env:UNSLOTH_API_KEY }
      Invoke-WebRequest $u -Method Post -Headers $h -TimeoutSec 5 -UseBasicParsing | Out-Null
      Registar "Unsloth model unloaded via $u"; $unloaded = $true; break
    } catch { }
  }
  if (-not $unloaded) { Registar 'Unsloth unload endpoint not available; stopping the server instead.' }
  PararPorPorta 'Unsloth' 8888
  PararPorPadrao 'Unsloth' @('*unsloth*','*llama-server*')
  } else { Registar 'Unsloth not selected; left running.' }
  # 2. ComfyUI (only if selected, frees VRAM)
  if ($checksIA[1].Checked) {
    PararPorPorta 'ComfyUI' 8188
    PararPorPadrao 'ComfyUI' @('*ComfyUI*main.py*','*ComfyUI_windows_portable*')
  } else { Registar 'ComfyUI not selected; left running.' }
  # 3. Ollama and OpenJarvis (only if selected)
  if ($checksIA[2].Checked) { PararPorPadrao 'OpenJarvis' @('*openjarvis*','*jarvis.cmd*','*jarvis chat*') }
  else { Registar 'OpenJarvis not selected; left running.' }
  if ($checksIA[0].Checked) {
    Stop-Process -Name 'ollama','ollama app' -Force -ErrorAction SilentlyContinue
    PararPorPorta 'Ollama' 11434
    Registar 'Ollama stopped.'
  } else { Registar 'Ollama not selected; left running.' }
  # 4. OpenCode local
  Stop-Process -Name 'opencode' -Force -ErrorAction SilentlyContinue
  PararPorPadrao 'OpenCode' @('*opencode*')
  # 5. UI-TARS and tray icon
  Stop-Process -Name 'UI-TARS' -Force -ErrorAction SilentlyContinue
  Registar 'UI-TARS closed.'
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -like '*VISAO-PC-TRAY*' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
  Registar 'Tray icon closed.'
  # 6. Access services last, so the log above completes before access is cut
  foreach ($s in 'uvnc_service','sshd') { try { Stop-Service $s -Force -ErrorAction Stop; Registar "$s stopped." } catch { Registar "$s already stopped or needs administrator." } }
  & 'C:\Program Files\Tailscale\tailscale.exe' down 2>$null
  Registar 'Tailscale disconnected. Everything stopped. RAM and VRAM freed for gaming.'
}
function Verificar {
  Registar '=== VERIFICAR ==='
  foreach ($s in 'Tailscale','sshd','uvnc_service') {
    $svc = Get-Service $s -ErrorAction SilentlyContinue
    if ($svc) { Registar "$s : $($svc.Status)" } else { Registar "$s : NAO INSTALADO" }
  }
  foreach ($proc in 'tailscale-ipn','UI-TARS','winvnc') {
    if (Get-Process $proc -ErrorAction SilentlyContinue) { Registar "$proc : open" } else { Registar "$proc : closed" }
  }
  $portasIA = @(11434,8188,0,8888)
  for ($i = 0; $i -lt 4; $i++) {
    if (-not $checksIA[$i].Checked) { Registar "$($servicosIA[$i]) : not selected"; continue }
    if ($portasIA[$i] -gt 0) {
      if (PortaAberta $portasIA[$i]) { Registar "$($servicosIA[$i]) : running (port $($portasIA[$i]))" }
      else { Registar "$($servicosIA[$i]) : NOT running (port $($portasIA[$i]))" }
    } else {
      $pJarvis = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*openjarvis*' -or $_.CommandLine -like '*jarvis chat*' }
      if ($pJarvis) { Registar 'OpenJarvis : open' } else { Registar 'OpenJarvis : closed' }
    }
  }
  Registar 'Check finished.'
}
$btnIniciar = New-Object System.Windows.Forms.Button
$btnIniciar.Text = 'Start everything'
$btnIniciar.Location = New-Object System.Drawing.Point(20,785)
$btnIniciar.Size = New-Object System.Drawing.Size(150,40)
$btnIniciar.Add_Click({ IniciarTudo })
$form.Controls.Add($btnIniciar)
$btnVerificar = New-Object System.Windows.Forms.Button
$btnVerificar.Text = 'Check everything is OK'
$btnVerificar.Location = New-Object System.Drawing.Point(185,785)
$btnVerificar.Size = New-Object System.Drawing.Size(195,40)
$btnVerificar.Add_Click({ Verificar })
$form.Controls.Add($btnVerificar)
$btnParar = New-Object System.Windows.Forms.Button
$btnParar.Text = 'Stop everything'
$btnParar.Location = New-Object System.Drawing.Point(395,785)
$btnParar.Size = New-Object System.Drawing.Size(125,40)
$btnParar.Add_Click({ PararTudo })
$form.Controls.Add($btnParar)

# Local model settings
$lblDef = New-Object System.Windows.Forms.Label
$lblDef.Text = 'Local model settings'
$lblDef.Font = New-Object System.Drawing.Font('Segoe UI',11,[System.Drawing.FontStyle]::Bold)
$lblDef.Location = New-Object System.Drawing.Point(20,320); $lblDef.AutoSize = $true
$form.Controls.Add($lblDef)
$camposDef = @(
  @('Unsloth URL','http://127.0.0.1:8888/v1'),
  @('Ollama URL','http://127.0.0.1:11434/v1'),
  @('Local model (fast-chat = loaded)','fast-chat'),
  @('Gemini model','gemini-3.5-flash-lite')
)
$txtDef = @(); $yd = 350
foreach ($cd in $camposDef) {
  $l = New-Object System.Windows.Forms.Label
  $l.Text = $cd[0]; $l.Location = New-Object System.Drawing.Point(20,$yd); $l.AutoSize = $true
  $form.Controls.Add($l)
  $t = New-Object System.Windows.Forms.TextBox
  $t.Text = $cd[1]; $t.Location = New-Object System.Drawing.Point(250,$yd); $t.Size = New-Object System.Drawing.Size(270,25)
  $form.Controls.Add($t); $txtDef += $t; $yd += 32
}
# Local AI services: choose which ones Start/Stop/Check include
$lblIA = New-Object System.Windows.Forms.Label
$lblIA.Text = 'Local AI services (Start/Stop/Check)'
$lblIA.Font = New-Object System.Drawing.Font('Segoe UI',11,[System.Drawing.FontStyle]::Bold)
$lblIA.Location = New-Object System.Drawing.Point(20,490); $lblIA.AutoSize = $true
$form.Controls.Add($lblIA)
$servicosIA = @('Ollama','ComfyUI','OpenJarvis','Unsloth')
$checksIA = @(); $xIA = 30
foreach ($sIA in $servicosIA) {
  $cIA = New-Object System.Windows.Forms.CheckBox
  $cIA.Text = $sIA; $cIA.Checked = $true
  $cIA.Location = New-Object System.Drawing.Point($xIA,520); $cIA.AutoSize = $true
  $form.Controls.Add($cIA); $checksIA += $cIA; $xIA += 125
}
# Restore saved choices if present
try {
  $cfgPath = Join-Path $PSScriptRoot 'visao-pc-config.json'
  if (Test-Path $cfgPath) {
    $cfgSaved = Get-Content $cfgPath -Raw | ConvertFrom-Json
    if ($null -ne $cfgSaved.ollama) { $checksIA[0].Checked = [bool]$cfgSaved.ollama }
    if ($null -ne $cfgSaved.comfyui) { $checksIA[1].Checked = [bool]$cfgSaved.comfyui }
    if ($null -ne $cfgSaved.openjarvis) { $checksIA[2].Checked = [bool]$cfgSaved.openjarvis }
    if ($null -ne $cfgSaved.unsloth) { $checksIA[3].Checked = [bool]$cfgSaved.unsloth }
  }
} catch { }
function PortaAberta($porta) {
  return [bool](Get-NetTCPConnection -LocalPort $porta -State Listen -ErrorAction SilentlyContinue)
}
function IniciarServicosIA {
  if ($checksIA[0].Checked) {
    if (PortaAberta 11434) { Registar 'Ollama already running.' }
    else {
      $ollamaExe = (Get-Command ollama -ErrorAction SilentlyContinue).Source
      if (-not $ollamaExe) { $ollamaExe = Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe' }
      if (Test-Path $ollamaExe) { Start-Process $ollamaExe -ArgumentList 'serve' -WindowStyle Hidden; Registar 'Ollama started.' }
      else { Registar 'Ollama not found.' }
    }
  }
  if ($checksIA[1].Checked) {
    if (PortaAberta 8188) { Registar 'ComfyUI already running.' }
    elseif (Test-Path (Join-Path $env:USERPROFILE 'visao-local\ComfyUI.bat')) { Start-Process (Join-Path $env:USERPROFILE 'visao-local\ComfyUI.bat') -WindowStyle Hidden; Registar 'ComfyUI started.' }
    else { Registar 'ComfyUI.bat not found.' }
  }
  if ($checksIA[2].Checked) {
    if (Test-Path (Join-Path $env:USERPROFILE 'visao-local\OpenJarvis.bat')) { Start-Process (Join-Path $env:USERPROFILE 'visao-local\OpenJarvis.bat'); Registar 'OpenJarvis started.' }
    else { Registar 'OpenJarvis.bat not found.' }
  }
  if ($checksIA[3].Checked) {
    if (PortaAberta 8888) { Registar 'Unsloth already running.' }
    else {
      $task = Get-ScheduledTask -TaskName 'VisaoUnslothStart' -ErrorAction SilentlyContinue
      if ($task) { Start-ScheduledTask -TaskName 'VisaoUnslothStart'; Registar 'Unsloth started (scheduled task).' }
      else { Registar 'Unsloth start task not found; open Unsloth Studio manually.' }
    }
  }
}
function GuardarDefinicoes {
  $cfg = @{ unsloth_url=$txtDef[0].Text; ollama_url=$txtDef[1].Text; modelo_local=$txtDef[2].Text; modelo_gemini=$txtDef[3].Text; ollama=$checksIA[0].Checked; comfyui=$checksIA[1].Checked; openjarvis=$checksIA[2].Checked; unsloth=$checksIA[3].Checked }
  $cfg | ConvertTo-Json | Set-Content (Join-Path $PSScriptRoot 'visao-pc-config.json') -Encoding UTF8
  Registar 'Definicoes guardadas em visao-pc-config.json'
}
function TestarModelos {
  foreach ($u in $txtDef[0].Text,$txtDef[1].Text) {
    try { $r = Invoke-WebRequest ($u.TrimEnd('/') + '/models') -TimeoutSec 5 -UseBasicParsing; Registar "$u : OK ($($r.StatusCode))" }
    catch { Registar "$u : sem resposta" }
  }
}
$btnGuardar = New-Object System.Windows.Forms.Button
$btnGuardar.Text = 'Save settings'; $btnGuardar.Location = New-Object System.Drawing.Point(20,845); $btnGuardar.Size = New-Object System.Drawing.Size(200,40)
$btnGuardar.Add_Click({ GuardarDefinicoes }); $form.Controls.Add($btnGuardar)
$btnTestar = New-Object System.Windows.Forms.Button
$btnTestar.Text = 'Test models'; $btnTestar.Location = New-Object System.Drawing.Point(235,845); $btnTestar.Size = New-Object System.Drawing.Size(180,40)
$btnTestar.Add_Click({ TestarModelos }); $form.Controls.Add($btnTestar)


$lang.Add_SelectedIndexChanged({
  if ($lang.SelectedIndex -eq 1) {
    $form.Text='Visao PC v1.0.0 - Menu de Instalacao'; $titulo.Text='Visao PC - dar acesso ao assistente'; $sub.Text='Escolhe o que queres instalar.'
    $checks[0].Text='Tailscale (rede privada)'; $checks[1].Text='OpenSSH Server (comandos remotos)'; $checks[2].Text='UltraVNC (ecra, rato e teclado)'; $checks[3].Text='Gemini CLI (agente local, precisa Node.js)'; $checks[4].Text='Proxy Gemini local (modelo local Unsloth)'; $checks[5].Text='Scripts ligar/desligar no ambiente de trabalho'; $checks[6].Text='UI-TARS Desktop (agente grafico local)'; $checks[7].Text='Unsloth Studio (modelos locais)'
    $btnInstalar.Text='Instalar o escolhido'; $btnLigar.Text='Ligar acesso'; $btnDesligar.Text='Desligar acesso'; $btnIniciar.Text='Iniciar tudo'; $btnParar.Text='Parar tudo'; $btnVerificar.Text='Verificar se esta tudo OK'; $btnGuardar.Text='Guardar definicoes'; $btnTestar.Text='Testar modelos'; $lblDef.Text='Definicoes de modelos locais'; $lblIA.Text='Servicos de IA local (Iniciar/Parar/Verificar)'
  } else {
    $form.Text='Visao PC v1.0.0 - Installation Menu'; $titulo.Text='Visao PC - give the assistant access'; $sub.Text='Choose what to install.'
    $checks[0].Text='Tailscale (private network)'; $checks[1].Text='OpenSSH Server (remote commands)'; $checks[2].Text='UltraVNC (screen, mouse and keyboard)'; $checks[3].Text='Gemini CLI (local agent, needs Node.js)'; $checks[4].Text='Local Gemini proxy (Unsloth local model)'; $checks[5].Text='Enable/disable scripts on desktop'; $checks[6].Text='UI-TARS Desktop (local graphical agent)'; $checks[7].Text='Unsloth Studio (local models)'
    $btnInstalar.Text='Install selected'; $btnLigar.Text='Enable access'; $btnDesligar.Text='Disable access'; $btnIniciar.Text='Start everything'; $btnParar.Text='Stop everything'; $btnVerificar.Text='Check everything is OK'; $btnGuardar.Text='Save settings'; $btnTestar.Text='Test models'; $lblDef.Text='Local model settings'; $lblIA.Text='Local AI services (Start/Stop/Check)'
  }
})
[void]$form.ShowDialog()
