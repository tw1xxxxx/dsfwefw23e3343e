#!/bin/bash

# Быстрое обновление service (без проверок и подробного вывода)
# Использование: sudo ./update-service-quick.sh

set -e

SERVICE_NAME="restaurant.service"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}"

# Копирование и перезагрузка
cp "./restaurant.service" "$SERVICE_FILE"
chmod 644 "$SERVICE_FILE"
systemctl daemon-reload
systemctl restart "$SERVICE_NAME"
systemctl reload nginx

echo "✅ Service и nginx обновлены"

