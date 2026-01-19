# Auto Test for 14:58 - No Manual Execution
Write-Host "=== Creating Auto Scheduled Task for 14:58 ===" -ForegroundColor Green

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
$taskName = "VeeamAuto1458"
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
    Write-Host "Creating auto task..." -ForegroundColor Green
    
    $action = New-ScheduledTaskAction -Execute $batchFilePath -WorkingDirectory $scriptPath
    $trigger = New-ScheduledTaskTrigger -Once -At $runTime
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
    
    $task = New-ScheduledTask -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description "Auto test at 14:58"
    
    Register-ScheduledTask -TaskName $taskName -InputObject $task
    
    Write-Host "Auto task created successfully!" -ForegroundColor Green
    Write-Host "Task Name: $taskName" -ForegroundColor Cyan
    Write-Host "Schedule: Today at 14:58" -ForegroundColor Cyan
    Write-Host "Status: Enabled" -ForegroundColor Green
    
    # Show info
    Write-Host "Task Information:" -ForegroundColor Yellow
    Get-ScheduledTask -TaskName $taskName | Format-List Name, State, LastRunTime, NextRunTime
    
    # Current time
    $currentTime = Get-Date
    $timeUntilRun = $runTime - $currentTime
    Write-Host "Current Time: $currentTime" -ForegroundColor Cyan
    Write-Host "Time until execution: $($timeUntilRun.TotalMinutes.ToString('F1')) minutes" -ForegroundColor Yellow
    
    Write-Host "Task will run automatically at 14:58" -ForegroundColor Green
    Write-Host "No manual execution - waiting for scheduled time" -ForegroundColor Cyan
    
} catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    pause
    exit 1
}

Write-Host "Auto setup completed!" -ForegroundColor Green
Write-Host "Task will run automatically at 14:58" -ForegroundColor Cyan
Write-Host "Check Task Scheduler or Event Viewer for results" -ForegroundColor Yellow

pause 