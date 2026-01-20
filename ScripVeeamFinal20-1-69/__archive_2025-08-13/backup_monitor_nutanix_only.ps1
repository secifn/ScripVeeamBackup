# =====================================================
# Veeam Backup Monitor - Nutanix Only
# =====================================================

# Set error action preference
$ErrorActionPreference = "Stop"

# Function to load environment variables from .env file
function Load-EnvironmentVariables {
    param([string]$envFile = ".env")
    
    if (Test-Path $envFile) {
        Get-Content $envFile | ForEach-Object {
            if ($_ -match '^([^=]+)=(.*)$') {
                $name = $matches[1].Trim()
                $value = $matches[2].Trim()
                Set-Item -Path "env:$name" -Value $value
                Write-Host "Debug: Set $name = '$value'" -ForegroundColor Green
            }
        }
        Write-Host "Environment variables loaded from $envFile"
    } else {
        Write-Error "Environment file $envFile not found!"
        exit 1
    }
}

# Function to get OAuth2 token for Nutanix
function Get-NutanixOAuth2Token {
    param(
        [string]$Url,
        [string]$Username,
        [string]$Password
    )
    
    try {
        # Clean and validate URL
        $cleanUrl = $Url.Trim()
        Write-Host "Debug: URL = '$cleanUrl'" -ForegroundColor Yellow
        
        # Skip SSL certificate validation
        [System.Net.ServicePointManager]::ServerCertificateValidationCallback = {$true}
        
        $body = @{
            grant_type = "password"
            username = $Username
            password = $Password
        }
        
        $tokenUrl = "$cleanUrl/api/oauth2/token"
        Write-Host "Debug: Token URL = '$tokenUrl'" -ForegroundColor Yellow
        
        $response = Invoke-RestMethod -Uri $tokenUrl -Method Post -Body $body -ContentType "application/x-www-form-urlencoded"
        Write-Host "Debug: Response = $($response | ConvertTo-Json -Depth 10)" -ForegroundColor Green
        
        # Handle different token field names
        if ($response.access_token) {
            return $response.access_token
        } elseif ($response.accessToken) {
            return $response.accessToken
        } else {
            throw "No access token found in response"
        }
    }
    catch {
        Write-Error "Failed to get Nutanix OAuth2 token: $($_.Exception.Message)"
        return $null
    }
}

# Function to get Nutanix backup jobs
function Get-NutanixBackupJobs {
    param([string]$Token, [string]$BaseUrl)
    
    try {
        $headers = @{
            "Authorization" = "Bearer $Token"
            "Content-Type" = "application/json"
        }
        
        # Get all jobs and filter for the last 24 hours
        $url = "$BaseUrl/api/v7/jobs"
        $response = Invoke-RestMethod -Uri $url -Method Get -Headers $headers
        Write-Host "Debug: Jobs Response = $($response | ConvertTo-Json -Depth 10)" -ForegroundColor Yellow
        
        # Filter jobs from last 24 hours
        $yesterday = (Get-Date).AddDays(-1)
        $filteredJobs = $response.data | Where-Object { 
            $_.lastResult -and $_.lastResult.endTime -and 
            [DateTime]::Parse($_.lastResult.endTime) -gt $yesterday 
        }
        
        return $filteredJobs
    }
    catch {
        Write-Error "Failed to get Nutanix backup jobs: $($_.Exception.Message)"
        return @()
    }
}

# Function to analyze backup status
function Analyze-BackupStatus {
    param([array]$NutanixJobs)
    
    $analysis = @{
        TotalJobs = 0
        SuccessfulJobs = 0
        WarningJobs = 0
        FailedJobs = 0
        WarningJobNames = @()
        FailedJobNames = @()
        Platform = @{
            Nutanix = @{
                Total = 0
                Successful = 0
                Warning = 0
                Failed = 0
                WarningNames = @()
                FailedNames = @()
            }
        }
    }
    
    # Analyze Nutanix jobs
    foreach ($job in $NutanixJobs) {
        $analysis.Platform.Nutanix.Total++
        $analysis.TotalJobs++
        
        switch ($job.lastResult.result) {
            "Success" { 
                $analysis.Platform.Nutanix.Successful++
                $analysis.SuccessfulJobs++
            }
            "Warning" { 
                $analysis.Platform.Nutanix.Warning++
                $analysis.WarningJobs++
                $analysis.Platform.Nutanix.WarningNames += $job.name
                $analysis.WarningJobNames += "Nutanix: $($job.name)"
            }
            "Failed" { 
                $analysis.Platform.Nutanix.Failed++
                $analysis.FailedJobs++
                $analysis.Platform.Nutanix.FailedNames += $job.name
                $analysis.FailedJobNames += "Nutanix: $($job.name)"
            }
        }
    }
    
    return $analysis
}

