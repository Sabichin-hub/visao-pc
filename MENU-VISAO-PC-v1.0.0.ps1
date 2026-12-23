# Visao PC - Menu configuravel de instalacao v1.0.0
# Copyright (c) 2026 Wagner Guimaraes Cilento Junior (GitHub: Sabichin-hub)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Visao PC v1.0.0 - Installation Menu'
$form.Size = New-Object System.Drawing.Size(560,860)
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
  @('UI-TARS Desktop (local graphical agent)',$false)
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
$log.Location = New-Object System.Drawing.Point(20,490)
$log.Size = New-Object System.Drawing.Size(500,130)
$form.Controls.Add($log)
function Registar($m){ $log.AppendText($m + "`r`n") }

function Instalar {
  Registar 'A instalar o que escolheste...'
  if ($checks[0].Checked) {
    if (-not (Test-Path 'C:\Program Files\Tailscale\tailscale.exe')) {
      winget install --id Tailscale.Tailscale --exact --silent --accept-package-agreements --accept-source-agreements
    }
    & 'C:\Program Files\Tailscale\tailscale.exe' up
    Registar 'Tailscale ligado. Faz login no navegador se pedir.'
  }
  if ($checks[1].Checked) {
    $cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1
    if ($cap.State -ne 'Installed') { Add-WindowsCapability -Online -Name $cap.Name }
    Set-Service sshd -StartupType Automatic; Start-Service sshd
    Registar 'SSH a correr.'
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
    Registar 'UltraVNC a correr, firewall so Tailscale. Define a palavra-passe VNC nas definicoes.'
  }
  if ($checks[3].Checked) {
    if (Get-Command node -ErrorAction SilentlyContinue) {
      if (-not (Get-Command gemini -ErrorAction SilentlyContinue)) { npm install -g @google/gemini-cli }
      Registar ('Gemini CLI: ' + (gemini --version))
    } else { Registar 'Node.js nao encontrado. Instala Node 20+ e volta a correr.' }
  }
  if ($checks[4].Checked) {
    Copy-Item (Join-Path $PSScriptRoot 'proxy-gemini-unsloth.py') $env:USERPROFILE -Force -ErrorAction SilentlyContinue
    Registar 'Proxy Gemini local copiado para a tua pasta.'
  }
  if ($checks[5].Checked) {
    $desktop = [Environment]::GetFolderPath('Desktop')
    foreach ($f in 'VISAO-ENABLE-ACCESS-v1.0.0.bat','VISAO-DISABLE-ACCESS-v1.0.0.bat','visao-enable-access-v1.0.0.ps1','visao-disable-access-v1.0.0.ps1') {
      Copy-Item (Join-Path $PSScriptRoot $f) $desktop -Force -ErrorAction SilentlyContinue
    }
    Registar 'Enable/disable scripts on desktop.'
  }
  if ($checks[6].Checked) { Registar 'UI-TARS: instala a partir do site oficial e o script de ligar acesso abre-o.' }
  Registar '=== FIM === Agora le CONNECT-TO-AI.md para ligar o assistente.'
}

$btnInstalar = New-Object System.Windows.Forms.Button
$btnInstalar.Text = 'Install selected'
$btnInstalar.Location = New-Object System.Drawing.Point(20,635)
$btnInstalar.Size = New-Object System.Drawing.Size(200,40)
$btnInstalar.Add_Click({ Instalar })
$form.Controls.Add($btnInstalar)

$btnLigar = New-Object System.Windows.Forms.Button
$btnLigar.Text = 'Enable access'
$btnLigar.Location = New-Object System.Drawing.Point(235,635)
$btnLigar.Size = New-Object System.Drawing.Size(130,40)
$btnLigar.Add_Click({ Start-Process (Join-Path $PSScriptRoot 'VISAO-ENABLE-ACCESS-v1.0.0.bat') })
$form.Controls.Add($btnLigar)

$btnDesligar = New-Object System.Windows.Forms.Button
$btnDesligar.Text = 'Disable access'
$btnDesligar.Location = New-Object System.Drawing.Point(380,635)
$btnDesligar.Size = New-Object System.Drawing.Size(140,40)
$btnDesligar.Add_Click({ Start-Process (Join-Path $PSScriptRoot 'VISAO-DISABLE-ACCESS-v1.0.0.bat') })
$form.Controls.Add($btnDesligar)

