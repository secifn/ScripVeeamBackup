$ErrorActionPreference = "Stop"

# Configuration
$retentionDays = 30
$now = Get-Date
$cutoffDate = $now.AddDays(-$retentionDays)

# Resolve base directory as the folder this script lives in
$baseDirectory = Split-Path -Parent $MyInvocation.MyCommand.Definition

# Find archive directories that match the naming pattern
$archiveDirectories = Get-ChildItem -LiteralPath $baseDirectory -Directory -Filter "__archive_*" -ErrorAction SilentlyContinue

$deletedDirectories = @()
$keptDirectories = @()

foreach ($directory in $archiveDirectories) {
    $parsedDate = $null
    if ($directory.Name -match '^__archive_(\d{4})-(\d{2})-(\d{2})$') {
        try {
            $parsedDate = Get-Date -Year [int]$matches[1] -Month [int]$matches[2] -Day [int]$matches[3]
        }
        catch {
            $parsedDate = $null
        }
    }

    # Fallback to creation time if name cannot be parsed
    if (-not $parsedDate) {
        $parsedDate = $directory.CreationTime
    }

    if ($parsedDate -lt $cutoffDate) {
        try {
            Remove-Item -LiteralPath $directory.FullName -Recurse -Force
            $deletedDirectories += $directory.Name
        }
        catch {
            Write-Warning "Failed to delete '$($directory.FullName)': $($_.Exception.Message)"
            $keptDirectories += $directory.Name
        }
    }
    else {
        $keptDirectories += $directory.Name
    }
}

Write-Host "Cleanup completed at $now"
Write-Host "Retention: $retentionDays days (cutoff: $($cutoffDate.ToString('yyyy-MM-dd')))"
Write-Host "Deleted: $([string]::Join(', ', $deletedDirectories))"
Write-Host "Kept: $([string]::Join(', ', $keptDirectories))"


