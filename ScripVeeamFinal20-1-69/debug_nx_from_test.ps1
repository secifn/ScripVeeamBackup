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
    
    $from = "2026-01-15T00:00:00Z"
    $sessUrl = $env:NUTANIX_API_URL + "/api/v7/sessions?from=$from&limit=100"
    $resp = Invoke-RestMethod -Uri $sessUrl -Method Get -Headers @{ Authorization="Bearer $nxToken" }
    
    if ($resp.results) {
        Write-Host "Found $($resp.results.Count) sessions since $from"
        $resp.results | Select-Object name, status, startTimeUtc, finishTimeUtc | ConvertTo-Json
    } else {
        Write-Host "No sessions found since $from"
        Write-Host "Raw Response: $($resp | ConvertTo-Json -Depth 1)"
    }
} catch {
    Write-Host "ERROR: $($_.Exception.Message)"
}
