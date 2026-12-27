# Olhos e Maos v2 - worker UIA persistente. JSON-lines stdin/stdout.
# Arranca com o servico; UIAutomationClient carregado uma vez.
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding = [System.Text.Encoding]::UTF8
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$AE = [System.Windows.Automation.AutomationElement]
$TS = [System.Windows.Automation.TreeScope]
function Find-Window([string]$title) {
  $root = $AE::RootElement
  $cond = New-Object System.Windows.Automation.PropertyCondition($AE::NameProperty, $title)
  $w = $root.FindFirst($TS::Children, $cond)
  if (-not $w) {
    $all = $root.FindAll($TS::Children, [System.Windows.Automation.Condition]::TrueCondition)
    foreach ($e in $all) { if ($e.Current.Name -like "*$title*") { $w = $e; break } }
  }
  if (-not $w) { throw 'window not found' }
  return $w
}
function Do-Controls([string]$title) {
  $w = Find-Window $title
  $els = $w.FindAll($TS::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
  $o = @(); $i = 0
  foreach ($e in $els) {
    if ($i -ge 300) { break }
    $r = $e.Current.BoundingRectangle
    $o += @{name=$e.Current.Name; type=$e.Current.ControlType.ProgrammaticName; class=$e.Current.ClassName;
            rect=@([int]$r.X,[int]$r.Y,[int]($r.X+$r.Width),[int]($r.Y+$r.Height)); enabled=$e.Current.IsEnabled}
    $i++
  }
  return ,$o
}
function Do-Value([string]$title) {
  $w = Find-Window $title
  $els = $w.FindAll($TS::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
  $parts = @()
  foreach ($e in $els) {
    $p = $null
    if ($e.TryGetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern, [ref]$p)) { $parts += $p.Current.Value }
  }
  return @{text=($parts -join "`n")}
}
# sinal de pronto
@{ok=$true; ready=$true; pid=$PID} | ConvertTo-Json -Compress
[Console]::Out.Flush()
while ($true) {
  $line = [Console]::In.ReadLine()
  if ($null -eq $line) { break }
  if ($line.Trim() -eq '') { continue }
  try {
    $req = $line | ConvertFrom-Json
    if ($req.mode -eq 'controls') { $res = Do-Controls $req.title }
    elseif ($req.mode -eq 'value') { $res = Do-Value $req.title }
    elseif ($req.mode -eq 'ping') { $res = @{pid=$PID} }
    else { throw "unknown mode $($req.mode)" }
    @{ok=$true; result=$res} | ConvertTo-Json -Compress -Depth 6
  } catch {
    @{ok=$false; error=$_.Exception.Message} | ConvertTo-Json -Compress
  }
  [Console]::Out.Flush()
}
