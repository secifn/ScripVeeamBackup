# 🔄 ระบบตรวจสอบสถานะการ Backup ของ Veeam

ระบบนี้ถูกออกแบบมาเพื่อตรวจสอบสถานะการ Backup ของ Veeam จากทั้งสองแพลตฟอร์ม (VMware และ Nutanix) และส่งรายงานไปยัง Mattermost ทุกวันเวลา **08:20 น.**

ตั้งแต่เวอร์ชันล่าสุด (มกราคม 2026) ระบบได้รับการปรับปรุงตรรกะให้มีความแม่นยำสูงขึ้น:
- **VMware**: ตรวจสอบทั้งจาก `jobs/states` และ `session logs` เจาะลึก เพื่อหา Warning ที่ซ่อนอยู่ ให้ยอดตรงกับหน้าคอนโซล
- **Nutanix**: ใช้ระบบ **Time Filtering (24h)** ดึงข้อมูล Session เฉพาะของวันนี้เท่านั้น เพื่อป้องกันการดึงข้อมูลเก่ามาแสดงผล
- **Deduplication**: ระบบ "Aggressive Normalization" ช่วยตัดงานที่ซ้ำซ้อนระหว่างแพลตฟอร์ม ทำให้ยอดรวมถูกต้องที่ **30 Jobs** (2 VMware + 28 Nutanix)

## 📋 ความต้องการของระบบ

- Windows Server หรือ Windows 10/11
- PowerShell 5.0 หรือใหม่กว่า
- สิทธิ์ Administrator (สำหรับตั้ง Scheduled Task)
- การเชื่อมต่อเครือข่ายไปยัง Veeam Servers และ Mattermost

## 📁 โครงสร้างไฟล์

```
ScripVeeamFinal/
├── backup_monitor.ps1              # สคริปต์หลัก (Production Version)
├── .env                            # ไฟล์เก็บข้อมูลรหัสผ่านและ Token (สำคัญมาก)
├── คู่มือการใช้งาน.txt                # คู่มือฉบับย่อสำหรับการใช้งานทั่วไป
└── README_TH.md                   # คู่มือภาษาไทย (ฉบับนี้)
```

## ⚙️ การติดตั้งและตั้งค่า

### ขั้นตอนที่ 1: เตรียมไฟล์กำหนดค่า

ตรวจสอบข้อมูลในไฟล์ `.env` ให้ถูกต้อง:

```bash
# VMware API Configuration
VMWARE_API_URL=https://192.168.200.192:9419
VMWARE_USER=...
VMWARE_PASSWORD=...

# Nutanix API Configuration
NUTANIX_API_URL=https://192.168.211.46
NUTANIX_USER=...
NUTANIX_PASSWORD=...

# Mattermost Webhook Configuration
MATTERMOST_WEBHOOK_URL=https://mm.trd-dtc.one/hooks/...
```

### ขั้นตอนที่ 2: ตั้งค่า Scheduled Task

เพื่อให้ระบบทำงานอัตโนมัติทุกเช้า:
1. เปิด Task Scheduler
2. สร้าง Task ชื่อ **"veeambackup"**
3. ตั้งค่า Trigger: **Daily 08:20 AM**
4. ตั้งค่า Action: `powershell.exe -ExecutionPolicy Bypass -File "C:\Users\surat.va\Desktop\ScripVeeamFinal\backup_monitor.ps1"`
5. เลือก "Run with highest privileges"

## 🔧 ฟีเจอร์ของระบบ

- **Aggressive Deduplication**: ป้องกันการนับงานซ้ำซ้อนระหว่าง VMware และ Nutanix
- **Session-Based Status**: ดึงสถานะจากผลการรันจริง (Session) มากกว่าเพียงแค่สถานะของ Job
- **Hidden Warning Detection**: ตรวจหาคำแจ้งเตือนที่ซ่อนอยู่ใน Log ของ VMware
- **Auto-Cleanup**: ระบบจะลบไฟล์ Debug และไฟล์ชั่วคราวหลังทำงานเสร็จ

## 🚨 การแก้ไขปัญหา

### ปัญหาที่พบบ่อย

1. **ยอดงานไม่ครบ 30 Jobs**
   - ตรวจสอบว่ามีงาน Backup ใหม่เพิ่มขึ้น หรือมีงานถูกลบออกหรือไม่
   - ตรวจสอบการเชื่อมต่อ API ของทั้งสองแพลตฟอร์ม

2. **สถานะเป็น Success ทั้งหมดแต่หน้าคอนโซลมี Warning**
   - ตรวจสอบว่า API ของ Veeam อัปเดตข้อมูล Session แล้วหรือยัง (ปกติใช้เวลาไม่กี่นาทีหลังจบงาน)

3. **Authentication Failed**
   - ตรวจสอบรหัสผ่านในไฟล์ `.env` (รหัสผ่านอาจหมดอายุ)

---
**อัพเดตล่าสุด**: 20 มกราคม 2026
**สถานะ**: ระบบพร้อมใช้งาน 100% (Verified)
**ผู้พัฒนา**: AI Coding Assistant (Gemini)
