@echo off
title Visao PC v1.2.0 - Disable Access
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0visao-disable-access.ps1"
pause
