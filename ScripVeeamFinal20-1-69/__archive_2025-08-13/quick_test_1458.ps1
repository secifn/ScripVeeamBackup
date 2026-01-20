# Quick Test for 14:58
Write-Host "=== Quick Test for 14:58 ===" -ForegroundColor Green

# Check admin
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "ERROR: Need Administrator privileges" -ForegroundColor Red
    pause
    exit 1
}

Write-Host "Running as Administrator" -ForegroundColor Green

# Paths
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$batchFilePath = Join-Path $scriptPath "run_backup_monitor.bat"

Write-Host "Script Path: $scriptPath" -ForegroundColor Cyan
Write-Host "Batch File: $batchFilePath" -ForegroundColor Cyan

# Check batch file
if (-not (Test-Path $batchFilePath)) {
    Write-Host "ERROR: Batch file not found!" -ForegroundColor Red
    pause
    exit 1
}

Write-Host "Batch file found" -ForegroundColor Green

# Task config
$taskName = "VeeamTest1458"
$runTime = Get-Date -Hour 14 -Minute 58 -Second 0

Write-Host "Scheduled to run at: $runTime" -ForegroundColor Yellow

try {
    # Remove existing
    $existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($existingTask) {
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
        Write-Host "Removed existing task" -ForegroundColor Green
    }
    
    # Create new task
    Write-Host "Creating new task..." -ForegroundColor Green
    
    $action = New-ScheduledTaskAction -Execute $batchFilePath -WorkingDirectory $scriptPath
    $trigger = New-ScheduledTaskTrigger -Once -At $runTime
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
    
    $task = New-ScheduledTask -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description "Test at 14:58"
    
    Register-ScheduledTask -TaskName $taskName -InputObject $task
    
    Write-Host "Task created successfully!" -ForegroundColor Green
    Write-Host "Task Name: $taskName" -ForegroundColor Cyan
    Write-Host "Schedule: Today at 14:58" -ForegroundColor Cyan
    
    # Show info
    Get-ScheduledTask -TaskName $taskName | Format-List Name, State, LastRunTime, NextRunTime
    
    # Current time
    $currentTime = Get-Date
    $timeUntilRun = $runTime - $currentTime
    Write-Host "Current Time: $currentTime" -ForegroundColor Cyan
    Write-Host "Time until execution: $($timeUntilRun.TotalMinutes.ToString('F1')) minutes" -ForegroundColor Yellow
    
    # Manual test
    Write-Host "Testing manual execution..." -ForegroundColor Yellow
    Start-ScheduledTask -TaskName $taskName
    Write-Host "Manual test started" -ForegroundColor Green
    
    Start-Sleep -Seconds 3
    $taskStatus = Get-ScheduledTask -TaskName $taskName
    Write-Host "Current State: $($taskStatus.State)" -ForegroundColor Cyan
    
} catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    pause
    exit 1
}

Write-Host "Test completed!" -ForegroundColor Green
Write-Host "Task will run at 14:58" -ForegroundColor Cyan
Write-Host "Manual test executed" -ForegroundColor Cyan

pause 