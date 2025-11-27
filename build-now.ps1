# Быстрая сборка проекта
Write-Host "🚀 Сборка проекта..." -ForegroundColor Cyan
Write-Host ""

# Шаг 1: Установка зависимостей React
Write-Host "📦 Установка зависимостей React..." -ForegroundColor Yellow
Set-Location "Backend\ClientApp"
if (-not (Test-Path "node_modules")) {
    npm install
    if ($LASTEXITCODE -ne 0) {
        Write-Host "❌ Ошибка установки зависимостей!" -ForegroundColor Red
        Set-Location "..\.."
        exit 1
    }
}
Set-Location "..\.."

# Шаг 2: Сборка React
Write-Host ""
Write-Host "🔨 Сборка React приложения..." -ForegroundColor Yellow
Set-Location "Backend\ClientApp"
npm run build
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Ошибка сборки React!" -ForegroundColor Red
    Set-Location "..\.."
    exit 1
}
Set-Location "..\.."

# Шаг 3: Копирование в wwwroot
Write-Host ""
Write-Host "📁 Копирование в wwwroot..." -ForegroundColor Yellow
if (Test-Path "Backend\wwwroot\build") {
    Remove-Item -Path "Backend\wwwroot\build" -Recurse -Force
}
New-Item -ItemType Directory -Path "Backend\wwwroot\build" -Force | Out-Null
Copy-Item -Path "Backend\ClientApp\build\*" -Destination "Backend\wwwroot\build\" -Recurse -Force

# Шаг 4: Публикация .NET
Write-Host ""
Write-Host "🔨 Публикация .NET приложения..." -ForegroundColor Yellow
Set-Location "Backend"
dotnet publish -c Release -o ./publish --no-self-contained
Set-Location ".."

Write-Host ""
Write-Host "✅ Сборка завершена!" -ForegroundColor Green
Write-Host "   - React build: Backend\ClientApp\build" -ForegroundColor White
Write-Host "   - wwwroot build: Backend\wwwroot\build" -ForegroundColor White
Write-Host "   - Publish: Backend\publish" -ForegroundColor White

