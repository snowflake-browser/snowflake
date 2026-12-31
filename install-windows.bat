@echo off
echo Installing Snowflake. This can take a few minutes.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build.ps1"
pause
