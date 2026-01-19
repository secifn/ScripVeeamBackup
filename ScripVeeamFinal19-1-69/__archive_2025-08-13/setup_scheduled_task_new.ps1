# =====================================================
# Setup Scheduled Task for Veeam Backup Monitor
# - Use PowerShell script directly (avoid .bat pause/admin prompts)
# - Prevent overlapping runs (IgnoreNew)
# - Auto-timeout after 20 minutes
# =====================================================

# Check administrator privileges
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "This script requires Administrator privileges" -ForegroundColor Red
    Write-Host "Please run this script as Administrator" -ForegroundColor Yellow
    pause
    exit 1
}

# Get current script path
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$psFilePath = Join-Path $scriptPath "backup_monitor.ps1"

# Check if PowerShell file exists
if (-not (Test-Path $psFilePath)) {
    Write-Host "PowerShell file backup_monitor.ps1 not found in current directory" -ForegroundColor Red
    pause
    exit 1
}

# Task configuration
$taskName = "VeeamBackupMonitor"
$taskDescription = "Monitor Veeam Backup status from VMware and Nutanix daily at 8:30 AM"

try {
    # Remove existing task if exists
    Write-Host "Checking for existing Scheduled Task..." -ForegroundColor Yellow
    $existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($existingTask) {
        Write-Host "Found existing task, removing..." -ForegroundColor Yellow
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
    }
    
    # Create new Scheduled Task (call PowerShell directly)
    Write-Host "Creating new Scheduled Task..." -ForegroundColor Green
    
    $psArgs = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$psFilePath`""
    $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument $psArgs -WorkingDirectory $scriptPath
    $trigger = New-ScheduledTaskTrigger -Daily -At "8:30 AM"
    $settings = New-ScheduledTaskSettingsSet `
        -AllowStartIfOnBatteries `
        -DontStopIfGoingOnBatteries `
        -StartWhenAvailable `
        -RunOnlyIfNetworkAvailable `
        -MultipleInstances StopExisting `
        -ExecutionTimeLimit (New-TimeSpan -Minutes 20)
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
    
    $task = New-ScheduledTask -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description $taskDescription
    
    # Register the task
    Register-ScheduledTask -TaskName $taskName -InputObject $task
    
    Write-Host "Scheduled Task created successfully!" -ForegroundColor Green
    Write-Host "Task Name: $taskName" -ForegroundColor Cyan
    Write-Host "Schedule: Daily at 8:30 AM" -ForegroundColor Cyan
    Write-Host "Status: Enabled" -ForegroundColor Green
    
    # Show task information
    Write-Host "`nScheduled Task Information:" -ForegroundColor Yellow
    Get-ScheduledTask -TaskName $taskName | Format-List Name, State, LastRunTime, NextRunTime
    
} catch {
    Write-Host "Error creating Scheduled Task: $($_.Exception.Message)" -ForegroundColor Red
    pause
    exit 1
}

Write-Host "`nSetup completed!" -ForegroundColor Green
Write-Host "System will monitor backup status daily at 8:30 AM" -ForegroundColor Cyan
Write-Host "Results will be sent to Mattermost as configured" -ForegroundColor Cyan

pause 