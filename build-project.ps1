# Скрипт для сборки проекта
Write-Host "🚀 Сборка проекта..." -ForegroundColor Cyan
Write-Host ""

# Шаг 1: Сборка React приложения
Write-Host "📦 Шаг 1: Сборка React приложения..." -ForegroundColor Yellow
Set-Location "Backend\ClientApp"

if (-not (Test-Path "node_modules")) {
    Write-Host "  📥 Установка зависимостей..." -ForegroundColor Gray
    npm install
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  ❌ Ошибка установки зависимостей!" -ForegroundColor Red
        Set-Location "..\.."
        exit 1
    }
}

Write-Host "  🔨 Сборка React..." -ForegroundColor Gray
npm run build
if ($LASTEXITCODE -ne 0) {
    Write-Host "  ❌ Ошибка сборки React!" -ForegroundColor Red
    Set-Location "..\.."
    exit 1
}

Set-Location "..\.."
Write-Host "  ✅ React собран" -ForegroundColor Green
Write-Host ""

# Шаг 2: Подготовка wwwroot
Write-Host "📁 Шаг 2: Подготовка wwwroot..." -ForegroundColor Yellow
$wwwrootPath = "Backend\wwwroot"
$buildPath = "$wwwrootPath\build"

if (-not (Test-Path $wwwrootPath)) {
    New-Item -ItemType Directory -Path $wwwrootPath -Force | Out-Null
}

if (Test-Path $buildPath) {
    Remove-Item -Path $buildPath -Recurse -Force
}

New-Item -ItemType Directory -Path $buildPath -Force | Out-Null
Copy-Item -Path "Backend\ClientApp\build\*" -Destination $buildPath -Recurse -Force
Write-Host "  ✅ wwwroot подготовлен" -ForegroundColor Green
Write-Host ""

# Шаг 3: Публикация .NET приложения
Write-Host "🔨 Шаг 3: Публикация .NET приложения..." -ForegroundColor Yellow
Set-Location "Backend"

if (Test-Path "publish") {
    Remove-Item -Path "publish" -Recurse -Force
}

dotnet publish -c Release -o ./publish --no-self-contained
if ($LASTEXITCODE -ne 0) {
    Write-Host "  ❌ Ошибка публикации .NET!" -ForegroundColor Red
    Set-Location ".."
    exit 1
}

Set-Location ".."
Write-Host "  ✅ .NET приложение опубликовано" -ForegroundColor Green
Write-Host ""

Write-Host "✅ Проект успешно собран!" -ForegroundColor Green
Write-Host "📦 Файлы для деплоя: Backend\publish\" -ForegroundColor Cyan

