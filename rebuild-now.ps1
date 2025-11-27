# Быстрая пересборка проекта с последними изменениями
Write-Host "🔄 Пересборка проекта..." -ForegroundColor Cyan
Write-Host ""

# Шаг 1: Сборка React
Write-Host "📦 Сборка React приложения..." -ForegroundColor Yellow
Set-Location Backend\ClientApp

if (-not (Test-Path "node_modules")) {
    Write-Host "  📥 Установка зависимостей..." -ForegroundColor Gray
    npm install
}

npm run build

if (-not (Test-Path "build")) {
    Write-Host "  ❌ Ошибка сборки!" -ForegroundColor Red
    Set-Location ..\..
    exit 1
}

Write-Host "  ✅ React собран" -ForegroundColor Green
Set-Location ..\..

# Шаг 2: Копирование в wwwroot
Write-Host ""
Write-Host "📋 Копирование в wwwroot..." -ForegroundColor Yellow
if (Test-Path "Backend\wwwroot\build") {
    Remove-Item -Path "Backend\wwwroot\build" -Recurse -Force
}
New-Item -ItemType Directory -Path "Backend\wwwroot\build" -Force | Out-Null
Copy-Item -Path "Backend\ClientApp\build\*" -Destination "Backend\wwwroot\build\" -Recurse -Force
Write-Host "  ✅ Скопировано в wwwroot" -ForegroundColor Green

# Шаг 3: Публикация .NET
Write-Host ""
Write-Host "🔨 Публикация .NET приложения..." -ForegroundColor Yellow
Set-Location Backend
dotnet publish -c Release -o ./publish --no-self-contained
Set-Location ..
Write-Host "  ✅ .NET опубликован" -ForegroundColor Green

Write-Host ""
Write-Host "✅ Проект пересобран!" -ForegroundColor Green

