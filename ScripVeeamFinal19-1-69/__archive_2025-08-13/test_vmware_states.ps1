# Test VMware Job States Structure
. .\backup_monitor.ps1

# Load environment variables
Load-EnvironmentVariables

Write-Host "=== Testing VMware Job States Structure ===" -ForegroundColor Green

# Get VMware token
Write-Host "Getting VMware OAuth2 token..."
$vmwareToken = Get-OAuth2Token -Url $env:VMWARE_API_URL -Username $env:VMWARE_USER -Password $env:VMWARE_PASSWORD

if (-not $vmwareToken) {
    Write-Host "Failed to get VMware token!" -ForegroundColor Red
    exit 1
}

Write-Host "VMware token obtained successfully" -ForegroundColor Green

# Test the new job states endpoint
Write-Host "Testing /api/v1/jobs/states endpoint..." -ForegroundColor Yellow

$headers = @{
    'Authorization' = "Bearer $vmwareToken"
    'Content-Type' = 'application/json'
    'x-api-version' = '1.2-rev0'
}

try {
    # Set SSL certificate validation callback to bypass
    [System.Net.ServicePointManager]::ServerCertificateValidationCallback = {$true}
    
    $response = Invoke-RestMethod -Uri "$($env:VMWARE_API_URL)/api/v1/jobs/states" -Method Get -Headers $headers
    
    Write-Host "Response received successfully" -ForegroundColor Green
    Write-Host "Response type: $($response.GetType().Name)" -ForegroundColor Cyan
    Write-Host "Available fields: $($response.PSObject.Properties.Name -join ', ')" -ForegroundColor Yellow
    
    if ($response.data) {
        Write-Host "Found $($response.data.Count) job states in data field" -ForegroundColor Green
        
        if ($response.data.Count -gt 0) {
            $firstJobState = $response.data[0]
            Write-Host "`nFirst Job State Structure:" -ForegroundColor Green
            $firstJobState.PSObject.Properties | ForEach-Object {
                Write-Host "  $($_.Name): $($_.Value)" -ForegroundColor White
            }
            
            Write-Host "`nChecking for status fields:" -ForegroundColor Yellow
            $statusFields = @('result', 'status', 'lastResult', 'lastResult.result', 'lastResult.status', 'state')
            
            foreach ($field in $statusFields) {
                $value = $firstJobState.$field
                Write-Host "  $field`: $value" -ForegroundColor Cyan
            }
        }
    } elseif ($response.results) {
        Write-Host "Found $($response.results.Count) job states in results field" -ForegroundColor Green
        
        if ($response.results.Count -gt 0) {
            $firstJobState = $response.results[0]
            Write-Host "`nFirst Job State Structure:" -ForegroundColor Green
            $firstJobState.PSObject.Properties | ForEach-Object {
                Write-Host "  $($_.Name): $($_.Value)" -ForegroundColor White
            }
            
            Write-Host "`nChecking for status fields:" -ForegroundColor Yellow
            $statusFields = @('result', 'status', 'lastResult', 'lastResult.result', 'lastResult.status', 'state')
            
            foreach ($field in $statusFields) {
                $value = $firstJobState.$field
                Write-Host "  $field`: $value" -ForegroundColor Cyan
            }
        }
    } else {
        Write-Host "No data or results field found" -ForegroundColor Red
        Write-Host "Full response: $($response | ConvertTo-Json -Depth 3)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "Error testing job states endpoint: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Error details: $($_.Exception.Response)" -ForegroundColor Red
} 