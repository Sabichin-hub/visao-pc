# Visão PC - único ícone junto ao relógio: mostrar menu compacto, esconder sem matar, sair
# Copyright (c) 2026 Wagner Guimaraes Cilento Junior (GitHub: Sabichin-hub)
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
# Esconder SO a propria consola (26 dez 2026, Wagner): a ferramenta de tray
# nunca deixa prompt visivel aberto, e nunca esconde nem fecha prompts ou
# aplicacoes do utilizador. So esta janela, a deste processo.
try {
  Add-Type @"
using System; using System.Runtime.InteropServices;
public class ConsolaPropria { [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int c); }
"@
  $hConsola = [ConsolaPropria]::GetConsoleWindow()
  if ($hConsola -ne [IntPtr]::Zero) { [void][ConsolaPropria]::ShowWindow($hConsola,0) }
} catch {}

Add-Type @"
using System; using System.Runtime.InteropServices;
public class VisaoWin { [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int c); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l); [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h); [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n); [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n); [DllImport("user32.dll")] public static extern IntPtr GetWindowLongPtr(IntPtr h,int i); [DllImport("user32.dll")] public static extern IntPtr SetWindowLongPtr(IntPtr h,int i,IntPtr v); public delegate bool EnumProc(IntPtr h, IntPtr l); }
"@
$mutex = New-Object System.Threading.Mutex($false,'VisaoPCTrayUnico')
if (-not $mutex.WaitOne(0)) { exit }
$pasta = $PSScriptRoot
$pastaPacote = Split-Path $PSScriptRoot -Parent
$menuScript = Join-Path $pasta 'MENU-VISAO-PC.ps1'
function ProcessoMenu {
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'MENU-VISAO-PC\.ps1' } | Select-Object -First 1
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
# UI-TARS junto com o Visão PC: ao arrancar o tray, liga o lançador do UI-TARS
# escondido (só ícone junto ao relógio, sem janela). Desliga-se na caixa
# "Iniciar UI-TARS junto com o Visão PC" do menu (olhos_arranque_junto=false
# em visao-pc-config.json). O mutex do UITARS-TRAY evita duplicados.
$ficheiroLogArranque = Join-Path $pastaPacote 'visao-pc-arranque-uitars.log'
function RegistarArranque([string]$texto) {
  try { Add-Content -Path $ficheiroLogArranque -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ' + $texto) -Encoding UTF8 } catch {}
}
function IniciarUiTarsJunto {
  try {
    $cfgPath = Join-Path $pastaPacote 'visao-pc-config.json'
    if (Test-Path $cfgPath) {
      $cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json
      if ($null -ne $cfg.olhos_arranque_junto -and -not [bool]$cfg.olhos_arranque_junto) {
        RegistarArranque 'UI-TARS junto: desligado na configuração, não arrancou.'
        return
      }
    }
  } catch {}
  $lançador = Join-Path $pasta 'UITARS-TRAY.ps1'
  $exeUiTars = Join-Path $env:LOCALAPPDATA 'UiTars\UI-TARS.exe'
  if (-not (Test-Path $lançador)) { RegistarArranque "UI-TARS junto: lançador não encontrado: $lançador"; return }
  if (-not (Test-Path $exeUiTars)) { RegistarArranque 'UI-TARS junto: UI-TARS.exe não encontrado, não arrancou.'; return }
  $ja = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*UITARS-TRAY.ps1*' -and $_.ProcessId -ne $PID })
  if ($ja.Count -gt 0) { RegistarArranque "UI-TARS junto: lançador já a correr (PID $($ja[0].ProcessId)), sem duplicar."; return }
  try {
    # Destacado via wscript (sem prompt fechavel): fechar prompts nao mata o tray (26 dez 2026).
    $vbsUiTars = Join-Path $pasta 'UITARS-TRAY.vbs'
    if (Test-Path $vbsUiTars) { Start-Process wscript.exe -ArgumentList ('"' + $vbsUiTars + '"') }
    else { Start-Process powershell.exe -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',('"' + $lançador + '"') }
    RegistarArranque 'UI-TARS junto: lançador arrancado com o Visão PC (escondido, só no relógio, destacado sem prompt).'
  } catch { RegistarArranque "UI-TARS junto: ERRO a arrancar: $($_.Exception.Message)" }
}
$icone = New-Object System.Windows.Forms.NotifyIcon
$ficheiroIcone = Join-Path $pastaPacote 'assets\visao-pc.ico'
if (Test-Path $ficheiroIcone) { $icone.Icon = New-Object System.Drawing.Icon($ficheiroIcone) } else { $icone.Icon = [System.Drawing.SystemIcons]::Shield }
$icone.Text = 'Visão PC'
$icone.Visible = $true
$menu = New-Object System.Windows.Forms.ContextMenuStrip
$mMostrar = $menu.Items.Add('Mostrar menu Visão PC'); $mMostrar.Add_Click({ MostrarMenu })
$mEsconder = $menu.Items.Add('Esconder menu (sem matar)'); $mEsconder.Add_Click({ EsconderMenu })
[void]$menu.Items.Add('-')
$mSair = $menu.Items.Add('Sair'); $mSair.Add_Click({ $icone.Visible=$false; $icone.Dispose(); [System.Windows.Forms.Application]::Exit(); [Environment]::Exit(0) })
$icone.ContextMenuStrip = $menu
$icone.Add_DoubleClick({ MostrarMenu })
$icone.ShowBalloonTip(5000,'Visão PC','Ícone junto ao relógio ativo. Clique direito: mostrar, esconder, sair.',[System.Windows.Forms.ToolTipIcon]::Info)
IniciarUiTarsJunto
# Esconder so janelas internas IME que poluem a barra de tarefas, sem matar servicos.
# NUNCA esconder consolas (ConsoleWindowClass/CASCADIA): sao os prompts do utilizador (26 dez 2026).
function EsconderLixo {
  $cb=[VisaoWin+EnumProc]{ param($h,$l)
    if([VisaoWin]::IsWindowVisible($h)){
      $t=New-Object System.Text.StringBuilder 512; [void][VisaoWin]::GetWindowText($h,$t,512)
      $c=New-Object System.Text.StringBuilder 256; [void][VisaoWin]::GetClassName($h,$c,256)
      if($t.ToString() -match 'SystemResourceNotify|MediaContextNotification|CiceroUIWndFrame|MSCTFIME|Default IME'){
        $ex=[VisaoWin]::GetWindowLongPtr($h,-20).ToInt64(); $ex=($ex -bor 0x80) -band (-bnot 0x40000); [void][VisaoWin]::SetWindowLongPtr($h,-20,[IntPtr]$ex)
        [void][VisaoWin]::ShowWindow($h,0)
      }
    }; return $true }
  [void][VisaoWin]::EnumWindows($cb,[IntPtr]::Zero)
}
$timer=New-Object System.Windows.Forms.Timer; $timer.Interval=1500; $timer.Add_Tick({ EsconderLixo }); $timer.Start(); EsconderLixo

# Alerta de ligações novas de entrada (SSH/VNC): som + pop-up junto ao relogio,
# so na primeira vez que cada origem+serviço aparece. Origens conhecidas ficam
# guardadas em ficheiro e não repetem o alerta. Log sem segredos: hora, serviço,
# origem e porta. Nunca regista palavras-passe, chaves ou conteudo da ligação.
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
    $ligações = Get-NetTCPConnection -State Established -ErrorAction Stop |
      Where-Object { $_.LocalPort -in 22,5900,5800 }
  } catch { return }
  $mudou = $false
  foreach ($lig in $ligações) {
    $serviço = switch ($lig.LocalPort) { 22 {'SSH'} 5900 {'VNC'} 5800 {'VNC web'} default {"porta $($lig.LocalPort)"} }
    $origem = $lig.RemoteAddress
    # Chave sem porta remota: reconexoes da mesma origem ao mesmo serviço não repetem.
    $chave = "$serviço|$origem|$($lig.LocalPort)"
    if ($script:conhecidas.ContainsKey($chave)) { continue }
    $script:conhecidas[$chave] = $true; $mudou = $true
    if ($script:primeiraLeitura) {
      RegistarAlerta "CONHECIDA (sem alerta, leitura inicial) serviço=$serviço origem=$origem porta=$($lig.LocalPort)"
    } else {
      RegistarAlerta "NOVA LIGACAO serviço=$serviço origem=$origem porta=$($lig.LocalPort)"
      try { [System.Media.SystemSounds]::Exclamation.Play() } catch {}
      try { [Console]::Beep(880,250) } catch {}
      $icone.ShowBalloonTip(10000,'Visão PC - nova ligação',
        "Nova ligação $serviço de $origem (porta $($lig.LocalPort)). Se não foste tu, desliga o acesso no menu.",
        [System.Windows.Forms.ToolTipIcon]::Warning)
    }
  }
  if ($mudou) { GuardarConhecidas }
  if ($script:primeiraLeitura) {
    $script:primeiraLeitura = $false
    if (-not (Test-Path $ficheiroConhecidas)) { GuardarConhecidas }
    RegistarAlerta "ALERTA ATIVO serviços=SSH,VNC conhecidas=$($script:conhecidas.Count)"
  }
}
$icone.Add_BalloonTipClicked({ MostrarMenu })
$timerAlertas=New-Object System.Windows.Forms.Timer; $timerAlertas.Interval=3000
$timerAlertas.Add_Tick({ VerificarConexoesNovas }); $timerAlertas.Start(); VerificarConexoesNovas
[System.Windows.Forms.Application]::Run()