function IniciarTudo {
  Registar '=== INICIAR TUDO ==='
  & 'C:\Program Files\Tailscale\tailscale.exe' up 2>$null
  Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe' -ErrorAction SilentlyContinue
  Registar 'Tailscale aberto.'
  foreach ($s in 'sshd','uvnc_service') { try { Start-Service $s -ErrorAction Stop; Registar "$s a correr." } catch { Registar "$s ja estava a correr ou precisa de administrador." } }
  if (-not (Get-Process 'UI-TARS' -ErrorAction SilentlyContinue)) { Start-Process 'C:\Users\allse\AppData\Local\UiTars\UI-TARS.exe' -ErrorAction SilentlyContinue }
  Registar 'UI-TARS aberto.'
  Start-Process 'powershell.exe' -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $PSScriptRoot 'VISAO-PC-TRAY-v1.0.0.ps1')
  Registar 'Icone do relogio iniciado. Tudo ligado.'
}
function Verificar {
  Registar '=== VERIFICAR ==='
  foreach ($s in 'Tailscale','sshd','uvnc_service') {
    $svc = Get-Service $s -ErrorAction SilentlyContinue
    if ($svc) { Registar "$s : $($svc.Status)" } else { Registar "$s : NAO INSTALADO" }
  }
  foreach ($proc in 'tailscale-ipn','UI-TARS','winvnc') {
    if (Get-Process $proc -ErrorAction SilentlyContinue) { Registar "$proc : aberto" } else { Registar "$proc : fechado" }
  }
  Registar 'Verificacao terminada.'
}
$btnIniciar = New-Object System.Windows.Forms.Button
$btnIniciar.Text = 'Start everything'
$btnIniciar.Location = New-Object System.Drawing.Point(20,685)
$btnIniciar.Size = New-Object System.Drawing.Size(160,40)
$btnIniciar.Add_Click({ IniciarTudo })
$form.Controls.Add($btnIniciar)
$btnVerificar = New-Object System.Windows.Forms.Button
$btnVerificar.Text = 'Check everything is OK'
$btnVerificar.Location = New-Object System.Drawing.Point(195,685)
$btnVerificar.Size = New-Object System.Drawing.Size(220,40)
$btnVerificar.Add_Click({ Verificar })
$form.Controls.Add($btnVerificar)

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
function GuardarDefinicoes {
  $cfg = @{ unsloth_url=$txtDef[0].Text; ollama_url=$txtDef[1].Text; modelo_local=$txtDef[2].Text; modelo_gemini=$txtDef[3].Text }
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
$btnGuardar.Text = 'Save settings'; $btnGuardar.Location = New-Object System.Drawing.Point(20,745); $btnGuardar.Size = New-Object System.Drawing.Size(200,40)
$btnGuardar.Add_Click({ GuardarDefinicoes }); $form.Controls.Add($btnGuardar)
$btnTestar = New-Object System.Windows.Forms.Button
$btnTestar.Text = 'Test models'; $btnTestar.Location = New-Object System.Drawing.Point(235,745); $btnTestar.Size = New-Object System.Drawing.Size(180,40)
$btnTestar.Add_Click({ TestarModelos }); $form.Controls.Add($btnTestar)


$lang.Add_SelectedIndexChanged({
  if ($lang.SelectedIndex -eq 1) {
    $form.Text='Visao PC v1.0.0 - Menu de Instalacao'; $titulo.Text='Visao PC - dar acesso ao assistente'; $sub.Text='Escolhe o que queres instalar.'
    $checks[0].Text='Tailscale (rede privada)'; $checks[1].Text='OpenSSH Server (comandos remotos)'; $checks[2].Text='UltraVNC (ecra, rato e teclado)'; $checks[3].Text='Gemini CLI (agente local, precisa Node.js)'; $checks[4].Text='Proxy Gemini local (modelo local Unsloth)'; $checks[5].Text='Scripts ligar/desligar no ambiente de trabalho'; $checks[6].Text='UI-TARS Desktop (agente grafico local)'
    $btnInstalar.Text='Instalar o escolhido'; $btnLigar.Text='Ligar acesso'; $btnDesligar.Text='Desligar acesso'; $btnIniciar.Text='Iniciar tudo'; $btnVerificar.Text='Verificar se esta tudo OK'; $btnGuardar.Text='Guardar definicoes'; $btnTestar.Text='Testar modelos'; $lblDef.Text='Definicoes de modelos locais'
  } else {
    $form.Text='Visao PC v1.0.0 - Installation Menu'; $titulo.Text='Visao PC - give the assistant access'; $sub.Text='Choose what to install.'
    $checks[0].Text='Tailscale (private network)'; $checks[1].Text='OpenSSH Server (remote commands)'; $checks[2].Text='UltraVNC (screen, mouse and keyboard)'; $checks[3].Text='Gemini CLI (local agent, needs Node.js)'; $checks[4].Text='Local Gemini proxy (Unsloth local model)'; $checks[5].Text='Enable/disable scripts on desktop'; $checks[6].Text='UI-TARS Desktop (local graphical agent)'
    $btnInstalar.Text='Install selected'; $btnLigar.Text='Enable access'; $btnDesligar.Text='Disable access'; $btnIniciar.Text='Start everything'; $btnVerificar.Text='Check everything is OK'; $btnGuardar.Text='Save settings'; $btnTestar.Text='Test models'; $lblDef.Text='Local model settings'
  }
})
[void]$form.ShowDialog()
