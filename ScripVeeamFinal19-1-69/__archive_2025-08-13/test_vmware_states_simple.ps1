# Simple VMware Job States Test
Write-Host "=== Simple VMware Job States Test ===" -ForegroundColor Green

# Load environment variables from .env file
if (Test-Path ".env") {
    Get-Content ".env" | ForEach-Object {
        if ($_ -match "^([^=]+)=(.*)$") {
            $name = $matches[1]
            $value = $matches[2]
            Set-Item -Path "env:$name" -Value $value
        }
    }
    Write-Host "Environment variables loaded" -ForegroundColor Green
} else {
    Write-Host "Error: .env file not found!" -ForegroundColor Red
    exit 1
}

Write-Host "VMWARE_API_URL: $env:VMWARE_API_URL" -ForegroundColor Cyan
Write-Host "VMWARE_USER: $env:VMWARE_USER" -ForegroundColor Cyan

# Test OAuth2 token
Write-Host "`nTesting OAuth2 token..." -ForegroundColor Yellow

# Set SSL certificate validation callback to bypass
[System.Net.ServicePointManager]::ServerCertificateValidationCallback = {$true}

$body = @{
    grant_type = "password"
    username = $env:VMWARE_USER
    password = $env:VMWARE_PASSWORD
} | ConvertTo-Json

$headers = @{
    'Content-Type' = 'application/json'
    'x-api-version' = '1.2-rev0'
}

try {
    $tokenResponse = Invoke-RestMethod -Uri "$($env:VMWARE_API_URL)/api/oauth2/token" -Method Post -Body $body -Headers $headers
    Write-Host "Token response received" -ForegroundColor Green
    
    if ($tokenResponse.access_token) {
        $token = $tokenResponse.access_token
        Write-Host "Token obtained successfully" -ForegroundColor Green
    } elseif ($tokenResponse.accessToken) {
        $token = $tokenResponse.accessToken
        Write-Host "Token obtained successfully (accessToken)" -ForegroundColor Green
    } else {
        Write-Host "No token found in response" -ForegroundColor Red
        Write-Host "Response: $($tokenResponse | ConvertTo-Json)" -ForegroundColor Yellow
        exit 1
    }
} catch {
    Write-Host "Token error: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Test job states endpoint
Write-Host "`nTesting job states endpoint..." -ForegroundColor Yellow

$jobStatesHeaders = @{
    'Authorization' = "Bearer $token"
    'Content-Type' = 'application/json'
    'x-api-version' = '1.2-rev0'
}

try {
    $jobStatesResponse = Invoke-RestMethod -Uri "$($env:VMWARE_API_URL)/api/v1/jobs/states" -Method Get -Headers $jobStatesHeaders
    Write-Host "Job states response received" -ForegroundColor Green
    Write-Host "Response fields: $($jobStatesResponse.PSObject.Properties.Name -join ', ')" -ForegroundColor Cyan
    
    if ($jobStatesResponse.data) {
        Write-Host "Found $($jobStatesResponse.data.Count) job states in data field" -ForegroundColor Green
        if ($jobStatesResponse.data.Count -gt 0) {
            Write-Host "`nAnalyzing first 3 job states for status fields:" -ForegroundColor Green
            
            for ($i = 0; $i -lt [Math]::Min(3, $jobStatesResponse.data.Count); $i++) {
                $jobState = $jobStatesResponse.data[$i]
                Write-Host "`nJob State $($i+1): $($jobState.name)" -ForegroundColor Yellow
                Write-Host "  All properties: $($jobState.PSObject.Properties.Name -join ', ')" -ForegroundColor White
                
                # Check specific status fields
                $result = $jobState.result
                $status = $jobState.status
                $state = $jobState.state
                $lastResult = $jobState.lastResult
                
                Write-Host "  result: '$result'" -ForegroundColor Cyan
                Write-Host "  status: '$status'" -ForegroundColor Cyan
                Write-Host "  state: '$state'" -ForegroundColor Cyan
                Write-Host "  lastResult: '$lastResult'" -ForegroundColor Cyan
                
                if ($lastResult) {
                    Write-Host "  lastResult.result: '$($lastResult.result)'" -ForegroundColor Cyan
                    Write-Host "  lastResult.status: '$($lastResult.status)'" -ForegroundColor Cyan
                }
            }
        }
    } elseif ($jobStatesResponse.results) {
        Write-Host "Found $($jobStatesResponse.results.Count) job states in results field" -ForegroundColor Green
        if ($jobStatesResponse.results.Count -gt 0) {
            Write-Host "`nAnalyzing first 3 job states for status fields:" -ForegroundColor Green
            
            for ($i = 0; $i -lt [Math]::Min(3, $jobStatesResponse.results.Count); $i++) {
                $jobState = $jobStatesResponse.results[$i]
                Write-Host "`nJob State $($i+1): $($jobState.name)" -ForegroundColor Yellow
                Write-Host "  All properties: $($jobState.PSObject.Properties.Name -join ', ')" -ForegroundColor White
                
                # Check specific status fields
                $result = $jobState.result
                $status = $jobState.status
                $state = $jobState.state
                $lastResult = $jobState.lastResult
                
                Write-Host "  result: '$result'" -ForegroundColor Cyan
                Write-Host "  status: '$status'" -ForegroundColor Cyan
                Write-Host "  state: '$state'" -ForegroundColor Cyan
                Write-Host "  lastResult: '$lastResult'" -ForegroundColor Cyan
                
                if ($lastResult) {
                    Write-Host "  lastResult.result: '$($lastResult.result)'" -ForegroundColor Cyan
                    Write-Host "  lastResult.status: '$($lastResult.status)'" -ForegroundColor Cyan
                }
            }
        }
    } else {
        Write-Host "No job states found in response" -ForegroundColor Red
        Write-Host "Full response: $($jobStatesResponse | ConvertTo-Json -Depth 2)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "Job states error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Error details: $($_.Exception.Response)" -ForegroundColor Red
} 