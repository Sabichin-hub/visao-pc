@echo off
title Visao PC - Comecar Aqui
net session >nul 2>&1
if %errorlevel% neq 0 (
  echo A pedir administrador...
  powershell -Command "Start-Process '%~f0' -Verb RunAs"
  exit /b
)
start "" /min powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0MENU-VISAO-PC-v1.0.0.ps1"
exit
