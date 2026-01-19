# =====================================================
# สคริปต์ทดสอบระบบ Veeam Backup Monitor
# =====================================================

Write-Host "=== ทดสอบระบบ Veeam Backup Monitor ===" -ForegroundColor Green

# ตรวจสอบไฟล์ .env
Write-Host "`n1. ตรวจสอบไฟล์ .env..." -ForegroundColor Yellow
if (Test-Path ".env") {
    Write-Host "✓ ไฟล์ .env พบแล้ว" -ForegroundColor Green
    $envContent = Get-Content ".env"
    Write-Host "จำนวนบรรทัด: $($envContent.Count)" -ForegroundColor Cyan
} else {
    Write-Host "✗ ไม่พบไฟล์ .env" -ForegroundColor Red
}

# ตรวจสอบไฟล์หลัก
Write-Host "`n2. ตรวจสอบไฟล์หลัก..." -ForegroundColor Yellow
$requiredFiles = @("backup_monitor.ps1", "run_backup_monitor.bat", "setup_scheduled_task.ps1")
foreach ($file in $requiredFiles) {
    if (Test-Path $file) {
        Write-Host "✓ $file พบแล้ว" -ForegroundColor Green
    } else {
        Write-Host "✗ $file ไม่พบ" -ForegroundColor Red
    }
}

# ทดสอบการโหลด environment variables
Write-Host "`n3. ทดสอบการโหลด environment variables..." -ForegroundColor Yellow
try {
    if (Test-Path ".env") {
        Get-Content ".env" | ForEach-Object {
            if ($_ -match '^([^=]+)=(.*)$') {
                $name = $matches[1].Trim()
                $value = $matches[2].Trim()
                Set-Variable -Name $name -Value $value -Scope Global
                Write-Host "✓ โหลด $name" -ForegroundColor Green
            }
        }
        Write-Host "✓ โหลด environment variables สำเร็จ" -ForegroundColor Green
    }
} catch {
    Write-Host "✗ เกิดข้อผิดพลาดในการโหลด environment variables: $($_.Exception.Message)" -ForegroundColor Red
}

# ทดสอบการสร้างข้อความ Mattermost
Write-Host "`n4. ทดสอบการสร้างข้อความ Mattermost..." -ForegroundColor Yellow
try {
    $testAnalysis = @{
        TotalJobs = 5
        SuccessfulJobs = 3
        WarningJobs = 1
        FailedJobs = 1
        WarningJobNames = @("Test Warning Job")
        FailedJobNames = @("Test Failed Job")
        Platform = @{
            VMware = @{
                Total = 3
                Successful = 2
                Warning = 1
                Failed = 0
            }
            Nutanix = @{
                Total = 2
                Successful = 1
                Warning = 0
                Failed = 1
            }
        }
    }
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $message = @{
        text = "## Veeam Backup Status Report - $timestamp"
        attachments = @(
            @{
                color = "#ffaa00"
                fields = @(
                    @{
                        title = "Overall Summary"
                        value = "Total Jobs: $($testAnalysis.TotalJobs)`nSuccessful: $($testAnalysis.SuccessfulJobs)`nWarning: $($testAnalysis.WarningJobs)`nFailed: $($testAnalysis.FailedJobs)"
                        short = $true
                    }
                )
            }
        )
    }
    
    $body = $message | ConvertTo-Json -Depth 10
    Write-Host "✓ สร้างข้อความ Mattermost สำเร็จ" -ForegroundColor Green
    Write-Host "ตัวอย่างข้อความ: $body" -ForegroundColor Cyan
} catch {
    Write-Host "✗ เกิดข้อผิดพลาดในการสร้างข้อความ: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`n=== การทดสอบเสร็จสิ้น ===" -ForegroundColor Green
Write-Host "ระบบพร้อมใช้งาน!" -ForegroundColor Cyan
Write-Host "ขั้นตอนต่อไป: ตั้งค่า Scheduled Task" -ForegroundColor Yellow

pause 