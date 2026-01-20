# =====================================================
# Veeam Backup Monitor PowerShell Script - Final Production Version
# =====================================================
$ErrorActionPreference = "Stop"

function Load-EnvironmentVariables {
    param([string]$envFile = ".env")
    $path = if (Test-Path $envFile) { $envFile } elseif ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot ".env"))) { Join-Path $PSScriptRoot ".env" } else { $null }
    if ($path) {
        Get-Content $path | ForEach-Object {
            if ($_ -match '^([^=]+)=(.*)$') {
                $name = $matches[1].Trim(); $value = $matches[2].Trim()
                Set-Item -Path "env:$name" -Value $value
            }
        }
        Write-Host "Environment loaded from $path"
    }
}

function Get-OAuth2Token {
    param($Url, $User, $Pass)
    try {
        [System.Net.ServicePointManager]::ServerCertificateValidationCallback = {$true}
        $body = @{ grant_type = "password"; username = $User; password = $Pass }
        $headers = @{ "accept" = "application/json"; "x-api-version" = "1.2-rev0"; "Content-Type" = "application/x-www-form-urlencoded" }
        $response = Invoke-RestMethod -Uri "$($Url.Trim())/api/oauth2/token" -Method Post -Body $body -Headers $headers
        if ($response.access_token) { return $response.access_token }
        return $response.accessToken
    } catch { return $null }
}

function Normalize-Aggressive { 
    param($n) 
    if (-not $n) { return "" }
    $clean = ($n.ToLower() -replace "[^a-z0-9]", "") 
    $clean = $clean -replace "incremental$", "" -replace "backup$", ""
    return $clean
}

