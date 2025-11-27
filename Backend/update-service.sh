#!/bin/bash

# Скрипт для обновления systemd service и перезагрузки демона и nginx
# Использование: sudo ./update-service.sh

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

SERVICE_NAME="restaurant.service"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}"
LOCAL_SERVICE_FILE="./restaurant.service"

echo -e "${CYAN}🔄 Обновление systemd service...${NC}"
echo ""

# Проверка прав
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}❌ Ошибка: Этот скрипт должен быть запущен с правами sudo${NC}"
    echo "   Использование: sudo ./update-service.sh"
    exit 1
fi

# Проверка наличия локального файла service
if [ ! -f "$LOCAL_SERVICE_FILE" ]; then
    echo -e "${RED}❌ Ошибка: Файл $LOCAL_SERVICE_FILE не найден!${NC}"
    exit 1
fi

# Копирование service файла
echo -e "${YELLOW}📋 Копирование service файла...${NC}"
cp "$LOCAL_SERVICE_FILE" "$SERVICE_FILE"
chmod 644 "$SERVICE_FILE"
echo -e "${GREEN}✅ Service файл обновлен${NC}"

# Перезагрузка systemd daemon
echo ""
echo -e "${YELLOW}🔄 Перезагрузка systemd daemon...${NC}"
systemctl daemon-reload
echo -e "${GREEN}✅ Systemd daemon перезагружен${NC}"

# Перезапуск service
echo ""
echo -e "${YELLOW}🔄 Перезапуск service...${NC}"
systemctl restart "$SERVICE_NAME"
echo -e "${GREEN}✅ Service перезапущен${NC}"

# Проверка статуса
echo ""
echo -e "${YELLOW}📊 Проверка статуса service...${NC}"
sleep 2
systemctl status "$SERVICE_NAME" --no-pager -l || true

# Перезагрузка nginx
echo ""
echo -e "${YELLOW}🔄 Перезагрузка nginx...${NC}"
if systemctl is-active --quiet nginx; then
    systemctl reload nginx
    echo -e "${GREEN}✅ Nginx перезагружен${NC}"
else
    echo -e "${YELLOW}⚠️  Nginx не запущен, запускаем...${NC}"
    systemctl start nginx
    echo -e "${GREEN}✅ Nginx запущен${NC}"
fi

# Проверка статуса nginx
echo ""
echo -e "${YELLOW}📊 Проверка статуса nginx...${NC}"
systemctl status nginx --no-pager -l || true

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Обновление завершено успешно!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${CYAN}📋 Полезные команды:${NC}"
echo -e "   Просмотр логов service: ${YELLOW}sudo journalctl -u ${SERVICE_NAME} -f${NC}"
echo -e "   Проверка статуса: ${YELLOW}sudo systemctl status ${SERVICE_NAME}${NC}"
echo -e "   Просмотр логов nginx: ${YELLOW}sudo tail -f /var/log/nginx/error.log${NC}"
echo ""

