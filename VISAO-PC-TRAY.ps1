# Visao PC - unico icone junto ao relogio: mostrar menu compacto, esconder sem matar, sair
# Copyright (c) 2026 Wagner Guimaraes Cilento Junior (GitHub: Sabichin-hub)
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class VisaoWin { [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int c); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l); [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h); [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n); [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n); [DllImport("user32.dll")] public static extern IntPtr GetWindowLongPtr(IntPtr h,int i); [DllImport("user32.dll")] public static extern IntPtr SetWindowLongPtr(IntPtr h,int i,IntPtr v); public delegate bool EnumProc(IntPtr h, IntPtr l); }
"@
$mutex = New-Object System.Threading.Mutex($false,'VisaoPCTrayUnico')
if (-not $mutex.WaitOne(0)) { exit }
$pasta = $PSScriptRoot
$menuScript = Join-Path $pasta 'MENU-VISAO-PC-COMPACTO.ps1'
function ProcessoMenu {
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'MENU-VISAO-PC-COMPACTO\.ps1' } | Select-Object -First 1
}
function MostrarMenu {
  $p = ProcessoMenu
  if (-not $p) {
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',('"' + $menuScript + '"')
    return
  }
  $proc = Get-Process -Id $p.ProcessId -ErrorAction SilentlyContinue
  if ($proc -and $proc.MainWindowHandle -ne [IntPtr]::Zero) {
    [void][VisaoWin]::ShowWindow($proc.MainWindowHandle,9)
    [void][VisaoWin]::SetForegroundWindow($proc.MainWindowHandle)
  }
}
function EsconderMenu {
  $p = ProcessoMenu
  if ($p) {
    $proc = Get-Process -Id $p.ProcessId -ErrorAction SilentlyContinue
    if ($proc -and $proc.MainWindowHandle -ne [IntPtr]::Zero) { [void][VisaoWin]::ShowWindow($proc.MainWindowHandle,0) }
  }
}
# UI-TARS junto com o Visao PC: ao arrancar o tray, liga o lancador do UI-TARS
# escondido (so icone junto ao relogio, sem janela). Desliga-se na caixa
# "Iniciar UI-TARS junto com o Visao PC" do menu (olhos_arranque_junto=false
# em visao-pc-config.json). O mutex do UITARS-TRAY evita duplicados.
$ficheiroLogArranque = Join-Path $pasta 'visao-pc-arranque-uitars.log'
function RegistarArranque([string]$texto) {
  try { Add-Content -Path $ficheiroLogArranque -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ' + $texto) -Encoding UTF8 } catch {}
}
function IniciarUiTarsJunto {
  try {
    $cfgPath = Join-Path $pasta 'visao-pc-config.json'
    if (Test-Path $cfgPath) {
      $cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json
      if ($null -ne $cfg.olhos_arranque_junto -and -not [bool]$cfg.olhos_arranque_junto) {
        RegistarArranque 'UI-TARS junto: desligado na configuracao, nao arrancou.'
        return
      }
    }
  } catch {}
  $lancador = Join-Path $pasta 'UITARS-TRAY.ps1'
  $exeUiTars = Join-Path $env:LOCALAPPDATA 'UiTars\UI-TARS.exe'
  if (-not (Test-Path $lancador)) { RegistarArranque "UI-TARS junto: lancador nao encontrado: $lancador"; return }
  if (-not (Test-Path $exeUiTars)) { RegistarArranque 'UI-TARS junto: UI-TARS.exe nao encontrado, nao arrancou.'; return }
  $ja = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*UITARS-TRAY.ps1*' -and $_.ProcessId -ne $PID })
  if ($ja.Count -gt 0) { RegistarArranque "UI-TARS junto: lancador ja a correr (PID $($ja[0].ProcessId)), sem duplicar."; return }
  try {
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',('"' + $lancador + '"')
    RegistarArranque 'UI-TARS junto: lancador arrancado com o Visao PC (escondido, so no relogio).'
  } catch { RegistarArranque "UI-TARS junto: ERRO a arrancar: $($_.Exception.Message)" }
}
$icone = New-Object System.Windows.Forms.NotifyIcon
$ficheiroIcone = Join-Path $pasta 'VISAO-PC.ico'
if (Test-Path $ficheiroIcone) { $icone.Icon = New-Object System.Drawing.Icon($ficheiroIcone) } else { $icone.Icon = [System.Drawing.SystemIcons]::Shield }
$icone.Text = 'Visao PC'
$icone.Visible = $true
$menu = New-Object System.Windows.Forms.ContextMenuStrip
$mMostrar = $menu.Items.Add('Mostrar menu Visao PC'); $mMostrar.Add_Click({ MostrarMenu })
$mEsconder = $menu.Items.Add('Esconder menu (sem matar)'); $mEsconder.Add_Click({ EsconderMenu })
[void]$menu.Items.Add('-')
$mSair = $menu.Items.Add('Sair'); $mSair.Add_Click({ $icone.Visible=$false; $icone.Dispose(); [System.Windows.Forms.Application]::Exit(); [Environment]::Exit(0) })
$icone.ContextMenuStrip = $menu
$icone.Add_DoubleClick({ MostrarMenu })
$icone.ShowBalloonTip(5000,'Visao PC','Icone junto ao relogio ativo. Clique direito: mostrar, esconder, sair.',[System.Windows.Forms.ToolTipIcon]::Info)
IniciarUiTarsJunto
# Esconder janelas internas WPF/consolas que poluem a barra de tarefas, sem matar servicos
function EsconderLixo {
  $cb=[VisaoWin+EnumProc]{ param($h,$l)
    if([VisaoWin]::IsWindowVisible($h)){
      $t=New-Object System.Text.StringBuilder 512; [void][VisaoWin]::GetWindowText($h,$t,512)
      $c=New-Object System.Text.StringBuilder 256; [void][VisaoWin]::GetClassName($h,$c,256)
      if($t.ToString() -match 'SystemResourceNotify|MediaContextNotification|CiceroUIWndFrame|MSCTFIME|Default IME' -or $c.ToString() -match 'PseudoConsoleWindow|ConsoleWindowClass|CASCADIA'){
        $ex=[VisaoWin]::GetWindowLongPtr($h,-20).ToInt64(); $ex=($ex -bor 0x80) -band (-bnot 0x40000); [void][VisaoWin]::SetWindowLongPtr($h,-20,[IntPtr]$ex)
        [void][VisaoWin]::ShowWindow($h,0)
      }
    }; return $true }
  [void][VisaoWin]::EnumWindows($cb,[IntPtr]::Zero)
}
$timer=New-Object System.Windows.Forms.Timer; $timer.Interval=1500; $timer.Add_Tick({ EsconderLixo }); $timer.Start(); EsconderLixo

# Alerta de ligacoes novas de entrada (SSH/VNC): som + pop-up junto ao relogio,
# so na primeira vez que cada origem+servico aparece. Origens conhecidas ficam
# guardadas em ficheiro e nao repetem o alerta. Log sem segredos: hora, servico,
# origem e porta. Nunca regista palavras-passe, chaves ou conteudo da ligacao.
$ficheiroConhecidas = Join-Path $pasta 'visao-pc-conexoes-conhecidas.txt'
$ficheiroLogAlertas = Join-Path $pasta 'visao-pc-alertas-conexoes.log'
$script:conhecidas = @{}
$script:primeiraLeitura = -not (Test-Path $ficheiroConhecidas)
if (Test-Path $ficheiroConhecidas) {
  Get-Content $ficheiroConhecidas -ErrorAction SilentlyContinue | ForEach-Object {
    $linha = $_.Trim(); if ($linha) { $script:conhecidas[$linha] = $true }
  }
}
function RegistarAlerta([string]$texto) {
  $agora = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
  Add-Content -Path $ficheiroLogAlertas -Value "$agora $texto" -Encoding UTF8
}
function GuardarConhecidas {
  $script:conhecidas.Keys | Sort-Object | Set-Content -Path $ficheiroConhecidas -Encoding UTF8
}
function VerificarConexoesNovas {
  try {
    $ligacoes = Get-NetTCPConnection -State Established -ErrorAction Stop |
      Where-Object { $_.LocalPort -in 22,5900,5800 }
  } catch { return }
  $mudou = $false
  foreach ($lig in $ligacoes) {
    $servico = switch ($lig.LocalPort) { 22 {'SSH'} 5900 {'VNC'} 5800 {'VNC web'} default {"porta $($lig.LocalPort)"} }
    $origem = $lig.RemoteAddress
    # Chave sem porta remota: reconexoes da mesma origem ao mesmo servico nao repetem.
    $chave = "$servico|$origem|$($lig.LocalPort)"
    if ($script:conhecidas.ContainsKey($chave)) { continue }
    $script:conhecidas[$chave] = $true; $mudou = $true
    if ($script:primeiraLeitura) {
      RegistarAlerta "CONHECIDA (sem alerta, leitura inicial) servico=$servico origem=$origem porta=$($lig.LocalPort)"
    } else {
      RegistarAlerta "NOVA LIGACAO servico=$servico origem=$origem porta=$($lig.LocalPort)"
      try { [System.Media.SystemSounds]::Exclamation.Play() } catch {}
      try { [Console]::Beep(880,250) } catch {}
      $icone.ShowBalloonTip(10000,'Visao PC - nova ligacao',
        "Nova ligacao $servico de $origem (porta $($lig.LocalPort)). Se nao foste tu, desliga o acesso no menu.",
        [System.Windows.Forms.ToolTipIcon]::Warning)
    }
  }
  if ($mudou) { GuardarConhecidas }
  if ($script:primeiraLeitura) {
    $script:primeiraLeitura = $false
    if (-not (Test-Path $ficheiroConhecidas)) { GuardarConhecidas }
    RegistarAlerta "ALERTA ATIVO servicos=SSH,VNC conhecidas=$($script:conhecidas.Count)"
  }
}
$icone.Add_BalloonTipClicked({ MostrarMenu })
$timerAlertas=New-Object System.Windows.Forms.Timer; $timerAlertas.Interval=3000
$timerAlertas.Add_Tick({ VerificarConexoesNovas }); $timerAlertas.Start(); VerificarConexoesNovas
[System.Windows.Forms.Application]::Run()
