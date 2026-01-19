# Veeam Backup Monitor – สรุปการทำงาน (ภาษาไทย)

## ภาพรวม
- ตรวจสอบงานสำรองข้อมูลจาก 2 แพลตฟอร์ม: VMware และ Nutanix
- สรุปผลและส่งรายงานไปยัง Mattermost ทุกวัน 08:30 น.
- รองรับการรันแบบ Scheduled Task และรันด้วยตนเอง

## แหล่งข้อมูลที่ใช้
- VMware
  - สถานะล่าสุดของงาน: `/api/v1/jobs/states`
  - บันทึกเหตุการณ์ของแต่ละ Session ภายใน 24 ชม.: `/api/v1/sessions/{id}/logs`
- Nutanix: `/api/v7/jobs`

## กติกาการคำนวณ (ไม่ซ้อนกัน)
- รวมรายชื่อ Warning ของ VMware จากทั้ง jobs/states และ session logs (24 ชม.) แล้วตัดรายการซ้ำ
- นับค่าแบบไม่ซ้อน (mutually exclusive)
  - VMware: `Successful = Total − Warning − Failed`
  - Overall: รวมค่าจาก VMware + Nutanix หลังตัดซ้ำแล้ว

## สิ่งที่รายงานใน Mattermost
- Overall Summary: Total, Successful, Warning, Failed
- รายงานแยกแพลตฟอร์ม: VMware, Nutanix
- รายชื่อ Warning/Failed แสดงเป็นรายการแบบอ่านง่าย
- สีข้อความ: เขียว (Success), เหลือง (Warning), แดง (Failed)

## วิธีใช้งานหลัก
- รันทันที:
  - `powershell.exe -ExecutionPolicy Bypass -File "backup_monitor.ps1"`
- ติดตั้ง Scheduled Task (แนะนำ):
  - รัน `setup_scheduled_task.ps1` แบบ Run as Administrator

## การแก้ไขปัญหาเบื้องต้น
- ตรวจสอบไฟล์ `.env` (URL, USER, PASSWORD, MATTERMOST_WEBHOOK_URL)
- ตรวจสอบการเชื่อมต่อ API/เครือข่าย (VMware/Nutanix)
- ตรวจสอบสิทธิ์และสถานะ Scheduled Task

## ความปลอดภัย
- เก็บไฟล์ `.env` ให้มีสิทธิ์เข้าถึงจำกัด
- ใช้ HTTPS สำหรับการเรียก API
- เปลี่ยนรหัสผ่านเป็นระยะ

---
อัปเดตล่าสุด: 2025-08-27
