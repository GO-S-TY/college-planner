@echo off
rem Double-click to publish a new version of the desktop app. It asks what changed.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tool\publish_update.ps1"
pause
