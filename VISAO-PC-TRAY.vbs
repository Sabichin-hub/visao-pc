Set sh = CreateObject("Wscript.Shell")
pasta = CreateObject("Scripting.FileSystemObject").GetParentFolderName(WScript.ScriptFullName)
sh.Run "powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File """ & pasta & "\VISAO-PC-RELOGIO-v1.0.0.ps1""", 0, False
