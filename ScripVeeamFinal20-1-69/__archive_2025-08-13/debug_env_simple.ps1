# =====================================================
# Debug Environment Variables (Simple Version)
# =====================================================

Write-Host "=== Debug Environment Variables ===" -ForegroundColor Green

# Check .env file
Write-Host "`n1. Checking .env file..." -ForegroundColor Yellow
if (Test-Path ".env") {
    Write-Host "✓ .env file found" -ForegroundColor Green
    $envContent = Get-Content ".env"
    Write-Host "Line count: $($envContent.Count)" -ForegroundColor Cyan
    
    Write-Host "`nFile content:" -ForegroundColor Yellow
    for ($i = 0; $i -lt $envContent.Count; $i++) {
        Write-Host "[$i]: '$($envContent[$i])'" -ForegroundColor Cyan
    }
} else {
    Write-Host "✗ .env file not found" -ForegroundColor Red
    exit 1
}

# Test loading environment variables
Write-Host "`n2. Testing environment variables loading..." -ForegroundColor Yellow
try {
    Get-Content ".env" | ForEach-Object {
        if ($_ -match '^([^=]+)=(.*)$') {
            $name = $matches[1].Trim()
            $value = $matches[2].Trim()
            
            # Check values
            Write-Host "Name: '$name'" -ForegroundColor Green
            Write-Host "Value: '$value'" -ForegroundColor Green
            Write-Host "Length: $($value.Length)" -ForegroundColor Cyan
            
            # Check special characters
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($value)
            Write-Host "Bytes: $($bytes -join ',')" -ForegroundColor Cyan
            
            Set-Variable -Name $name -Value $value -Scope Global
            Write-Host "✓ Loaded $name = '$value'" -ForegroundColor Green
            Write-Host "---" -ForegroundColor Gray
        }
    }
    Write-Host "✓ Environment variables loaded successfully" -ForegroundColor Green
} catch {
    Write-Host "✗ Error loading environment variables: $($_.Exception.Message)" -ForegroundColor Red
}

# Test URI creation
Write-Host "`n3. Testing URI creation..." -ForegroundColor Yellow
try {
    $vmwareUrl = $env:VMWARE_API_URL
    Write-Host "VMWARE_API_URL: '$vmwareUrl'" -ForegroundColor Cyan
    
    if ($vmwareUrl) {
        $uri = [System.Uri]::new($vmwareUrl)
        Write-Host "✓ URI created successfully: $uri" -ForegroundColor Green
        Write-Host "Host: $($uri.Host)" -ForegroundColor Cyan
        Write-Host "Port: $($uri.Port)" -ForegroundColor Cyan
        Write-Host "Scheme: $($uri.Scheme)" -ForegroundColor Cyan
    } else {
        Write-Host "✗ VMWARE_API_URL is null or empty" -ForegroundColor Red
    }
} catch {
    Write-Host "✗ Error creating URI: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`n=== Debug completed ===" -ForegroundColor Green
pause 