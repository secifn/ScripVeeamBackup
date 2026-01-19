Param(
    [string]$Input = "Veeam_Backup_Monitor_Summary_TH.md",
    [string]$Output = "Veeam_Backup_Monitor_Summary_TH.pdf"
)

$ErrorActionPreference = "Stop"

function Use-Pandoc {
    Param([string]$Src, [string]$Dst)
    try {
        pandoc --version | Out-Null
    } catch {
        return $false
    }
    & pandoc -f markdown -t pdf -o $Dst $Src
    return (Test-Path $Dst)
}

function Use-Wkhtmltopdf {
    Param([string]$Src, [string]$Dst)
    try {
        wkhtmltopdf -V | Out-Null
    } catch {
        return $false
    }
    $tempHtml = [System.IO.Path]::ChangeExtension($Src, ".html")
    $markdown = Get-Content -Raw -LiteralPath $Src
    $html = "<html><head><meta charset='utf-8'><style>body{font-family:Segoe UI,Arial,'TH Sarabun New',sans-serif;line-height:1.45;padding:24px;} h1,h2,h3{margin-top:18px;} code{background:#f4f4f4;padding:2px 4px;border-radius:4px;}</style></head><body>" + ([System.Web.HttpUtility]::HtmlEncode($markdown) -replace "\n","<br/>") + "</body></html>"
    Set-Content -LiteralPath $tempHtml -Value $html -Encoding UTF8
    & wkhtmltopdf $tempHtml $Dst
    Remove-Item -LiteralPath $tempHtml -Force -ErrorAction SilentlyContinue
    return (Test-Path $Dst)
}

# Try pandoc first, then wkhtmltopdf. If neither exists, export HTML fallback.
if (Use-Pandoc -Src $Input -Dst $Output) { Write-Host "Exported PDF via pandoc: $Output"; exit 0 }
if (Use-Wkhtmltopdf -Src $Input -Dst $Output) { Write-Host "Exported PDF via wkhtmltopdf: $Output"; exit 0 }

# Fallback: produce HTML file so the user can Save as PDF from browser
$Fallback = [System.IO.Path]::ChangeExtension($Output, ".html")
$markdown = Get-Content -Raw -LiteralPath $Input
$html = "<html><head><meta charset='utf-8'><style>body{font-family:Segoe UI,Arial,'TH Sarabun New',sans-serif;line-height:1.45;padding:24px;} h1,h2,h3{margin-top:18px;} code{background:#f4f4f4;padding:2px 4px;border-radius:4px;}</style></head><body>" + ([System.Web.HttpUtility]::HtmlEncode($markdown) -replace "\n","<br/>") + "</body></html>"
Set-Content -LiteralPath $Fallback -Value $html -Encoding UTF8
Write-Warning "ไม่พบ pandoc/wkhtmltopdf: สร้างไฟล์ HTML ไว้แทน ($Fallback) เปิดในเบราว์เซอร์แล้วพิมพ์เป็น PDF ได้"
