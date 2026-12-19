@echo off
chcp 65001 >nul
title Websites veroeffentlichen
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0veroeffentlichen.ps1"
echo.
pause
