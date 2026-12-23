@echo off
title Visao - Desligar Acesso
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0visao-disable-access-v1.0.0.ps1"
pause
