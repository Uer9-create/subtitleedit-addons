@echo off
rem Kept for older instructions - same as: install-addons.cmd -Addons ai
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-addons.ps1" -Addons ai %*
