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
    
    # Get Nutanix sessions sorted by finish time desc
    $sessUrl = $env:NUTANIX_API_URL + '/api/v7/sessions?limit=100&orderColumn=FinishTime&orderAsc=false'
    $nxSess = (Invoke-RestMethod -Uri $sessUrl -Method Get -Headers @{ Authorization="Bearer $nxToken" }).results
    Write-Host "Total sessions found: $($nxSess.Count)"
    $nxSess | Select-Object -First 10 name, sessionType, startTimeUtc, finishTimeUtc | ConvertTo-Json
} catch {
    Write-Host "ERROR: $($_.Exception.Message)"
}
