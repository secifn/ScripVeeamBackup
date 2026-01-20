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
    
    # Fetch sessions with sorting to get the latest first
    # Many APIs use orderColumn and orderAsc
    $sessUrl = $env:NUTANIX_API_URL + "/api/v7/sessions?limit=50&orderColumn=FinishTime&orderAsc=false"
    $resp = Invoke-RestMethod -Uri $sessUrl -Method Get -Headers @{ Authorization="Bearer $nxToken" }
    
    Write-Host "Latest Nutanix Sessions (Total Count in DB: $($resp.totalCount)):"
    $resp.results | Select-Object name, status, startTimeUtc, finishTimeUtc | ConvertTo-Json
} catch {
    Write-Host "ERROR: $($_.Exception.Message)"
}
