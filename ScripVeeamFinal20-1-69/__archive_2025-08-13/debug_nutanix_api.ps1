# Debug Nutanix API Response
. .\backup_monitor.ps1

# Load environment variables
Load-EnvironmentVariables

Write-Host "=== Debugging Nutanix API ===" -ForegroundColor Green

# Get Nutanix token
Write-Host "Getting Nutanix OAuth2 token..."
$nutanixToken = Get-OAuth2Token -Url $env:NUTANIX_API_URL -Username $env:NUTANIX_USER -Password $env:NUTANIX_PASSWORD

if (-not $nutanixToken) {
    Write-Host "Failed to get Nutanix token!" -ForegroundColor Red
    exit 1
}

Write-Host "Nutanix token obtained successfully" -ForegroundColor Green

# Test direct API call
Write-Host "Testing direct Nutanix API call..."
$headers = @{
    "Authorization" = "Bearer $nutanixToken"
    "Content-Type" = "application/json"
}

$url = "$env:NUTANIX_API_URL/api/v7/jobs"
Write-Host "URL: $url" -ForegroundColor Yellow

try {
    $response = Invoke-RestMethod -Uri $url -Method Get -Headers $headers
    Write-Host "Raw Response:" -ForegroundColor Green
    $response | ConvertTo-Json -Depth 5
    
    Write-Host "`nResponse Keys:" -ForegroundColor Cyan
    $response.PSObject.Properties.Name | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
    
    if ($response.data) {
        Write-Host "`nData Count: $($response.data.Count)" -ForegroundColor Green
        if ($response.data.Count -gt 0) {
            Write-Host "First Data Item:" -ForegroundColor Green
            $response.data[0] | ConvertTo-Json -Depth 3
        }
    } else {
        Write-Host "`nNo 'data' field found in response!" -ForegroundColor Red
    }
} catch {
    Write-Host "Error calling Nutanix API: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Response: $($_.Exception.Response)" -ForegroundColor Red
} 