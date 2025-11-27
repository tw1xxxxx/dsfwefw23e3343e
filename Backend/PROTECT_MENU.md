# 🛡️ Защита menu.json во время доработки проекта

## 📋 Варианты защиты

### 1. **Создать резервную копию (Рекомендуется)**

#### Автоматический скрипт для Windows (PowerShell):
```powershell
# backup-menu.ps1
$backupDir = ".\Backend\backups"
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$sourceDev = ".\Backend\ClientApp\public\menu.json"
$sourceProd = ".\Backend\wwwroot\menu.json"

New-Item -ItemType Directory -Force -Path $backupDir | Out-Null

if (Test-Path $sourceDev) {
    Copy-Item $sourceDev "$backupDir\menu_dev_$timestamp.json"
    Write-Host "✅ Резервная копия menu.json (dev) создана: $backupDir\menu_dev_$timestamp.json" -ForegroundColor Green
}

if (Test-Path $sourceProd) {
    Copy-Item $sourceProd "$backupDir\menu_prod_$timestamp.json"
    Write-Host "✅ Резервная копия menu.json (prod) создана: $backupDir\menu_prod_$timestamp.json" -ForegroundColor Green
}
```

#### Автоматический скрипт для Linux/Mac:
```bash
#!/bin/bash
# backup-menu.sh

BACKUP_DIR="./Backend/backups"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
SOURCE_DEV="./Backend/ClientApp/public/menu.json"
SOURCE_PROD="./Backend/wwwroot/menu.json"

mkdir -p "$BACKUP_DIR"

if [ -f "$SOURCE_DEV" ]; then
    cp "$SOURCE_DEV" "$BACKUP_DIR/menu_dev_$TIMESTAMP.json"
    echo "✅ Резервная копия menu.json (dev) создана: $BACKUP_DIR/menu_dev_$TIMESTAMP.json"
fi

if [ -f "$SOURCE_PROD" ]; then
    cp "$SOURCE_PROD" "$BACKUP_DIR/menu_prod_$TIMESTAMP.json"
    echo "✅ Резервная копия menu.json (prod) создана: $BACKUP_DIR/menu_prod_$TIMESTAMP.json"
fi
```

---

### 2. **Использовать Git для сохранения состояния**

```bash
# 1. Сохранить текущее состояние menu.json в отдельную ветку
git checkout -b menu-backup
git add Backend/ClientApp/public/menu.json Backend/wwwroot/menu.json
git commit -m "Backup: сохранение menu.json перед доработкой"

# 2. Вернуться на основную ветку
git checkout main  # или master

# 3. Теперь можно безопасно работать
# При необходимости восстановить:
# git checkout menu-backup -- Backend/ClientApp/public/menu.json
```

---

### 3. **Сделать файл только для чтения (Read-Only)**

#### Windows:
```powershell
# Установить только чтение
$file = ".\Backend\ClientApp\public\menu.json"
if (Test-Path $file) {
    (Get-Item $file).IsReadOnly = $true
    Write-Host "✅ Файл menu.json защищен от записи" -ForegroundColor Green
}

# Снять защиту (когда нужно будет редактировать)
# (Get-Item $file).IsReadOnly = $false
```

#### Linux/Mac:
```bash
# Установить только чтение
chmod 444 Backend/ClientApp/public/menu.json
chmod 444 Backend/wwwroot/menu.json

# Снять защиту (когда нужно будет редактировать)
# chmod 644 Backend/ClientApp/public/menu.json
```

---

### 4. **Использовать .gitignore для исключения из коммитов**

Создайте или обновите `.gitignore`:

```gitignore
# Защита menu.json от случайных коммитов
Backend/ClientApp/public/menu.json
Backend/wwwroot/menu.json

# Но сохраняем резервные копии
!Backend/backups/menu_*.json
```

**⚠️ Внимание**: Это защитит от случайных коммитов, но не от локальных изменений.

---

### 5. **Создать отдельную ветку для разработки**

```bash
# 1. Создать ветку для разработки
git checkout -b development

# 2. Временно исключить menu.json из изменений
git update-index --assume-unchanged Backend/ClientApp/public/menu.json
git update-index --assume-unchanged Backend/wwwroot/menu.json

# 3. Работать в ветке development
# menu.json не будет отслеживаться git

# 4. Вернуть отслеживание (когда нужно)
# git update-index --no-assume-unchanged Backend/ClientApp/public/menu.json
```

---

## 🚀 Быстрый старт (Рекомендуемый подход)

### Шаг 1: Создать резервную копию
```powershell
# Windows
.\Backend\backup-menu.ps1

# Linux/Mac
bash Backend/backup-menu.sh
```

### Шаг 2: Создать ветку для разработки
```bash
git checkout -b feature/development
git add Backend/backups/
git commit -m "Backup: сохранение menu.json"
```

### Шаг 3: Исключить menu.json из изменений
```bash
git update-index --assume-unchanged Backend/ClientApp/public/menu.json
git update-index --assume-unchanged Backend/wwwroot/menu.json
```

### Шаг 4: Работать спокойно! 🎉

---

## 🔄 Восстановление menu.json

### Из резервной копии:
```powershell
# Windows
Copy-Item ".\Backend\backups\menu_dev_20240101_120000.json" ".\Backend\ClientApp\public\menu.json"

# Linux/Mac
cp Backend/backups/menu_dev_20240101_120000.json Backend/ClientApp/public/menu.json
```

### Из Git:
```bash
# Восстановить из коммита
git checkout <commit-hash> -- Backend/ClientApp/public/menu.json

# Или из ветки backup
git checkout menu-backup -- Backend/ClientApp/public/menu.json
```

---

## 📝 Рекомендации

1. **Всегда создавайте резервную копию** перед началом доработки
2. **Используйте отдельную ветку** для разработки
3. **Исключайте menu.json из отслеживания** в ветке разработки
4. **Регулярно проверяйте** целостность menu.json
5. **Документируйте изменения** в menu.json отдельно

---

## ⚠️ Важные замечания

- `menu.json` содержит реальные данные меню ресторана
- Изменения могут повлиять на работу сайта
- Всегда тестируйте изменения на копии данных
- Не коммитьте menu.json в репозиторий, если он содержит реальные данные



