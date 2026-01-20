# Simple VMware Test
Write-Host "=== Simple VMware Test ===" -ForegroundColor Green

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

# Test basic connectivity
Write-Host "`nTesting connectivity to VMware server..." -ForegroundColor Yellow
try {
    $testConnection = Test-NetConnection -ComputerName "192.168.200.192" -Port 9419 -InformationLevel Quiet
    if ($testConnection) {
        Write-Host "Connection successful" -ForegroundColor Green
    } else {
        Write-Host "Connection failed" -ForegroundColor Red
    }
} catch {
    Write-Host "Connection test error: $($_.Exception.Message)" -ForegroundColor Red
}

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

# Test jobs endpoint
Write-Host "`nTesting jobs endpoint..." -ForegroundColor Yellow

$jobHeaders = @{
    'Authorization' = "Bearer $token"
    'Content-Type' = 'application/json'
    'x-api-version' = '1.2-rev0'
}

try {
    $jobsResponse = Invoke-RestMethod -Uri "$($env:VMWARE_API_URL)/api/v1/jobs" -Method Get -Headers $jobHeaders
    Write-Host "Jobs response received" -ForegroundColor Green
    Write-Host "Response fields: $($jobsResponse.PSObject.Properties.Name -join ', ')" -ForegroundColor Cyan
    
    if ($jobsResponse.data) {
        Write-Host "Found $($jobsResponse.data.Count) jobs in data field" -ForegroundColor Green
        if ($jobsResponse.data.Count -gt 0) {
            Write-Host "`nAnalyzing first 3 jobs for status fields:" -ForegroundColor Green
            
            for ($i = 0; $i -lt [Math]::Min(3, $jobsResponse.data.Count); $i++) {
                $job = $jobsResponse.data[$i]
                Write-Host "`nJob $($i+1): $($job.name)" -ForegroundColor Yellow
                Write-Host "  All properties: $($job.PSObject.Properties.Name -join ', ')" -ForegroundColor White
                
                # Check specific status fields
                $result = $job.result
                $status = $job.status
                $state = $job.state
                $lastResult = $job.lastResult
                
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
    } elseif ($jobsResponse.results) {
        Write-Host "Found $($jobsResponse.results.Count) jobs in results field" -ForegroundColor Green
        if ($jobsResponse.results.Count -gt 0) {
            Write-Host "`nAnalyzing first 3 jobs for status fields:" -ForegroundColor Green
            
            for ($i = 0; $i -lt [Math]::Min(3, $jobsResponse.results.Count); $i++) {
                $job = $jobsResponse.results[$i]
                Write-Host "`nJob $($i+1): $($job.name)" -ForegroundColor Yellow
                Write-Host "  All properties: $($job.PSObject.Properties.Name -join ', ')" -ForegroundColor White
                
                # Check specific status fields
                $result = $job.result
                $status = $job.status
                $state = $job.state
                $lastResult = $job.lastResult
                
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
        Write-Host "No jobs found in response" -ForegroundColor Red
        Write-Host "Full response: $($jobsResponse | ConvertTo-Json -Depth 2)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "Jobs error: $($_.Exception.Message)" -ForegroundColor Red
} 