@echo off
title Visao PC v1.2.0 - Desligar Acesso
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0visao-disable-access.ps1"
pause
