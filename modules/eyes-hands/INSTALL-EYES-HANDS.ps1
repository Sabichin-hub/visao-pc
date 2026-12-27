
$dir=Split-Path $MyInvocation.MyCommand.Path
python -m pip install --user Pillow
$action=New-ScheduledTaskAction -Execute 'pythonw.exe' -Argument "`"$dir\app\olhos_maos.py`" serve" -WorkingDirectory $dir
$trigger=New-ScheduledTaskTrigger -AtLogOn
$principal=New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited
$settings=New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Hours 12)
Register-ScheduledTask -TaskName 'OlhosEMaos' -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force
Start-ScheduledTask -TaskName 'OlhosEMaos'
Start-Sleep 2; python "$dir\app\olhos_maos.py" ping
# ferramentas reels (opcional, winget)
if(Get-Command winget -ErrorAction SilentlyContinue){winget install --id Gyan.FFmpeg -e --accept-source-agreements --accept-package-agreements; winget install --id yt-dlp.yt-dlp -e --accept-source-agreements --accept-package-agreements}
