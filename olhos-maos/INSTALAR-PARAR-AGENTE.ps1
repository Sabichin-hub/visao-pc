# Instala o botao flutuante "Parar Agente" (pillula + Ctrl+Alt+P + atalho).
# Corre na sessao do utilizador, sem administrador.
$ErrorActionPreference = 'Stop'
$root = Join-Path $env:USERPROFILE 'visao-local\olhos-maos'
$script = Join-Path $root 'parar_agente.py'
if (-not (Test-Path $script)) { throw "Falta $script" }
$pythonw = (Get-Command pythonw.exe).Source

# Tarefa: pillula arranca com o Windows (sessao interativa)
$action = New-ScheduledTaskAction -Execute $pythonw -Argument "`"$script`"" -WorkingDirectory $root
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 0)
Register-ScheduledTask -TaskName 'OlhosEMaosParar' -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null

# Atalho no ambiente de trabalho com tecla Ctrl+Alt+P (alterna parar/ligar)
$desktop = [Environment]::GetFolderPath('Desktop')
$lnk = Join-Path $desktop 'Parar Agente.lnk'
$ws = New-Object -ComObject WScript.Shell
$s = $ws.CreateShortcut($lnk)
$s.TargetPath = $pythonw
$s.Arguments = "`"$script`" alternar"
$s.WorkingDirectory = $root
$s.Hotkey = 'CTRL+ALT+P'
$s.Description = 'Para/liga ja as acoes do Olhos e Maos (Ctrl+Alt+P)'
$s.Save()

Start-ScheduledTask -TaskName 'OlhosEMaosParar'
Write-Output "OK pythonw=$pythonw atalho=$lnk"
