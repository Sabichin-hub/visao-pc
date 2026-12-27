@echo off
title Visao PC v1.2.0 - Start Here
net session >nul 2>&1
if %errorlevel% neq 0 (
  echo Requesting administrator...
  powershell -Command "Start-Process '%~f0' -Verb RunAs"
  exit /b
)
start "" /min powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0app\MENU-VISAO-PC.ps1"
exit
