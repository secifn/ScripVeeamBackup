# =====================================================
# Test Veeam Backup Monitor - Run at 14:45 Today
# =====================================================

Write-Host "=== Creating Test Scheduled Task for 14:45 Today ===" -ForegroundColor Green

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

# Task configuration for today at 14:45
$taskName = "VeeamBackupMonitorTest"
$taskDescription = "Test Veeam Backup Monitor - Run at 14:45 today"

# Get today's date at 14:45
$today = Get-Date
$runTime = Get-Date -Year $today.Year -Month $today.Month -Day $today.Day -Hour 14 -Minute 45 -Second 0

Write-Host "Scheduled to run at: $runTime" -ForegroundColor Yellow

try {
    # Remove existing test task if exists
    Write-Host "Checking for existing test task..." -ForegroundColor Yellow
    $existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($existingTask) {
        Write-Host "Found existing test task, removing..." -ForegroundColor Yellow
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
        Write-Host "✓ Existing test task removed" -ForegroundColor Green
    }
    
    # Create new Scheduled Task for today at 14:45
    Write-Host "Creating test Scheduled Task..." -ForegroundColor Green
    
    $action = New-ScheduledTaskAction -Execute $batchFilePath -WorkingDirectory $scriptPath
    $trigger = New-ScheduledTaskTrigger -Once -At $runTime
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -RunOnlyIfNetworkAvailable
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
    
    $task = New-ScheduledTask -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description $taskDescription
    
    # Register the task
    Register-ScheduledTask -TaskName $taskName -InputObject $task
    
    Write-Host "✓ Test Scheduled Task created successfully!" -ForegroundColor Green
    Write-Host "Task Name: $taskName" -ForegroundColor Cyan
    Write-Host "Schedule: Today at 14:45" -ForegroundColor Cyan
    Write-Host "Status: Enabled" -ForegroundColor Green
    
    # Show task information
    Write-Host "`nTest Task Information:" -ForegroundColor Yellow
    Get-ScheduledTask -TaskName $taskName | Format-List Name, State, LastRunTime, NextRunTime
    
    # Show current time and countdown
    $currentTime = Get-Date
    $timeUntilRun = $runTime - $currentTime
    Write-Host "`nCurrent Time: $currentTime" -ForegroundColor Cyan
    Write-Host "Time until execution: $($timeUntilRun.TotalMinutes.ToString('F1')) minutes" -ForegroundColor Yellow
    
    # Also test manual execution
    Write-Host "`nTesting manual execution now..." -ForegroundColor Yellow
    Start-ScheduledTask -TaskName $taskName
    Write-Host "✓ Test task started manually" -ForegroundColor Green
    
    # Wait and check status
    Start-Sleep -Seconds 5
    $taskStatus = Get-ScheduledTask -TaskName $taskName
    Write-Host "Current State: $($taskStatus.State)" -ForegroundColor Cyan
    
} catch {
    Write-Host "ERROR creating test Scheduled Task: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Full error details: $($_.Exception)" -ForegroundColor Red
    pause
    exit 1
}

Write-Host "`n=== Test setup completed! ===" -ForegroundColor Green
Write-Host "Task will run at 14:45 today" -ForegroundColor Cyan
Write-Host "Manual test has been executed" -ForegroundColor Cyan
Write-Host "Check Task Scheduler for results" -ForegroundColor Yellow

pause 