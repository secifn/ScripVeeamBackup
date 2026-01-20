# Debug VMware Job Status
. .\backup_monitor.ps1

# Load environment variables
Load-EnvironmentVariables

Write-Host "=== Debugging VMware Job Status ===" -ForegroundColor Green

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
    Write-Host "`nFirst 3 VMware Jobs Structure:" -ForegroundColor Green
    for ($i = 0; $i -lt [Math]::Min(3, $vmwareJobs.Count); $i++) {
        Write-Host "`nJob $($i+1):" -ForegroundColor Yellow
        $job = $vmwareJobs[$i]
        Write-Host "  Name: $($job.name)" -ForegroundColor White
        Write-Host "  Result: $($job.result)" -ForegroundColor White
        Write-Host "  Status: $($job.status)" -ForegroundColor White
        Write-Host "  Last Result: $($job.lastResult)" -ForegroundColor White
        if ($job.lastResult) {
            Write-Host "  Last Result Status: $($job.lastResult.result)" -ForegroundColor White
        }
    }
    
    Write-Host "`nTesting Analysis Function:" -ForegroundColor Green
    $analysis = Analyze-BackupStatus -VMwareJobs $vmwareJobs -NutanixJobs @()
    
    Write-Host "Analysis Results:" -ForegroundColor Yellow
    Write-Host "Total Jobs: $($analysis.TotalJobs)"
    Write-Host "VMware Total: $($analysis.Platform.VMware.Total)"
    Write-Host "VMware Successful: $($analysis.Platform.VMware.Successful)"
    Write-Host "VMware Warning: $($analysis.Platform.VMware.Warning)"
    Write-Host "VMware Failed: $($analysis.Platform.VMware.Failed)"
} else {
    Write-Host "No VMware jobs found!" -ForegroundColor Red
} 