@echo off
REM =====================================================
REM Veeam Backup Monitor - Scheduler-friendly launcher
REM - No admin check, no pause
REM =====================================================

REM Get the directory where this batch file is located
set "SCRIPT_DIR=%~dp0"

REM Run the PowerShell script directly (hidden window style controlled by scheduler)
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%backup_monitor.ps1"

REM Propagate exit code to scheduler
exit /b %errorlevel%