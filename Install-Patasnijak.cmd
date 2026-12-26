@echo off
rem Patasnijak mod installer: installs, updates or removes the mods in this folder.
rem It runs Install-Patasnijak.ps1 next to it (a plain text PowerShell script you can read).
title Patasnijak Mods - Installer
chcp 65001 >nul
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-Patasnijak.ps1" %*
echo.
pause
