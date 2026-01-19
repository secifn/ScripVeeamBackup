$envFile = '.env'
Get-Content $envFile | ForEach-Object {
    if ($_ -match '^([^=]+)=(.*)$') {
        $name = $matches[1].Trim(); $value = $matches[2].Trim()
        Set-Item -Path "env:$name" -Value $value
    }
}
[System.Net.ServicePointManager]::ServerCertificateValidationCallback = {$true}
$body = @{ grant_type = 'password'; username = $env:NUTANIX_USER; password = $env:NUTANIX_PASSWORD }
$tokenUrl = $env:NUTANIX_API_URL + '/api/oauth2/token'
$headers = @{ 'accept' = 'application/json'; 'x-api-version' = '1.2-rev0'; 'Content-Type' = 'application/x-www-form-urlencoded' }
try {
    $respToken = Invoke-RestMethod -Uri $tokenUrl -Method Post -Body $body -Headers $headers
    $nxToken = if ($respToken.access_token) { $respToken.access_token } else { $respToken.accessToken }
    
    $jobsUrl = $env:NUTANIX_API_URL + '/api/v7/jobs'
    $nxJobs = (Invoke-RestMethod -Uri $jobsUrl -Method Get -Headers @{ Authorization="Bearer $nxToken" }).results
    $nxJobs | Select-Object name, status, lastRun, lastResult | ConvertTo-Json
} catch {
    Write-Host "ERROR: $($_.Exception.Message)"
}
