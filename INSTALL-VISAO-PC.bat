@echo off
title Install Visao PC v1.2.0
net session >nul 2>&1
if %errorlevel% neq 0 (
  echo Requesting administrator...
  powershell -Command "Start-Process '%~f0' -Verb RunAs"
  exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-visao-pc.ps1"
pause
