#!/bin/bash
# Скрипт для создания резервной копии menu.json
# Использование: bash Backend/backup-menu.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$SCRIPT_DIR/backups"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
SOURCE_DEV="$SCRIPT_DIR/ClientApp/public/menu.json"
SOURCE_PROD="$SCRIPT_DIR/wwwroot/menu.json"

echo "🔄 Создание резервной копии menu.json..."

# Создаем папку для бэкапов
mkdir -p "$BACKUP_DIR"

BACKUP_COUNT=0

# Копируем dev версию
if [ -f "$SOURCE_DEV" ]; then
    BACKUP_PATH="$BACKUP_DIR/menu_dev_$TIMESTAMP.json"
    cp "$SOURCE_DEV" "$BACKUP_PATH"
    echo "✅ Резервная копия menu.json (dev) создана:"
    echo "   $BACKUP_PATH"
    BACKUP_COUNT=$((BACKUP_COUNT + 1))
else
    echo "⚠️  Файл не найден: $SOURCE_DEV"
fi

# Копируем prod версию
if [ -f "$SOURCE_PROD" ]; then
    BACKUP_PATH="$BACKUP_DIR/menu_prod_$TIMESTAMP.json"
    cp "$SOURCE_PROD" "$BACKUP_PATH"
    echo "✅ Резервная копия menu.json (prod) создана:"
    echo "   $BACKUP_PATH"
    BACKUP_COUNT=$((BACKUP_COUNT + 1))
else
    echo "⚠️  Файл не найден: $SOURCE_PROD"
fi

if [ $BACKUP_COUNT -gt 0 ]; then
    echo ""
    echo "✅ Создано резервных копий: $BACKUP_COUNT"
    echo "📁 Папка с бэкапами: $BACKUP_DIR"
else
    echo ""
    echo "❌ Резервные копии не созданы. Проверьте пути к файлам."
    exit 1
fi



