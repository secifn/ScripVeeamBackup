# Direct Backup Monitor Script - No Admin Check
Write-Host "=== Veeam Backup Monitor Starting ===" -ForegroundColor Green

# Get current script path
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$backupScript = Join-Path $scriptPath "backup_monitor.ps1"

Write-Host "Script Path: $scriptPath" -ForegroundColor Cyan
Write-Host "Backup Script: $backupScript" -ForegroundColor Cyan

# Check if backup script exists
if (-not (Test-Path $backupScript)) {
    Write-Host "ERROR: backup_monitor.ps1 not found!" -ForegroundColor Red
    Write-Host "Expected location: $backupScript" -ForegroundColor Yellow
    exit 1
}

Write-Host "Backup script found" -ForegroundColor Green

# Run the backup monitor script
Write-Host "Starting backup monitor..." -ForegroundColor Yellow
try {
    & $backupScript
    Write-Host "Backup monitor completed successfully" -ForegroundColor Green
} catch {
    Write-Host "ERROR running backup monitor: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

Write-Host "=== Backup Monitor Finished ===" -ForegroundColor Green 