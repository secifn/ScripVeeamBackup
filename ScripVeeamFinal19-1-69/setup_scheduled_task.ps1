# =====================================================
# สคริปต์ตั้งค่า Scheduled Task สำหรับ Veeam Backup Monitor
# - เรียกใช้ PowerShell script โดยตรง (ไม่ผ่าน .bat) เพื่อลดปัญหา pause/ขอสิทธิ์
# - ป้องกันการรันซ้อน (IgnoreNew)
# - กำหนดเวลาตัดจบอัตโนมัติ (20 นาที)
# =====================================================

# ตรวจสอบสิทธิ์การทำงาน
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "สคริปต์นี้ต้องการสิทธิ์ Administrator" -ForegroundColor Red
    Write-Host "กรุณารันสคริปต์ด้วยสิทธิ์ Administrator" -ForegroundColor Yellow
    pause
    exit 1
}

# รับพาธของสคริปต์ปัจจุบัน
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$psFilePath = Join-Path $scriptPath "backup_monitor.ps1"

# ตรวจสอบว่าไฟล์ PowerShell อยู่หรือไม่
if (-not (Test-Path $psFilePath)) {
    Write-Host "ไม่พบไฟล์ backup_monitor.ps1 ในโฟลเดอร์ปัจจุบัน" -ForegroundColor Red
    pause
    exit 1
}

# ชื่อของ Scheduled Task
$taskName = "VeeamBackupMonitor"
$taskDescription = "ตรวจสอบสถานะการ Backup ของ Veeam จาก VMware และ Nutanix ทุกวันเวลา 8:30 น."

try {
    # ลบ Scheduled Task เดิมถ้ามี
    Write-Host "กำลังตรวจสอบ Scheduled Task เดิม..." -ForegroundColor Yellow
    $existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($existingTask) {
        Write-Host "พบ Scheduled Task เดิม กำลังลบ..." -ForegroundColor Yellow
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
    }
    
    # สร้าง Scheduled Task ใหม่ (เรียกใช้งาน PowerShell โดยตรง)
    Write-Host "กำลังสร้าง Scheduled Task ใหม่..." -ForegroundColor Green
    
    $psArgs = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$psFilePath`""
    $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument $psArgs -WorkingDirectory $scriptPath
    $trigger = New-ScheduledTaskTrigger -Daily -At "8:30 AM"
    $settings = New-ScheduledTaskSettingsSet `
        -AllowStartIfOnBatteries `
        -DontStopIfGoingOnBatteries `
        -StartWhenAvailable `
        -RunOnlyIfNetworkAvailable `
        -MultipleInstances StopExisting `
        -ExecutionTimeLimit (New-TimeSpan -Minutes 20)
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
    
    $task = New-ScheduledTask -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description $taskDescription
    
    # ลงทะเบียน Scheduled Task
    Register-ScheduledTask -TaskName $taskName -InputObject $task
    
    Write-Host "สร้าง Scheduled Task สำเร็จ!" -ForegroundColor Green
    Write-Host "Task Name: $taskName" -ForegroundColor Cyan
    Write-Host "ทำงานทุกวันเวลา: 8:30 น." -ForegroundColor Cyan
    Write-Host "สถานะ: เปิดใช้งาน" -ForegroundColor Green
    
    # แสดงข้อมูล Scheduled Task
    Write-Host "`nข้อมูล Scheduled Task:" -ForegroundColor Yellow
    Get-ScheduledTask -TaskName $taskName | Format-List Name, State, LastRunTime, NextRunTime
    
} catch {
    Write-Host "เกิดข้อผิดพลาดในการสร้าง Scheduled Task: $($_.Exception.Message)" -ForegroundColor Red
    pause
    exit 1
}

Write-Host "`nการตั้งค่าเสร็จสิ้น!" -ForegroundColor Green
Write-Host "ระบบจะตรวจสอบสถานะการ Backup ทุกวันเวลา 8:30 น." -ForegroundColor Cyan
Write-Host "ผลลัพธ์จะถูกส่งไปยัง Mattermost ตามที่กำหนด" -ForegroundColor Cyan

pause 