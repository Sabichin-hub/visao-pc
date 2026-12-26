# Olhos e Maos v2.1-humano - tray sem janela. Menu fala JSON direto ao agente (sem CLI).
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$dir=Split-Path $MyInvocation.MyCommand.Path
$icon=New-Object System.Windows.Forms.NotifyIcon
$icon.Icon=[System.Drawing.SystemIcons]::Application;$icon.Text='Olhos e Maos';$icon.Visible=$true
$menu=New-Object System.Windows.Forms.ContextMenuStrip
function Agent-Json([string]$cmd,$cmdArgs=@{}){
  try{
    $tok=(Get-Content "$dir\token.txt" -Raw -ErrorAction Stop).Trim()
    $c=New-Object Net.Sockets.TcpClient;$c.ReceiveTimeout=3000;$c.SendTimeout=3000
    $c.Connect('127.0.0.1',18765)
    $s=$c.GetStream();$enc=[Text.Encoding]::UTF8
    $req=$enc.GetBytes((@{cmd=$cmd;args=$cmdArgs;token=$tok}|ConvertTo-Json -Compress)+"`n")
    $s.Write($req,0,$req.Length)
    $buf=New-Object byte[] 65536;$sb=New-Object Text.StringBuilder
    while($true){$n=$s.Read($buf,0,$buf.Length);if($n-le 0){break};[void]$sb.Append($enc.GetString($buf,0,$n));if($sb.ToString().Contains("`n")){break}}
    $c.Close()
    return ($sb.ToString().Split("`n")[0]|ConvertFrom-Json)
  }catch{return $null}
}
function AgentUp{ $r=Agent-Json 'ping'; return ($r -and $r.ok) }
$start=$menu.Items.Add('Ligar Olhos e Maos');$start.Add_Click({Start-Process pythonw -ArgumentList "`"$dir\olhos_maos.py`" serve" -WorkingDirectory $dir})
$stop=$menu.Items.Add('Desligar Olhos e Maos');$stop.Add_Click({Get-CimInstance Win32_Process -Filter "Name like 'python%'"|Where-Object{$_.CommandLine -like '*olhos_maos.py*'}|ForEach-Object{Stop-Process -Id $_.ProcessId -Force}})
$state=$menu.Items.Add('Estado (ping JSON)');$state.Add_Click({
  $r=Agent-Json 'ping'
  if($r -and $r.ok){$icon.ShowBalloonTip(3000,'Olhos e Maos',"A correr v$($r.result.version) pid $($r.result.pid) sessao $($r.result.session) worker UIA $($r.result.uia_worker_pid)",'Info')}
  else{$icon.ShowBalloonTip(3000,'Olhos e Maos','Parado','Warning')}})
$stats=$menu.Items.Add('Estatisticas (stats JSON)');$stats.Add_Click({
  $r=Agent-Json 'stats'
  if($r -and $r.ok){$icon.ShowBalloonTip(4000,'Olhos e Maos',"pedidos $($r.result.requests) cache hits $($r.result.cache_hits) UIA $($r.result.uia_calls) reinicios $($r.result.uia_restarts)",'Info')}
  else{$icon.ShowBalloonTip(3000,'Olhos e Maos','Parado','Warning')}})
$mouseState=$menu.Items.Add('Estado do rato/tarefa');$mouseState.Add_Click({
  $r=Agent-Json 'mouse' @{action='status'}
  if($r -and $r.ok){$m=$r.result;$icon.ShowBalloonTip(4000,'Olhos e Maos',"rato $($m.mode) tarefa $($m.task_active) idle $($m.idle) cedeu $($m.user_yields)x cliques $($m.clicks)",'Info')}
  else{$icon.ShowBalloonTip(3000,'Olhos e Maos','Parado','Warning')}})
$idleOn=$menu.Items.Add('Ligar movimento continuo');$idleOn.Add_Click({
  $r=Agent-Json 'idle' @{action='on'}
  if($r -and $r.ok){$icon.ShowBalloonTip(3000,'Olhos e Maos','Movimento continuo ligado (nunca clica; cede ao teu rato)','Info')}
  else{$icon.ShowBalloonTip(3000,'Olhos e Maos','Parado','Warning')}})
$idleOff=$menu.Items.Add('Desligar movimento continuo');$idleOff.Add_Click({
  $r=Agent-Json 'idle' @{action='off'};[void](Agent-Json 'task' @{action='stop'})
  if($r -and $r.ok){$icon.ShowBalloonTip(3000,'Olhos e Maos','Movimento continuo desligado','Info')}
  else{$icon.ShowBalloonTip(3000,'Olhos e Maos','Parado','Warning')}})
$log=$menu.Items.Add('Ver log');$log.Add_Click({Start-Process notepad "$dir\olhos-maos.log"})
$exit=$menu.Items.Add('Sair do tray');$exit.Add_Click({$icon.Visible=$false;[System.Windows.Forms.Application]::Exit()})
$icon.ContextMenuStrip=$menu
$icon.Add_DoubleClick({if(AgentUp){$icon.ShowBalloonTip(2000,'Olhos e Maos','A correr em 127.0.0.1:18765','Info')}else{$icon.ShowBalloonTip(2000,'Olhos e Maos','Parado','Warning')}})
[System.Windows.Forms.Application]::Run()
