# Test Nutanix API Debug Script
. .\backup_monitor.ps1

# Load environment variables
Load-EnvironmentVariables

Write-Host "=== Testing Nutanix API ===" -ForegroundColor Green

# Get Nutanix token
Write-Host "Getting Nutanix OAuth2 token..."
$nutanixToken = Get-OAuth2Token -Url $env:NUTANIX_API_URL -Username $env:NUTANIX_USER -Password $env:NUTANIX_PASSWORD

if (-not $nutanixToken) {
    Write-Host "Failed to get Nutanix token!" -ForegroundColor Red
    exit 1
}

Write-Host "Nutanix token obtained successfully" -ForegroundColor Green

# Get Nutanix jobs
Write-Host "Fetching Nutanix backup jobs..."
$nutanixJobs = Get-NutanixBackupJobs -Token $nutanixToken -BaseUrl $env:NUTANIX_API_URL

Write-Host "Nutanix Jobs Count: $($nutanixJobs.Count)" -ForegroundColor Cyan

if ($nutanixJobs.Count -gt 0) {
    Write-Host "First Nutanix Job Structure:" -ForegroundColor Green
    $firstJob = $nutanixJobs[0]
    $firstJob | ConvertTo-Json -Depth 3
    
    Write-Host "`nTesting Analysis Function:" -ForegroundColor Green
    $analysis = Analyze-BackupStatus -VMwareJobs @() -NutanixJobs $nutanixJobs
    
    Write-Host "Analysis Results:" -ForegroundColor Yellow
    Write-Host "Total Jobs: $($analysis.TotalJobs)"
    Write-Host "Nutanix Total: $($analysis.Platform.Nutanix.Total)"
    Write-Host "Nutanix Successful: $($analysis.Platform.Nutanix.Successful)"
    Write-Host "Nutanix Warning: $($analysis.Platform.Nutanix.Warning)"
    Write-Host "Nutanix Failed: $($analysis.Platform.Nutanix.Failed)"
} else {
    Write-Host "No Nutanix jobs found!" -ForegroundColor Red
} 