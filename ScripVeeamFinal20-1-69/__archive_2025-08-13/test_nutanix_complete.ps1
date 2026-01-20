# =====================================================
# Complete Nutanix API Test
# =====================================================

Write-Host "=== Complete Nutanix API Test ===" -ForegroundColor Green

# Load environment variables
if (Test-Path ".env") {
    Get-Content ".env" | ForEach-Object {
        if ($_ -match '^([^=]+)=(.*)$') {
            $name = $matches[1].Trim()
            $value = $matches[2].Trim()
            Set-Item -Path "env:$name" -Value $value
        }
    }
    Write-Host "Environment variables loaded" -ForegroundColor Green
}

# Test Nutanix connection
$nutanixUrl = $env:NUTANIX_API_URL
$nutanixUser = $env:NUTANIX_USER
$nutanixPassword = $env:NUTANIX_PASSWORD

Write-Host "Nutanix URL: $nutanixUrl" -ForegroundColor Yellow
Write-Host "Nutanix User: $nutanixUser" -ForegroundColor Yellow

# Skip SSL certificate validation
[System.Net.ServicePointManager]::ServerCertificateValidationCallback = {$true}

# Test OAuth2 token
$body = @{
    grant_type = "password"
    username = $nutanixUser
    password = $nutanixPassword
}

$tokenUrl = "$nutanixUrl/api/oauth2/token"
Write-Host "Testing token URL: $tokenUrl" -ForegroundColor Yellow

try {
    $response = Invoke-RestMethod -Uri $tokenUrl -Method Post -Body $body -ContentType "application/x-www-form-urlencoded"
    Write-Host "Success! Token received" -ForegroundColor Green
    Write-Host "Response: $($response | ConvertTo-Json)" -ForegroundColor Cyan
    
    # Handle different token field names
    if ($response.access_token) {
        $token = $response.access_token
        Write-Host "Using access_token field" -ForegroundColor Green
    } elseif ($response.accessToken) {
        $token = $response.accessToken
        Write-Host "Using accessToken field" -ForegroundColor Green
    } else {
        throw "No access token found in response"
    }
    
    Write-Host "Token: $token" -ForegroundColor Green
    
    # Test getting jobs
    $headers = @{
        "Authorization" = "Bearer $token"
        "Content-Type" = "application/json"
    }
    
    $jobsUrl = "$nutanixUrl/api/v7/jobs"
    Write-Host "Testing jobs URL: $jobsUrl" -ForegroundColor Yellow
    
    $jobsResponse = Invoke-RestMethod -Uri $jobsUrl -Method Get -Headers $headers
    Write-Host "Jobs retrieved successfully!" -ForegroundColor Green
    Write-Host "Number of jobs: $($jobsResponse.data.Count)" -ForegroundColor Cyan
    
    # Show job details
    if ($jobsResponse.data.Count -gt 0) {
        Write-Host "`nJob Details:" -ForegroundColor Yellow
        foreach ($job in $jobsResponse.data) {
            Write-Host "Job: $($job.name)" -ForegroundColor Cyan
            if ($job.lastResult) {
                Write-Host "  Status: $($job.lastResult.result)" -ForegroundColor Green
                Write-Host "  End Time: $($job.lastResult.endTime)" -ForegroundColor Green
            }
        }
    }
    
} catch {
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "=== Test completed ===" -ForegroundColor Green
pause 