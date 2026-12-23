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
  Avisar ('Acesso ligado, UI-TARS aberto. ' + (Estado))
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
$itemEstado = $menu.Items.Add('Estado')
$itemEstado.Add_Click({ Avisar (Estado) })
$itemLigar = $menu.Items.Add('Ligar acesso (SSH + VNC)')
$itemLigar.Add_Click({ Ligar })
$itemDesligar = $menu.Items.Add('Desligar acesso')
$itemDesligar.Add_Click({ Desligar })
[void]$menu.Items.Add('-')
$itemMenu = $menu.Items.Add('Menu de instalacao')
$itemMenu.Add_Click({ Start-Process powershell -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $PSScriptRoot 'MENU-VISAO-PC-v1.0.0.ps1') })
$itemTars = $menu.Items.Add('Abrir UI-TARS')
$itemTars.Add_Click({ AbrirUITars })
$itemVnc = $menu.Items.Add('Definicoes UltraVNC')
$itemVnc.Add_Click({ Start-Process 'C:\Program Files\uvnc\UltraVNC\winvnc.exe' -ArgumentList '-settings' -Verb RunAs })
[void]$menu.Items.Add('-')
$itemSair = $menu.Items.Add('Sair')
$itemSair.Add_Click({ $icone.Visible = $false; [System.Windows.Forms.Application]::Exit() })
$icone.ContextMenuStrip = $menu
$icone.Add_DoubleClick({ Start-Process 'wscript.exe' -ArgumentList ('"' + (Join-Path $PSScriptRoot 'MENU-VISAO-PC.vbs') + '"') })
Avisar ('Visao PC no relogio. ' + (Estado))
[System.Windows.Forms.Application]::Run()
