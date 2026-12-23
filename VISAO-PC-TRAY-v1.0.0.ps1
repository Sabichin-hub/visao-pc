# Visao PC - icone no relogio v1.0.0 (um so icone: SSH, VNC, Tailscale)
# Copyright (c) 2026 Wagner Guimaraes Cilento Junior (GitHub: Sabichin-hub)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$icone = New-Object System.Windows.Forms.NotifyIcon
$ficheiroIcone = Join-Path $PSScriptRoot 'VISAO-PC.ico'
if (Test-Path $ficheiroIcone) { $icone.Icon = New-Object System.Drawing.Icon($ficheiroIcone) } else { $icone.Icon = [System.Drawing.SystemIcons]::Shield }
$icone.Text = 'Visao PC - acesso do assistente'
$icone.Visible = $true

function Estado {
  $ssh = (Get-Service sshd -ErrorAction SilentlyContinue).Status
  $vnc = (Get-Service uvnc_service -ErrorAction SilentlyContinue).Status
  $ts  = (Get-Service Tailscale -ErrorAction SilentlyContinue).Status
  return "SSH: $ssh | VNC: $vnc | Tailscale: $ts"
}
function Avisar($m){ $icone.ShowBalloonTip(4000,'Visao PC',$m,[System.Windows.Forms.ToolTipIcon]::Info) }
function Ligar {
  & 'C:\Program Files\Tailscale\tailscale.exe' up
  Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe' -ErrorAction SilentlyContinue 2>$null
  Start-Service sshd -ErrorAction SilentlyContinue
  Start-Service uvnc_service -ErrorAction SilentlyContinue
  AbrirUITars
  Avisar ('Access enabled, UI-TARS open. ' + (Estado))
}
function AbrirUITars {
  if (-not (Get-Process 'UI-TARS' -ErrorAction SilentlyContinue)) {
    Start-Process 'C:\Users\allse\AppData\Local\UiTars\UI-TARS.exe' -ErrorAction SilentlyContinue
  }
  Avisar 'UI-TARS aberto.'
}
function Desligar {
  Stop-Service sshd -ErrorAction SilentlyContinue
  Stop-Service uvnc_service -ErrorAction SilentlyContinue
  & 'C:\Program Files\Tailscale\tailscale.exe' down 2>$null
  Avisar 'Acesso desligado.'
}

$menu = New-Object System.Windows.Forms.ContextMenuStrip
$itemEstado = $menu.Items.Add('Status')
$itemEstado.Add_Click({ Avisar (Estado) })
$itemLigar = $menu.Items.Add('Enable access (SSH + VNC)')
$itemLigar.Add_Click({ Ligar })
$itemDesligar = $menu.Items.Add('Disable access')
$itemDesligar.Add_Click({ Desligar })
[void]$menu.Items.Add('-')
$itemMenu = $menu.Items.Add('Installation menu')
$itemMenu.Add_Click({ Start-Process powershell -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $PSScriptRoot 'MENU-VISAO-PC-v1.0.0.ps1') })
$itemTars = $menu.Items.Add('Open UI-TARS')
$itemTars.Add_Click({ AbrirUITars })
$itemVnc = $menu.Items.Add('UltraVNC settings')
$itemVnc.Add_Click({ Start-Process 'C:\Program Files\uvnc\UltraVNC\winvnc.exe' -ArgumentList '-settings' -Verb RunAs })
[void]$menu.Items.Add('-')
$itemSair = $menu.Items.Add('Exit')
$itemSair.Add_Click({ $icone.Visible = $false; [System.Windows.Forms.Application]::Exit() })
$icone.ContextMenuStrip = $menu
$icone.Add_DoubleClick({ Start-Process 'wscript.exe' -ArgumentList ('"' + (Join-Path $PSScriptRoot 'MENU-VISAO-PC.vbs') + '"') })
Avisar ('Visao PC in tray. ' + (Estado))
[System.Windows.Forms.Application]::Run()
