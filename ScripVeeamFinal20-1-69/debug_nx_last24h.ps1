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
    
    # Calculate "from" time (24 hours ago)
    # The API expects ISO8601 format: 2026-01-19T00:00:00Z
    $from = (Get-Date).AddDays(-1).ToString("yyyy-MM-ddTHH:mm:ssZ")
    Write-Host "Fetching sessions from: $from"
    
    $sessUrl = $env:NUTANIX_API_URL + "/api/v7/sessions?from=$from&limit=100"
    $resp = Invoke-RestMethod -Uri $sessUrl -Method Get -Headers @{ Authorization="Bearer $nxToken" }
    
    Write-Host "Total sessions found in last 24h: $($resp.results.Count)"
    $resp.results | Select-Object name, status, startTimeUtc, finishTimeUtc | ConvertTo-Json
} catch {
    Write-Host "ERROR: $($_.Exception.Message)"
}