# Function to send Mattermost notification
function Send-MattermostNotification {
    param(
        [hashtable]$Analysis,
        [string]$WebhookUrl
    )
    
    try {
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        
        # Create message content
        $message = @{
            text = "## Veeam Backup Status Report - $timestamp"
            attachments = @(
                @{
                    color = if ($Analysis.FailedJobs -gt 0) { "#ff0000" } elseif ($Analysis.WarningJobs -gt 0) { "#ffaa00" } else { "#00ff00" }
                    fields = @(
                        @{
                            title = "Overall Summary"
                            value = "Total Jobs: $($Analysis.TotalJobs)`nSuccessful: $($Analysis.SuccessfulJobs)`nWarning: $($Analysis.WarningJobs)`nFailed: $($Analysis.FailedJobs)"
                            short = $true
                        },
                        @{
                            title = "Nutanix Platform"
                            value = "Total: $($Analysis.Platform.Nutanix.Total)`nSuccessful: $($Analysis.Platform.Nutanix.Successful)`nWarning: $($Analysis.Platform.Nutanix.Warning)`nFailed: $($Analysis.Platform.Nutanix.Failed)"
                            short = $true
                        }
                    )
                }
            )
        }
        
        # Add warning jobs if any
        if ($Analysis.WarningJobNames.Count -gt 0) {
            $warningText = "**Warning Jobs:**`n" + ($Analysis.WarningJobNames -join "`n")
            $message.attachments += @{
                color = "#ffaa00"
                text = $warningText
            }
        }
        
        # Add failed jobs if any
        if ($Analysis.FailedJobNames.Count -gt 0) {
            $failedText = "**Failed Jobs:**`n" + ($Analysis.FailedJobNames -join "`n")
            $message.attachments += @{
                color = "#ff0000"
                text = $failedText
            }
        }
        
        # Send to Mattermost
        $body = $message | ConvertTo-Json -Depth 10
        $response = Invoke-RestMethod -Uri $WebhookUrl -Method Post -Body $body -ContentType "application/json"
        
        Write-Host "Mattermost notification sent successfully"
    }
    catch {
        Write-Error "Failed to send Mattermost notification: $($_.Exception.Message)"
    }
}

# Main execution
try {
    Write-Host "Starting Veeam Backup Monitor (Nutanix Only)..." -ForegroundColor Green
    
    # Load environment variables
    Load-EnvironmentVariables
    
    # Get Nutanix token
    Write-Host "Getting Nutanix OAuth2 token..."
    $nutanixToken = Get-NutanixOAuth2Token -Url $env:NUTANIX_API_URL -Username $env:NUTANIX_USER -Password $env:NUTANIX_PASSWORD
    
    if (-not $nutanixToken) {
        throw "Failed to get Nutanix OAuth2 token"
    }
    
    # Get backup jobs from Nutanix
    Write-Host "Fetching Nutanix backup jobs..."
    $nutanixJobs = Get-NutanixBackupJobs -Token $nutanixToken -BaseUrl $env:NUTANIX_API_URL
    
    # Analyze backup status
    Write-Host "Analyzing backup status..."
    $analysis = Analyze-BackupStatus -NutanixJobs $nutanixJobs
    
    # Display summary
    Write-Host "`n=== Backup Status Summary ===" -ForegroundColor Cyan
    Write-Host "Total Jobs: $($analysis.TotalJobs)"
    Write-Host "Successful: $($analysis.SuccessfulJobs)"
    Write-Host "Warning: $($analysis.WarningJobs)"
    Write-Host "Failed: $($analysis.FailedJobs)"
    
    if ($analysis.WarningJobNames.Count -gt 0) {
        Write-Host "`nWarning Jobs:" -ForegroundColor Yellow
        $analysis.WarningJobNames | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
    }
    
    if ($analysis.FailedJobNames.Count -gt 0) {
        Write-Host "`nFailed Jobs:" -ForegroundColor Red
        $analysis.FailedJobNames | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    }
    
    # Send notification to Mattermost
    if ($env:MATTERMOST_WEBHOOK_URL) {
        Write-Host "`nSending notification to Mattermost..."
        Send-MattermostNotification -Analysis $analysis -WebhookUrl $env:MATTERMOST_WEBHOOK_URL
    } else {
        Write-Warning "MATTERMOST_WEBHOOK_URL not configured, skipping notification"
    }
    
    Write-Host "`nBackup monitoring completed successfully!" -ForegroundColor Green
}
catch {
    Write-Error "Backup monitoring failed: $($_.Exception.Message)"
    exit 1
} 