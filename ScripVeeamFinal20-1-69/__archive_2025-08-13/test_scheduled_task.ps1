# =====================================================
# Test Scheduled Task for Veeam Backup Monitor
# =====================================================

Write-Host "=== Testing Scheduled Task ===" -ForegroundColor Green

# Check if task exists
$taskName = "VeeamBackupMonitor"
$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue

if ($task) {
    Write-Host "Scheduled Task found!" -ForegroundColor Green
    Write-Host "Task Name: $($task.TaskName)" -ForegroundColor Cyan
    Write-Host "State: $($task.State)" -ForegroundColor Cyan
    Write-Host "Last Run Time: $($task.LastRunTime)" -ForegroundColor Cyan
    Write-Host "Next Run Time: $($task.NextRunTime)" -ForegroundColor Cyan
    
    # Show detailed task information
    Write-Host "`nDetailed Task Information:" -ForegroundColor Yellow
    Get-ScheduledTask -TaskName $taskName | Format-List *
    
    # Test running the task manually
    Write-Host "`nTesting manual execution..." -ForegroundColor Yellow
    try {
        Start-ScheduledTask -TaskName $taskName
        Write-Host "Task started successfully!" -ForegroundColor Green
        
        # Wait a moment and check status
        Start-Sleep -Seconds 5
        $taskStatus = Get-ScheduledTask -TaskName $taskName
        Write-Host "Current State: $($taskStatus.State)" -ForegroundColor Cyan
        
    } catch {
        Write-Host "Error starting task: $($_.Exception.Message)" -ForegroundColor Red
    }
    
} else {
    Write-Host "Scheduled Task not found!" -ForegroundColor Red
    Write-Host "Please run setup_scheduled_task_new.ps1 first" -ForegroundColor Yellow
}

# Show all scheduled tasks for reference
Write-Host "`nAll Scheduled Tasks:" -ForegroundColor Yellow
Get-ScheduledTask | Where-Object {$_.TaskName -like "*Veeam*" -or $_.TaskName -like "*Backup*"} | Format-Table TaskName, State, LastRunTime, NextRunTime

Write-Host "`nTest completed!" -ForegroundColor Green
pause 