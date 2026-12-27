@echo off
title Instalar Visao PC v1.2.0
net session >nul 2>&1
if %errorlevel% neq 0 (
  echo A pedir administrador...
  powershell -Command "Start-Process '%~f0' -Verb RunAs"
  exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0instalar-visao-pc.ps1"
pause