try {
    Load-EnvironmentVariables
    $vmToken = Get-OAuth2Token $env:VMWARE_API_URL $env:VMWARE_USER $env:VMWARE_PASSWORD
    $nxToken = Get-OAuth2Token $env:NUTANIX_API_URL $env:NUTANIX_USER $env:NUTANIX_PASSWORD

    if (-not $vmToken) { throw "VMware Auth Failed" }

    $analysis = @{ 
        VMware = @{ Total=0; Success=0; Warning=0; Failed=0; WarnNames=@() }
        Nutanix = @{ Total=0; Success=0; Warning=0; Failed=0; WarnNames=@() }
    }
    $masterJobMap = @{} # KEY: normalized name, VALUE: { name, status, platform, time }

    $fromTime = (Get-Date).AddDays(-1)
    $fromStr = $fromTime.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")

    # --- 1. VMWARE JOBS ---
    $headers = @{ 'Authorization' = "Bearer $vmToken"; 'x-api-version' = '1.2-rev0' }
    $vmJobs = (Invoke-RestMethod -Uri "$($env:VMWARE_API_URL)/api/v1/jobs/states" -Method Get -Headers $headers).data
    
    foreach ($j in $vmJobs) {
        if ($j.name -match "Rescan|Security|Malware|Configuration") { continue }
        
        $norm = Normalize-Aggressive $j.name
        $status = "success"
        $res = ([string]$j.lastResult).ToLowerInvariant()
        
        if ($res -match "failed|error") { $status = "failed" }
        elseif ($res -match "warning") { $status = "warning" }
        
        # Check session logs for hidden warnings
        if ($status -eq "success" -and $j.lastRunId) {
            try {
                $logs = (Invoke-RestMethod -Uri "$($env:VMWARE_API_URL)/api/v1/sessions/$($j.lastRunId)/logs" -Method Get -Headers $headers).data
                if ($logs | Where-Object { $_.title -match "Warning" -or $_.description -match "Warning" }) {
                    $status = "warning"
                }
            } catch {}
        }
        $masterJobMap[$norm] = @{ name=$j.name; status=$status; platform="VMware"; time=(Get-Date) }
    }

    # --- 2. NUTANIX JOBS (Improved Session Fetch) ---
    if ($nxToken) {
        $nxHeaders = @{ 'Authorization' = "Bearer $nxToken" }
        $nxJobs = (Invoke-RestMethod -Uri "$($env:NUTANIX_API_URL)/api/v7/jobs" -Method Get -Headers $nxHeaders).results
        
        # Fetch ONLY sessions from the last 24 hours to ensure we get today's data
        $sessUrl = "$($env:NUTANIX_API_URL)/api/v7/sessions?from=$fromStr&limit=1000"
        $nxSess = (Invoke-RestMethod -Uri $sessUrl -Method Get -Headers $nxHeaders).results
        
        foreach ($nj in $nxJobs) {
            $norm = Normalize-Aggressive $nj.name
            if ($masterJobMap.ContainsKey($norm)) { continue } # Deduplicate

            $status = "success"
            
            # Find the latest session for this specific job within the last 24h
            $latestSess = $nxSess | Where-Object { $_.jobName -eq $nj.name -or $_.name -eq $nj.name } | Sort-Object finishTimeUtc -Descending | Select-Object -First 1
            
            if ($latestSess) {
                $sRes = ([string]$latestSess.result + [string]$latestSess.status).ToLowerInvariant()
                if ($sRes -match "failed|error") { $status = "failed" }
                elseif ($sRes -match "warning") { $status = "warning" }
                else { $status = "success" }
            } else {
                # If no session in last 24h, check the job's last status
                # (But usually if it's not in last 24h, we might want to report its last known state)
                $res = ([string]$nj.status).ToLowerInvariant()
                if ($res -match "failed|error") { $status = "failed" }
                elseif ($res -match "warning") { $status = "warning" }
            }

            $masterJobMap[$norm] = @{ name=$nj.name; status=$status; platform="Nutanix"; time=(Get-Date) }
        }
    }

    # --- 3. AGGREGATE ---
    foreach ($job in $masterJobMap.Values) {
        $p = $job.platform
        $analysis.$p.Total++
        if ($job.status -eq "success") { $analysis.$p.Success++ }
        elseif ($job.status -eq "warning") { 
            $analysis.$p.Warning++; $analysis.$p.WarnNames += $job.name 
        } else { $analysis.$p.Failed++ }
    }

    $tot = $analysis.VMware.Total + $analysis.Nutanix.Total
    $suc = $analysis.VMware.Success + $analysis.Nutanix.Success
    $war = $analysis.VMware.Warning + $analysis.Nutanix.Warning
    $fai = $analysis.VMware.Failed + $analysis.Nutanix.Failed

    # --- 4. REPORT ---
    $msg = @{
        text = "## Veeam Backup Status Report - $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
        attachments = @(@{
            color = if ($fai -gt 0) { "#ff0000" } elseif ($war -gt 0) { "#ffaa00" } else { "#00ff00" }
            fields = @(
                @{ title="Overall Summary"; short=$true; value="Total Jobs: $tot`nSuccess: $suc`nWarning: $war`nFailed: $fai" },
                @{ title="VMware Platform"; short=$true; value="Total: $($analysis.VMware.Total)`nSuccess: $($analysis.VMware.Success)`nWarning: $($analysis.VMware.Warning)" },
                @{ title="Nutanix Platform"; short=$true; value="Total: $($analysis.Nutanix.Total)`nSuccess: $($analysis.Nutanix.Success)`nWarning: $($analysis.Nutanix.Warning)" }
            )
        })
    }
    if ($analysis.VMware.WarnNames.Count -gt 0 -or $analysis.Nutanix.WarnNames.Count -gt 0) {
        $wList = ($analysis.VMware.WarnNames | ForEach-Object {"VMware: $_"}) + ($analysis.Nutanix.WarnNames | ForEach-Object {"Nutanix: $_"})
        $msg.attachments += @{ color="#ffaa00"; text="**Warning Jobs:**`n$($wList -join "`n")" }
    }
    
    Invoke-RestMethod -Uri $env:MATTERMOST_WEBHOOK_URL -Method Post -Body ($msg | ConvertTo-Json -Depth 10) -ContentType "application/json"
    Write-Host "Done! Report sent to Mattermost. Total Jobs: $tot (Success: $suc, Warning: $war, Failed: $fai)" -ForegroundColor Green

    # Cleanup debug files
    Get-ChildItem "debug_nx_*.ps1" | Remove-Item
} catch {
    Write-Error "Error: $($_.Exception.Message)"
}
