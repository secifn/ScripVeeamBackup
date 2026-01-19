# =====================================================
# Create Veeam Backup Monitor Scheduled Task - Immediate Setup
# =====================================================

Write-Host "=== Creating Veeam Backup Monitor Scheduled Task ===" -ForegroundColor Green

# Check administrator privileges
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "ERROR: This script requires Administrator privileges" -ForegroundColor Red
    Write-Host "Please right-click PowerShell and select 'Run as Administrator'" -ForegroundColor Yellow
    pause
    exit 1
}

Write-Host "✓ Running with Administrator privileges" -ForegroundColor Green

# Get current script path
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$batchFilePath = Join-Path $scriptPath "run_backup_monitor.bat"

Write-Host "Script Path: $scriptPath" -ForegroundColor Cyan
Write-Host "Batch File Path: $batchFilePath" -ForegroundColor Cyan

# Check if batch file exists
if (-not (Test-Path $batchFilePath)) {
    Write-Host "ERROR: Batch file run_backup_monitor.bat not found!" -ForegroundColor Red
    Write-Host "Expected location: $batchFilePath" -ForegroundColor Yellow
    pause
    exit 1
}

Write-Host "✓ Batch file found" -ForegroundColor Green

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
        Write-Host "✓ Existing task removed" -ForegroundColor Green
    }
    
    # Create new Scheduled Task
    Write-Host "Creating new Scheduled Task..." -ForegroundColor Green
    
    $action = New-ScheduledTaskAction -Execute $batchFilePath -WorkingDirectory $scriptPath
    $trigger = New-ScheduledTaskTrigger -Daily -At "8:30 AM"
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -RunOnlyIfNetworkAvailable
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
    
    $task = New-ScheduledTask -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description $taskDescription
    
    # Register the task
    Register-ScheduledTask -TaskName $taskName -InputObject $task
    
    Write-Host "✓ Scheduled Task created successfully!" -ForegroundColor Green
    Write-Host "Task Name: $taskName" -ForegroundColor Cyan
    Write-Host "Schedule: Daily at 8:30 AM" -ForegroundColor Cyan
    Write-Host "Status: Enabled" -ForegroundColor Green
    
    # Show task information
    Write-Host "`nScheduled Task Information:" -ForegroundColor Yellow
    Get-ScheduledTask -TaskName $taskName | Format-List Name, State, LastRunTime, NextRunTime
    
    # Test the task
    Write-Host "`nTesting task execution..." -ForegroundColor Yellow
    Start-ScheduledTask -TaskName $taskName
    Write-Host "✓ Task started for testing" -ForegroundColor Green
    
    # Wait and check status
    Start-Sleep -Seconds 3
    $taskStatus = Get-ScheduledTask -TaskName $taskName
    Write-Host "Current State: $($taskStatus.State)" -ForegroundColor Cyan
    
} catch {
    Write-Host "ERROR creating Scheduled Task: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Full error details: $($_.Exception)" -ForegroundColor Red
    pause
    exit 1
}

Write-Host "`n=== Setup completed successfully! ===" -ForegroundColor Green
Write-Host "System will monitor backup status daily at 8:30 AM" -ForegroundColor Cyan
Write-Host "Results will be sent to Mattermost as configured" -ForegroundColor Cyan

pause 