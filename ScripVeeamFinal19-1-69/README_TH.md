# 🔄 ระบบตรวจสอบสถานะการ Backup ของ Veeam

ระบบนี้ถูกออกแบบมาเพื่อตรวจสอบสถานะการ Backup ของ Veeam จากทั้งสองแพลตฟอร์ม (VMware และ Nutanix) และส่งรายงานไปยัง Mattermost ทุกวันเวลา 8:30 น.

ตั้งแต่เวอร์ชันล่าสุด ระบบจะนับ Warning ของ VMware จาก 2 แหล่งข้อมูลร่วมกันเพื่อให้ตรงกับหน้าคอนโซลมากที่สุด:
- สถานะล่าสุดของงานจาก `/api/v1/jobs/states`
- ผลตรวจจาก session logs ภายใน 24 ชั่วโมง (`/api/v1/sessions/{id}/logs`)
ระบบจะรวมรายชื่อ Warning ที่ได้และตัดซ้ำอัตโนมัติ ทำให้ตัวเลข Warning ตรงกับรายชื่อจริงในรายงาน

หมายเหตุด้านการคำนวณ (ไม่ซ้อนกัน):
- สำหรับ VMware จะคำนวณค่า Successful ใหม่เป็น `Successful = Total − Warning − Failed` หลังรวม Warning จาก session logs แล้ว เพื่อป้องกันจำนวนซ้ำ

## 📋 ความต้องการของระบบ

- Windows Server หรือ Windows 10/11
- PowerShell 5.0 หรือใหม่กว่า
- สิทธิ์ Administrator
- การเชื่อมต่ออินเทอร์เน็ต

## 📁 โครงสร้างไฟล์

```
ScripVeeamFinal/
├── run_backup_monitor.bat          # ไฟล์ Batch สำหรับรันด้วยสิทธิ์ Admin
├── backup_monitor.ps1              # สคริปต์ PowerShell หลัก
├── setup_scheduled_task.ps1        # สคริปต์ตั้งค่า Scheduled Task
├── env_config.txt                  # ไฟล์กำหนดค่าสภาพแวดล้อม
└── README_TH.md                   # คู่มือการใช้งาน (ภาษาไทย)
```

## ⚙️ การติดตั้งและตั้งค่า

### ขั้นตอนที่ 1: เตรียมไฟล์กำหนดค่า

1. เปลี่ยนชื่อไฟล์ `env_config.txt` เป็น `.env`
2. ตรวจสอบและแก้ไขข้อมูลในไฟล์ `.env` ให้ถูกต้อง:

```bash
# VMware API Configuration
VMWARE_API_URL=https://192.168.200.192:9419
VMWARE_USER=surat.va
VMWARE_PASSWORD=Aon@5940#qwert

# Nutanix API Configuration
NUTANIX_API_URL=https://192.168.211.46
NUTANIX_USER=admindtc
NUTANIX_PASSWORD=T_T&then^o^3579

# Mattermost Webhook Configuration
MATTERMOST_WEBHOOK_URL=https://mm.trd-dtc.one/hooks/5ju8hrjanbfnfruk1uo5ns6sry
```

### ขั้นตอนที่ 2: ทดสอบการทำงาน

1. คลิกขวาที่ไฟล์ `run_backup_monitor.bat`
2. เลือก "Run as administrator"
3. ตรวจสอบว่าสคริปต์ทำงานได้ปกติ

### ขั้นตอนที่ 3: ตั้งค่า Scheduled Task

1. คลิกขวาที่ไฟล์ `setup_scheduled_task.ps1`
2. เลือก "Run as administrator"
3. รอให้สคริปต์สร้าง Scheduled Task เสร็จสิ้น

## 🔧 ฟีเจอร์ของระบบ

### ✅ สิ่งที่ระบบทำได้

- **ตรวจสอบสถานะการ Backup**: ดึงข้อมูลจาก VMware และ Nutanix APIs
- **วิเคราะห์ผลลัพธ์**: แยกประเภทงานเป็น Successful, Warning, Failed
- **แสดงรายงาน**: แสดงรายชื่องานที่มีปัญหา (Warning/Failed)
- **ส่งแจ้งเตือน**: ส่งผลลัพธ์ไปยัง Mattermost
- **ทำงานอัตโนมัติ**: ทำงานทุกวันเวลา 8:30 น.

### 📊 ข้อมูลที่แสดงในรายงาน

- **จำนวนงานทั้งหมด**: งาน Backup ทั้งหมดใน 24 ชั่วโมงที่ผ่านมา
- **งานสำเร็จ**: จำนวนงานที่สำเร็จ
- **งานมีปัญหา**: จำนวนงานที่มี Warning (รวมจาก jobs/states และ session logs 24 ชม.)
- **งานล้มเหลว**: จำนวนงานที่ Failed
- **รายชื่องาน**: แสดงรายชื่องานที่มีปัญหา

## 🚨 การแก้ไขปัญหา

### ปัญหาที่พบบ่อย

1. **ไม่สามารถเชื่อมต่อ API ได้**
   - ตรวจสอบ URL และข้อมูลเข้าสู่ระบบในไฟล์ `.env`
   - ตรวจสอบการเชื่อมต่อเครือข่าย

2. **ไม่สามารถส่งแจ้งเตือนไปยัง Mattermost ได้**
   - ตรวจสอบ Webhook URL ในไฟล์ `.env`
   - ตรวจสอบการเชื่อมต่ออินเทอร์เน็ต

3. **Scheduled Task ไม่ทำงาน**
   - ตรวจสอบว่า Task ถูกสร้างขึ้นแล้ว
   - ตรวจสอบสิทธิ์การทำงาน

### คำสั่งสำหรับตรวจสอบ

```powershell
# ตรวจสอบ Scheduled Task
Get-ScheduledTask -TaskName "VeeamBackupMonitor"

# ดูประวัติการทำงาน
Get-ScheduledTask -TaskName "VeeamBackupMonitor" | Get-ScheduledTaskInfo

# ลบ Scheduled Task (ถ้าต้องการ)
Unregister-ScheduledTask -TaskName "VeeamBackupMonitor" -Confirm:$false
```

## 📝 การปรับแต่ง

### การเปลี่ยนเวลาทำงาน

แก้ไขไฟล์ `setup_scheduled_task.ps1` บรรทัดที่ 25:

```powershell
$trigger = New-ScheduledTaskTrigger -Daily -At "8:30 AM"  # เปลี่ยนเวลาได้
```

### การเพิ่มแพลตฟอร์มใหม่

1. เพิ่มข้อมูล API ในไฟล์ `.env`
2. แก้ไขฟังก์ชันใน `backup_monitor.ps1`
3. เพิ่มการวิเคราะห์ในฟังก์ชัน `Analyze-BackupStatus`

## 🔒 ความปลอดภัย

- ไฟล์ `.env` ควรมีสิทธิ์การเข้าถึงที่จำกัด
- ข้อมูลเข้าสู่ระบบควรถูกเข้ารหัส
- ควรเปลี่ยนรหัสผ่านเป็นประจำ

## 📞 การสนับสนุน

หากพบปัญหาหรือต้องการความช่วยเหลือ กรุณาติดต่อทีม IT หรือสร้าง Issue ในระบบ

---

**หมายเหตุ**: ระบบนี้ถูกออกแบบมาเพื่อทำงานกับ Veeam Backup & Replication และ Veeam Backup for Nutanix AHV เท่านั้น 