#!/bin/bash

# Скрипт для исправления ошибки CHDIR в systemd service
# Использование: sudo ./fix-chdir-error.sh

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# Определяем имя service (может быть kestrel-deploy-guide.service или restaurant.service)
if systemctl list-units --type=service | grep -q "kestrel-deploy-guide.service"; then
    SERVICE_NAME="kestrel-deploy-guide.service"
elif systemctl list-units --type=service | grep -q "restaurant.service"; then
    SERVICE_NAME="restaurant.service"
else
    SERVICE_NAME="kestrel-deploy-guide.service"
fi
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}"

echo -e "${CYAN}🔧 Исправление ошибки CHDIR...${NC}"
echo ""

# Проверка прав
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}❌ Ошибка: Этот скрипт должен быть запущен с правами sudo${NC}"
    exit 1
fi

# Определение правильного пути
echo -e "${YELLOW}🔍 Поиск правильного пути к Backend.dll...${NC}"

# Возможные пути
POSSIBLE_PATHS=(
    "/home/ddddd23643623343252-/Backend/publish"
    "/home/efwegewrgwekfqjn22/Backend/publish"
    "$(pwd)/publish"
    "$(dirname $(pwd))/Backend/publish"
)

FOUND_PATH=""
for path in "${POSSIBLE_PATHS[@]}"; do
    if [ -f "$path/Backend.dll" ]; then
        FOUND_PATH="$path"
        echo -e "${GREEN}✅ Найден Backend.dll в: $path${NC}"
        break
    fi
done

if [ -z "$FOUND_PATH" ]; then
    echo -e "${RED}❌ Backend.dll не найден ни в одном из возможных путей!${NC}"
    echo -e "${YELLOW}   Ищем вручную...${NC}"
    find /home -name "Backend.dll" -type f 2>/dev/null | head -5
    echo ""
    read -p "Введите полный путь к папке publish: " FOUND_PATH
    if [ ! -f "$FOUND_PATH/Backend.dll" ]; then
        echo -e "${RED}❌ Файл не найден по указанному пути!${NC}"
        exit 1
    fi
fi

# Проверка существования папки
if [ ! -d "$FOUND_PATH" ]; then
    echo -e "${RED}❌ Папка $FOUND_PATH не существует!${NC}"
    exit 1
fi

# Проверка прав доступа
echo ""
echo -e "${YELLOW}🔐 Проверка прав доступа...${NC}"
if [ ! -r "$FOUND_PATH/Backend.dll" ]; then
    echo -e "${YELLOW}⚠️  Устанавливаем права доступа...${NC}"
    chmod -R 755 "$FOUND_PATH"
    echo -e "${GREEN}✅ Права установлены${NC}"
else
    echo -e "${GREEN}✅ Права доступа в порядке${NC}"
fi

# Обновление service файла
echo ""
echo -e "${YELLOW}📝 Обновление service файла...${NC}"

if [ ! -f "$SERVICE_FILE" ]; then
    echo -e "${RED}❌ Service файл не найден: $SERVICE_FILE${NC}"
    echo -e "${YELLOW}   Создаем новый service файл...${NC}"
    
    cat > "$SERVICE_FILE" << EOF
[Unit]
Description=Restaurant Website Backend
After=network.target

[Service]
Type=notify
WorkingDirectory=$FOUND_PATH
ExecStart=/usr/bin/dotnet $FOUND_PATH/Backend.dll
Restart=always
RestartSec=10
KillSignal=SIGINT
SyslogIdentifier=restaurant-backend
User=root
Environment=ASPNETCORE_ENVIRONMENT=Production
Environment=ASPNETCORE_URLS=http://localhost:5000

StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF
else
    # Обновляем существующий файл
    echo -e "${YELLOW}   Обновляем пути в существующем файле...${NC}"
    sed -i "s|WorkingDirectory=.*|WorkingDirectory=$FOUND_PATH|g" "$SERVICE_FILE"
    sed -i "s|ExecStart=.*|ExecStart=/usr/bin/dotnet $FOUND_PATH/Backend.dll|g" "$SERVICE_FILE"
fi

chmod 644 "$SERVICE_FILE"
echo -e "${GREEN}✅ Service файл обновлен${NC}"

# Показываем обновленный файл
echo ""
echo -e "${CYAN}📋 Обновленный service файл:${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
cat "$SERVICE_FILE" | grep -E "(WorkingDirectory|ExecStart)" | head -2
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"

# Перезагрузка systemd
echo ""
echo -e "${YELLOW}🔄 Перезагрузка systemd daemon...${NC}"
systemctl daemon-reload
echo -e "${GREEN}✅ Systemd daemon перезагружен${NC}"

# Перезапуск service
echo ""
echo -e "${YELLOW}🔄 Перезапуск service...${NC}"
systemctl restart "$SERVICE_NAME"
sleep 3

# Проверка статуса
echo ""
echo -e "${YELLOW}📊 Проверка статуса service...${NC}"
if systemctl is-active --quiet "$SERVICE_NAME"; then
    echo -e "${GREEN}✅ Service успешно запущен!${NC}"
else
    echo -e "${RED}❌ Service все еще не запущен${NC}"
    echo -e "${YELLOW}   Просмотр логов:${NC}"
    journalctl -u "$SERVICE_NAME" -n 30 --no-pager
    exit 1
fi

# Проверка порта
echo ""
echo -e "${YELLOW}🌐 Проверка порта 5000...${NC}"
sleep 2
if netstat -tlnp 2>/dev/null | grep -q ":5000 " || ss -tlnp 2>/dev/null | grep -q ":5000 "; then
    echo -e "${GREEN}✅ Порт 5000 слушается${NC}"
    netstat -tlnp 2>/dev/null | grep ":5000 " || ss -tlnp 2>/dev/null | grep ":5000 "
else
    echo -e "${YELLOW}⚠️  Порт 5000 еще не слушается (может потребоваться больше времени)${NC}"
fi

# Перезагрузка nginx
echo ""
echo -e "${YELLOW}🔄 Перезагрузка nginx...${NC}"
systemctl reload nginx
echo -e "${GREEN}✅ Nginx перезагружен${NC}"

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Ошибка CHDIR исправлена!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${CYAN}📋 Проверка статуса:${NC}"
systemctl status "$SERVICE_NAME" --no-pager -l | head -n 15
echo ""

