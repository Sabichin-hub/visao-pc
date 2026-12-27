param([string]$Acao = '')
# Lancador UI-TARS junto ao relogio: mostrar/esconder sem matar, sem janela na barra de tarefas
# Mostrar traz SO a janela principal (UI-TARS Desktop / Chrome_WidgetWin_1).
# As janelas internas do Electron (Chrome_WidgetWin_0, Base_PowerMessageWindow,
# Electron_NotifyIconHostWindow, MSCTFIME UI, Default IME) ficam sempre escondidas,
# sem botao na barra de tarefas, mesmo com a principal visivel.
$cmdFile = Join-Path $PSScriptRoot 'uitars-tray-cmd.txt'
$script:mutex = New-Object System.Threading.Mutex($false,'Local\VisaoUiTarsTrayMutex')
if(-not $script:mutex.WaitOne(0)){
  # Segunda invocacao com -Acao: entrega o comando a instancia que ja corre no relogio
  if($Acao){ $Acao | Out-File -FilePath $cmdFile -Encoding ascii }
  exit 0
}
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
using System; using System.Runtime.InteropServices; using System.Text;
public class WinShow {
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int c);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern IntPtr GetWindowLongPtr(IntPtr h,int i);
 [DllImport("user32.dll")] public static extern IntPtr SetWindowLongPtr(IntPtr h,int i,IntPtr v);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h,IntPtr after,int x,int y,int cx,int cy,uint flags);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public struct RECT { public int L,T,R,B; }
 public delegate bool EnumProc(IntPtr h, IntPtr l);
}
"@
$exe = Join-Path $env:LOCALAPPDATA 'UiTars\UI-TARS.exe'
$script:querEscondido = $true
function JanelasUiTars {
  $ids = @(Get-Process 'UI-TARS' -ErrorAction SilentlyContinue | ForEach-Object { [uint32]$_.Id })
  $found = New-Object System.Collections.ArrayList
  $cb = [WinShow+EnumProc]{ param($h,$l)
    $wpid=[uint32]0; [void][WinShow]::GetWindowThreadProcessId($h,[ref]$wpid)
    if ($ids -contains $wpid) {
      $t=New-Object System.Text.StringBuilder 512; [void][WinShow]::GetWindowText($h,$t,512)
      $c=New-Object System.Text.StringBuilder 256; [void][WinShow]::GetClassName($h,$c,256)
      $r=New-Object WinShow+RECT; [void][WinShow]::GetWindowRect($h,[ref]$r)
      [void]$found.Add([pscustomobject]@{H=$h;Title=$t.ToString();Class=$c.ToString();W=($r.R-$r.L);Ht=($r.B-$r.T)})
    }; return $true }
  [void][WinShow]::EnumWindows($cb,[IntPtr]::Zero)
  return $found
}
function JanelaPrincipal($janelas) {
  $p = @($janelas | Where-Object { $_.Title -eq 'UI-TARS Desktop' -and $_.Class -eq 'Chrome_WidgetWin_1' } | Select-Object -First 1)
  if (-not $p) { $p = @($janelas | Where-Object { $_.Class -eq 'Chrome_WidgetWin_1' } | Sort-Object { $_.W * $_.Ht } -Descending | Select-Object -First 1) }
  if ($p) { return $p[0] } else { return $null }
}
function SemBarra($h) {
  # toolwindow + sem appwindow: nunca aparece na barra de tarefas
  $ex=[WinShow]::GetWindowLongPtr($h,-20).ToInt64(); $ex=($ex -bor 0x80) -band (-bnot 0x40000)
  [void][WinShow]::SetWindowLongPtr($h,-20,[IntPtr]$ex)
  [void][WinShow]::SetWindowPos($h,[IntPtr]::Zero,0,0,0,0,0x27) # NOSIZE|NOMOVE|NOZORDER|FRAMECHANGED
}
function EsconderInternas {
  $j = JanelasUiTars; $main = JanelaPrincipal $j
  foreach($w in $j){ if(-not $main -or $w.H -ne $main.H){ SemBarra $w.H; [void][WinShow]::ShowWindow($w.H,0) } }
}
function Esconder {
  $script:querEscondido = $true
  foreach($w in JanelasUiTars){ SemBarra $w.H; [void][WinShow]::ShowWindow($w.H,0) }
}
function Mostrar {
  $script:querEscondido = $false
  $j = JanelasUiTars; $main = JanelaPrincipal $j
  # Internas/duplicadas ficam escondidas e sem barra, mesmo ao mostrar
  foreach($w in $j){ if(-not $main -or $w.H -ne $main.H){ SemBarra $w.H; [void][WinShow]::ShowWindow($w.H,0) } }
  if ($main) {
    $h = $main.H
    [void][WinShow]::ShowWindow($h,0)
    $ex=[WinShow]::GetWindowLongPtr($h,-20).ToInt64(); $ex=($ex -band (-bnot 0x80)) -bor 0x40000
    [void][WinShow]::SetWindowLongPtr($h,-20,[IntPtr]$ex)
    [void][WinShow]::SetWindowPos($h,[IntPtr]::Zero,0,0,0,0,0x27)
    [void][WinShow]::ShowWindow($h,9)
    [void][WinShow]::SetForegroundWindow($h)
  }
}
# NOTA (26 dez 2026): NUNCA esconder consolas/prompt do utilizador aqui.
# A funcao antiga escondia TODOS os cmd/WindowsTerminal/conhost a cada segundo
# e os prompts que o Wagner abria desapareciam. So se escondem janelas do UI-TARS.
if (-not (Get-Process 'UI-TARS' -ErrorAction SilentlyContinue)) { if (Test-Path $exe) { Start-Process $exe } }
$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = [System.Drawing.SystemIcons]::Application
try { if (Test-Path $exe) { $notify.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($exe) } } catch {}
$notify.Text = 'UI-TARS (escondido sem matar)'
$notify.Visible = $true
$menu = New-Object System.Windows.Forms.ContextMenuStrip
$mMostrar = $menu.Items.Add('Mostrar UI-TARS'); $mMostrar.Add_Click({ Mostrar })
$mEsconder = $menu.Items.Add('Esconder (sem matar)'); $mEsconder.Add_Click({ Esconder })
[void]$menu.Items.Add('-')
$mSair = $menu.Items.Add('Sair do lançador (UI-TARS continua)'); $mSair.Add_Click({ $notify.Visible=$false; $notify.Dispose(); [System.Windows.Forms.Application]::Exit(); [Environment]::Exit(0) })
$mFechar = $menu.Items.Add('Fechar UI-TARS'); $mFechar.Add_Click({ Stop-Process -Name 'UI-TARS' -Force -ErrorAction SilentlyContinue })
$notify.ContextMenuStrip = $menu
$notify.Add_DoubleClick({ Mostrar })
$timer = New-Object System.Windows.Forms.Timer; $timer.Interval = 1000
$timer.Add_Tick({
  if (Test-Path $cmdFile) {
    $cmd = (Get-Content $cmdFile -Raw -ErrorAction SilentlyContinue).Trim()
    Remove-Item $cmdFile -Force -ErrorAction SilentlyContinue
    if ($cmd -eq 'Mostrar') { Mostrar } elseif ($cmd -eq 'Esconder') { Esconder }
  }
  EsconderInternas
  if ($script:querEscondido) { Esconder }
})
$timer.Start()
if ($Acao -eq 'Mostrar') { Mostrar } elseif ($Acao -eq 'Esconder') { Esconder } else { Esconder }
[System.Windows.Forms.Application]::Run()
