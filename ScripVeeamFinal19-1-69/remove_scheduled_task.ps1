# =====================================================
# สคริปต์ลบ Scheduled Task สำหรับ Veeam Backup Monitor
# =====================================================

# ตรวจสอบสิทธิ์การทำงาน
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "สคริปต์นี้ต้องการสิทธิ์ Administrator" -ForegroundColor Red
    Write-Host "กรุณารันสคริปต์ด้วยสิทธิ์ Administrator" -ForegroundColor Yellow
    pause
    exit 1
}

# ชื่อของ Scheduled Task
$taskName = "VeeamBackupMonitor"

try {
    # ตรวจสอบว่า Scheduled Task มีอยู่หรือไม่
    Write-Host "กำลังตรวจสอบ Scheduled Task..." -ForegroundColor Yellow
    $existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    
    if ($existingTask) {
        Write-Host "พบ Scheduled Task: $taskName" -ForegroundColor Yellow
        Write-Host "สถานะ: $($existingTask.State)" -ForegroundColor Cyan
        
        # ถามยืนยันก่อนลบ
        $confirm = Read-Host "คุณต้องการลบ Scheduled Task นี้หรือไม่? (Y/N)"
        
        if ($confirm -eq "Y" -or $confirm -eq "y") {
            Write-Host "กำลังลบ Scheduled Task..." -ForegroundColor Red
            Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
            Write-Host "ลบ Scheduled Task สำเร็จ!" -ForegroundColor Green
        } else {
            Write-Host "ยกเลิกการลบ Scheduled Task" -ForegroundColor Yellow
        }
    } else {
        Write-Host "ไม่พบ Scheduled Task: $taskName" -ForegroundColor Yellow
        Write-Host "ไม่มีการดำเนินการใดๆ" -ForegroundColor Cyan
    }
    
} catch {
    Write-Host "เกิดข้อผิดพลาดในการลบ Scheduled Task: $($_.Exception.Message)" -ForegroundColor Red
    pause
    exit 1
}

Write-Host "`nการดำเนินการเสร็จสิ้น!" -ForegroundColor Green
pause 