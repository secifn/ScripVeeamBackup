# =====================================================
# สคริปต์ Debug Environment Variables
# =====================================================

Write-Host "=== Debug Environment Variables ===" -ForegroundColor Green

# ตรวจสอบไฟล์ .env
Write-Host "`n1. ตรวจสอบไฟล์ .env..." -ForegroundColor Yellow
if (Test-Path ".env") {
    Write-Host "✓ ไฟล์ .env พบแล้ว" -ForegroundColor Green
    $envContent = Get-Content ".env"
    Write-Host "จำนวนบรรทัด: $($envContent.Count)" -ForegroundColor Cyan
    
    Write-Host "`nเนื้อหาไฟล์ .env:" -ForegroundColor Yellow
    for ($i = 0; $i -lt $envContent.Count; $i++) {
        Write-Host "[$i]: '$($envContent[$i])'" -ForegroundColor Cyan
    }
} else {
    Write-Host "✗ ไม่พบไฟล์ .env" -ForegroundColor Red
    exit 1
}

# ทดสอบการโหลด environment variables
Write-Host "`n2. ทดสอบการโหลด environment variables..." -ForegroundColor Yellow
try {
    Get-Content ".env" | ForEach-Object {
        if ($_ -match '^([^=]+)=(.*)$') {
            $name = $matches[1].Trim()
            $value = $matches[2].Trim()
            
            # ตรวจสอบค่า
            Write-Host "Name: '$name'" -ForegroundColor Green
            Write-Host "Value: '$value'" -ForegroundColor Green
            Write-Host "Length: $($value.Length)" -ForegroundColor Cyan
            
            # ตรวจสอบอักขระพิเศษ
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($value)
            Write-Host "Bytes: $($bytes -join ',')" -ForegroundColor Cyan
            
            Set-Variable -Name $name -Value $value -Scope Global
            Write-Host "✓ โหลด $name = '$value'" -ForegroundColor Green
            Write-Host "---" -ForegroundColor Gray
        }
    }
    Write-Host "✓ โหลด environment variables สำเร็จ" -ForegroundColor Green
} catch {
    Write-Host "✗ เกิดข้อผิดพลาดในการโหลด environment variables: $($_.Exception.Message)" -ForegroundColor Red
}

# ทดสอบการสร้าง URI
Write-Host "`n3. ทดสอบการสร้าง URI..." -ForegroundColor Yellow
try {
    $vmwareUrl = $env:VMWARE_API_URL
    Write-Host "VMWARE_API_URL: '$vmwareUrl'" -ForegroundColor Cyan
    
    if ($vmwareUrl) {
        $uri = [System.Uri]::new($vmwareUrl)
        Write-Host "✓ สร้าง URI สำเร็จ: $uri" -ForegroundColor Green
        Write-Host "Host: $($uri.Host)" -ForegroundColor Cyan
        Write-Host "Port: $($uri.Port)" -ForegroundColor Cyan
        Write-Host "Scheme: $($uri.Scheme)" -ForegroundColor Cyan
    } else {
        Write-Host "✗ VMWARE_API_URL เป็น null หรือว่าง" -ForegroundColor Red
    }
} catch {
    Write-Host "✗ เกิดข้อผิดพลาดในการสร้าง URI: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`n=== การ Debug เสร็จสิ้น ===" -ForegroundColor Green
pause 