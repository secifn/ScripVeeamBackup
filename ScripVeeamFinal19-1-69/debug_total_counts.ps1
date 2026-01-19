$envFile = '.env'
Get-Content $envFile | ForEach-Object {
    if ($_ -match '^([^=]+)=(.*)$') {
        $name = $matches[1].Trim(); $value = $matches[2].Trim()
        Set-Item -Path "env:$name" -Value $value
    }
}
[System.Net.ServicePointManager]::ServerCertificateValidationCallback = {$true}
$vmToken = Get-OAuth2Token $env:VMWARE_API_URL $env:VMWARE_USER $env:VMWARE_PASSWORD
$nxToken = Get-OAuth2Token $env:NUTANIX_API_URL $env:NUTANIX_USER $env:NUTANIX_PASSWORD

function Get-OAuth2Token {
    param($Url, $User, $Pass)
    $body = @{ grant_type = "password"; username = $User; password = $Pass }
    $headers = @{ "accept" = "application/json"; "x-api-version" = "1.2-rev0"; "Content-Type" = "application/x-www-form-urlencoded" }
    $response = Invoke-RestMethod -Uri "$($Url.Trim())/api/oauth2/token" -Method Post -Body $body -Headers $headers
    return if ($response.access_token) { $response.access_token } else { $response.accessToken }
}

$vmJobs = (Invoke-RestMethod -Uri "$($env:VMWARE_API_URL)/api/v1/jobs/states" -Method Get -Headers @{ Authorization="Bearer $vmToken"; 'x-api-version'='1.2-rev0' }).data
$nxJobs = (Invoke-RestMethod -Uri "$($env:NUTANIX_API_URL)/api/v7/jobs" -Method Get -Headers @{ Authorization="Bearer $nxToken" }).results

Write-Host "VMware Jobs Count: $($vmJobs.Count)"
Write-Host "Nutanix Jobs Count: $($nxJobs.Count)"

$allNames = ($vmJobs | ForEach-Object { $_.name }) + ($nxJobs | ForEach-Object { $_.name })
$uniqueNames = $allNames | Sort-Object -Unique
Write-Host "Unique Jobs Count: $($uniqueNames.Count)"
