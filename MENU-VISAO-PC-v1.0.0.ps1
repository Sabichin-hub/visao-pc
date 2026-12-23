# Visao PC - Menu configuravel de instalacao v1.0.0
# Copyright (c) 2026 Wagner Guimaraes Cilento Junior (GitHub: Sabichin-hub)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Visao PC v1.0.0 - Menu de Instalacao'
$form.Size = New-Object System.Drawing.Size(560,640)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Segoe UI',10)

$titulo = New-Object System.Windows.Forms.Label
$titulo.Text = 'Visao PC - dar acesso ao assistente'
$titulo.Font = New-Object System.Drawing.Font('Segoe UI',14,[System.Drawing.FontStyle]::Bold)
$titulo.Location = New-Object System.Drawing.Point(20,15)
$titulo.AutoSize = $true
$form.Controls.Add($titulo)

$sub = New-Object System.Windows.Forms.Label
$sub.Text = 'Escolhe o que queres instalar. Tudo dentro da rede privada Tailscale.'
$sub.Location = New-Object System.Drawing.Point(20,50)
$sub.AutoSize = $true
$form.Controls.Add($sub)

$opcoes = @(
  @('Tailscale (rede privada)',$true),
  @('OpenSSH Server (comandos remotos)',$true),
  @('UltraVNC (ecra, rato e teclado)',$true),
  @('Gemini CLI (agente local, precisa Node.js)',$true),
  @('Proxy Gemini local (modelo local Unsloth)',$true),
  @('Scripts ligar/desligar no ambiente de trabalho',$true),
  @('UI-TARS Desktop (agente grafico local)',$false)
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
$log.Location = New-Object System.Drawing.Point(20,330)
$log.Size = New-Object System.Drawing.Size(500,180)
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
    foreach ($f in 'VISAO-LIGAR-ACESSO-v1.0.0.bat','VISAO-DESLIGAR-ACESSO-v1.0.0.bat','visao-ligar-acesso-v1.0.0.ps1','visao-desligar-acesso-v1.0.0.ps1') {
      Copy-Item (Join-Path $PSScriptRoot $f) $desktop -Force -ErrorAction SilentlyContinue
    }
    Registar 'Scripts ligar/desligar no ambiente de trabalho.'
  }
  if ($checks[6].Checked) { Registar 'UI-TARS: instala a partir do site oficial e o script de ligar acesso abre-o.' }
  Registar '=== FIM === Agora le CONECTAR-A-IA.md para ligar o assistente.'
}

$btnInstalar = New-Object System.Windows.Forms.Button
$btnInstalar.Text = 'Instalar o escolhido'
$btnInstalar.Location = New-Object System.Drawing.Point(20,525)
$btnInstalar.Size = New-Object System.Drawing.Size(200,40)
$btnInstalar.Add_Click({ Instalar })
$form.Controls.Add($btnInstalar)

$btnLigar = New-Object System.Windows.Forms.Button
$btnLigar.Text = 'Ligar acesso'
$btnLigar.Location = New-Object System.Drawing.Point(235,525)
$btnLigar.Size = New-Object System.Drawing.Size(130,40)
$btnLigar.Add_Click({ Start-Process (Join-Path $PSScriptRoot 'VISAO-LIGAR-ACESSO-v1.0.0.bat') })
$form.Controls.Add($btnLigar)

$btnDesligar = New-Object System.Windows.Forms.Button
$btnDesligar.Text = 'Desligar acesso'
$btnDesligar.Location = New-Object System.Drawing.Point(380,525)
$btnDesligar.Size = New-Object System.Drawing.Size(140,40)
$btnDesligar.Add_Click({ Start-Process (Join-Path $PSScriptRoot 'VISAO-DESLIGAR-ACESSO-v1.0.0.bat') })
$form.Controls.Add($btnDesligar)

[void]$form.ShowDialog()
