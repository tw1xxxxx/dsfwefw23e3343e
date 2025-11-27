#!/bin/bash

# Быстрое обновление service с правильным путем
# Использование: sudo ./update-service-now.sh

set -e

SERVICE_NAME="kestrel-deploy-guide.service"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}"
LOCAL_SERVICE_FILE="./kestrel-deploy-guide.service"

echo "🔄 Обновление service файла..."

# Проверка прав
if [ "$EUID" -ne 0 ]; then 
    echo "❌ Ошибка: Запустите с sudo"
    exit 1
fi

# Проверка существования файла
if [ ! -f "$LOCAL_SERVICE_FILE" ]; then
    echo "❌ Файл $LOCAL_SERVICE_FILE не найден!"
    exit 1
fi

# Проверка существования Backend.dll
DLL_PATH="/home/ddddd23643623343252-/publish/Backend.dll"
if [ ! -f "$DLL_PATH" ]; then
    echo "⚠️  Внимание: $DLL_PATH не найден!"
    echo "   Проверьте путь перед обновлением service"
    read -p "Продолжить? (y/N): " confirm
    if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
        exit 1
    fi
fi

# Копирование service файла
cp "$LOCAL_SERVICE_FILE" "$SERVICE_FILE"
chmod 644 "$SERVICE_FILE"
echo "✅ Service файл обновлен"

# Перезагрузка systemd
echo "🔄 Перезагрузка systemd daemon..."
systemctl daemon-reload
echo "✅ Systemd daemon перезагружен"

# Перезапуск service
echo "🔄 Перезапуск service..."
systemctl restart "$SERVICE_NAME"
sleep 3

# Проверка статуса
echo ""
echo "📊 Статус service:"
systemctl status "$SERVICE_NAME" --no-pager -l | head -n 15

# Перезагрузка nginx
echo ""
echo "🔄 Перезагрузка nginx..."
systemctl reload nginx
echo "✅ Nginx перезагружен"

echo ""
echo "✅ Готово! Проверьте статус: sudo systemctl status $SERVICE_NAME"

