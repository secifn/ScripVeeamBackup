# Debug VMware API Only
. .\backup_monitor.ps1

# Load environment variables
Load-EnvironmentVariables

Write-Host "=== Debug VMware API Only ===" -ForegroundColor Green

# Get VMware token
Write-Host "Getting VMware OAuth2 token..." -ForegroundColor Yellow
$vmwareToken = Get-OAuth2Token -Url $env:VMWARE_API_URL -Username $env:VMWARE_USER -Password $env:VMWARE_PASSWORD

if (-not $vmwareToken) {
    Write-Host "Failed to get VMware token!" -ForegroundColor Red
    exit 1
}

Write-Host "VMware token obtained successfully: $vmwareToken" -ForegroundColor Green

# Test VMware jobs endpoint
Write-Host "`nTesting VMware jobs endpoint..." -ForegroundColor Yellow

$headers = @{
    'Authorization' = "Bearer $vmwareToken"
    'Content-Type' = 'application/json'
    'x-api-version' = '1.2-rev0'
}

try {
    # Set SSL certificate validation callback to bypass
    [System.Net.ServicePointManager]::ServerCertificateValidationCallback = {$true}
    
    $url = "$($env:VMWARE_API_URL)/api/v1/jobs"
    Write-Host "Calling URL: $url" -ForegroundColor Cyan
    
    $response = Invoke-RestMethod -Uri $url -Method Get -Headers $headers
    
    Write-Host "Response received successfully" -ForegroundColor Green
    Write-Host "Response type: $($response.GetType().Name)" -ForegroundColor Cyan
    Write-Host "Available fields: $($response.PSObject.Properties.Name -join ', ')" -ForegroundColor Yellow
    
    if ($response.data) {
        Write-Host "Found $($response.data.Count) VMware jobs in data field" -ForegroundColor Green
        
        if ($response.data.Count -gt 0) {
            Write-Host "`nFirst 3 VMware jobs:" -ForegroundColor Green
            for ($i = 0; $i -lt [Math]::Min(3, $response.data.Count); $i++) {
                $job = $response.data[$i]
                Write-Host "Job $($i+1): $($job.name)" -ForegroundColor Yellow
                Write-Host "  Properties: $($job.PSObject.Properties.Name -join ', ')" -ForegroundColor White
                
                # Check for status fields
                $result = $job.result
                $status = $job.status
                $state = $job.state
                Write-Host "  result: '$result'" -ForegroundColor Cyan
                Write-Host "  status: '$status'" -ForegroundColor Cyan
                Write-Host "  state: '$state'" -ForegroundColor Cyan
                Write-Host ""
            }
        }
    } elseif ($response.results) {
        Write-Host "Found $($response.results.Count) VMware jobs in results field" -ForegroundColor Green
        
        if ($response.results.Count -gt 0) {
            Write-Host "`nFirst 3 VMware jobs:" -ForegroundColor Green
            for ($i = 0; $i -lt [Math]::Min(3, $response.results.Count); $i++) {
                $job = $response.results[$i]
                Write-Host "Job $($i+1): $($job.name)" -ForegroundColor Yellow
                Write-Host "  Properties: $($job.PSObject.Properties.Name -join ', ')" -ForegroundColor White
                
                # Check for status fields
                $result = $job.result
                $status = $job.status
                $state = $job.state
                Write-Host "  result: '$result'" -ForegroundColor Cyan
                Write-Host "  status: '$status'" -ForegroundColor Cyan
                Write-Host "  state: '$state'" -ForegroundColor Cyan
                Write-Host ""
            }
        }
    } else {
        Write-Host "No data or results field found" -ForegroundColor Red
        Write-Host "Full response structure:" -ForegroundColor Yellow
        $response | ConvertTo-Json -Depth 2
    }
} catch {
    Write-Host "Error testing VMware jobs endpoint: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Error details: $($_.Exception.Response)" -ForegroundColor Red
} 