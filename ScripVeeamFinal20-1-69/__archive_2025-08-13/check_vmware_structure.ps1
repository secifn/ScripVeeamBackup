# Check VMware Job Structure
. .\backup_monitor.ps1

# Load environment variables
Load-EnvironmentVariables

Write-Host "=== Checking VMware Job Structure ===" -ForegroundColor Green

# Get VMware token
Write-Host "Getting VMware OAuth2 token..."
$vmwareToken = Get-OAuth2Token -Url $env:VMWARE_API_URL -Username $env:VMWARE_USER -Password $env:VMWARE_PASSWORD

if (-not $vmwareToken) {
    Write-Host "Failed to get VMware token!" -ForegroundColor Red
    exit 1
}

Write-Host "VMware token obtained successfully" -ForegroundColor Green

# Get VMware jobs
Write-Host "Fetching VMware backup jobs..."
$vmwareJobs = Get-VMwareBackupJobs -Token $vmwareToken -BaseUrl $env:VMWARE_API_URL

Write-Host "VMware Jobs Count: $($vmwareJobs.Count)" -ForegroundColor Cyan

if ($vmwareJobs.Count -gt 0) {
    Write-Host "`nDetailed VMware Job Structure:" -ForegroundColor Green
    $firstJob = $vmwareJobs[0]
    
    Write-Host "All Properties of First Job:" -ForegroundColor Yellow
    $firstJob.PSObject.Properties | ForEach-Object {
        Write-Host "  $($_.Name): $($_.Value)" -ForegroundColor White
    }
    
    Write-Host "`nChecking for status fields:" -ForegroundColor Yellow
    $statusFields = @('result', 'status', 'lastResult', 'lastResult.result', 'lastResult.status')
    
    foreach ($field in $statusFields) {
        $value = $firstJob.$field
        Write-Host "  $field`: $value" -ForegroundColor Cyan
    }
    
    Write-Host "`nTesting different status field combinations:" -ForegroundColor Green
    foreach ($job in $vmwareJobs[0..2]) {
        Write-Host "`nJob: $($job.name)" -ForegroundColor Yellow
        Write-Host "  result: $($job.result)" -ForegroundColor White
        Write-Host "  status: $($job.status)" -ForegroundColor White
        if ($job.lastResult) {
            Write-Host "  lastResult.result: $($job.lastResult.result)" -ForegroundColor White
            Write-Host "  lastResult.status: $($job.lastResult.status)" -ForegroundColor White
        }
    }
} else {
    Write-Host "No VMware jobs found!" -ForegroundColor Red
} 