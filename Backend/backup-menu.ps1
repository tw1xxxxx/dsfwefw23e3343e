# Скрипт для создания резервной копии menu.json
# Использование: .\Backend\backup-menu.ps1

$ErrorActionPreference = "Stop"

$backupDir = Join-Path $PSScriptRoot "backups"
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$sourceDev = Join-Path $PSScriptRoot "ClientApp\public\menu.json"
$sourceProd = Join-Path $PSScriptRoot "wwwroot\menu.json"

Write-Host "🔄 Создание резервной копии menu.json..." -ForegroundColor Cyan

# Создаем папку для бэкапов
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null

$backupCount = 0

# Копируем dev версию
if (Test-Path $sourceDev) {
    $backupPath = Join-Path $backupDir "menu_dev_$timestamp.json"
    Copy-Item $sourceDev $backupPath -Force
    Write-Host "✅ Резервная копия menu.json (dev) создана:" -ForegroundColor Green
    Write-Host "   $backupPath" -ForegroundColor Gray
    $backupCount++
} else {
    Write-Host "⚠️  Файл не найден: $sourceDev" -ForegroundColor Yellow
}

# Копируем prod версию
if (Test-Path $sourceProd) {
    $backupPath = Join-Path $backupDir "menu_prod_$timestamp.json"
    Copy-Item $sourceProd $backupPath -Force
    Write-Host "✅ Резервная копия menu.json (prod) создана:" -ForegroundColor Green
    Write-Host "   $backupPath" -ForegroundColor Gray
    $backupCount++
} else {
    Write-Host "⚠️  Файл не найден: $sourceProd" -ForegroundColor Yellow
}

if ($backupCount -gt 0) {
    Write-Host "`n✅ Создано резервных копий: $backupCount" -ForegroundColor Green
    Write-Host "📁 Папка с бэкапами: $backupDir" -ForegroundColor Cyan
} else {
    Write-Host "`n❌ Резервные копии не созданы. Проверьте пути к файлам." -ForegroundColor Red
    exit 1
}



