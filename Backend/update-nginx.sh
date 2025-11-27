#!/bin/bash

# Скрипт для обновления конфигурации Nginx
# Использование: sudo ./update-nginx.sh

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

CONFIG_FILE="nginx-traktir.conf"
NGINX_SITES_AVAILABLE="/etc/nginx/sites-available/traktir-tbilisi"
NGINX_SITES_ENABLED="/etc/nginx/sites-enabled/traktir-tbilisi"

echo -e "${CYAN}🔄 Обновление конфигурации Nginx...${NC}"
echo ""

# Проверка прав
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}❌ Ошибка: Этот скрипт должен быть запущен с правами sudo${NC}"
    echo "   Использование: sudo ./update-nginx.sh"
    exit 1
fi

# Проверка наличия файла конфигурации
if [ ! -f "$CONFIG_FILE" ]; then
    echo -e "${RED}❌ Ошибка: Файл $CONFIG_FILE не найден!${NC}"
    exit 1
fi

# Копирование конфигурации
echo -e "${YELLOW}📋 Копирование конфигурации...${NC}"
cp "$CONFIG_FILE" "$NGINX_SITES_AVAILABLE"
chmod 644 "$NGINX_SITES_AVAILABLE"
echo -e "${GREEN}✅ Конфигурация скопирована в $NGINX_SITES_AVAILABLE${NC}"

# Создание символической ссылки
echo ""
echo -e "${YELLOW}🔗 Создание символической ссылки...${NC}"
if [ -L "$NGINX_SITES_ENABLED" ]; then
    echo -e "${YELLOW}   Символическая ссылка уже существует, обновляем...${NC}"
    rm "$NGINX_SITES_ENABLED"
fi
ln -s "$NGINX_SITES_AVAILABLE" "$NGINX_SITES_ENABLED"
echo -e "${GREEN}✅ Символическая ссылка создана${NC}"

# Проверка конфигурации
echo ""
echo -e "${YELLOW}🔍 Проверка конфигурации Nginx...${NC}"
if nginx -t 2>&1 | grep -q "successful"; then
    echo -e "${GREEN}✅ Конфигурация Nginx валидна${NC}"
else
    echo -e "${RED}❌ Ошибка в конфигурации Nginx!${NC}"
    nginx -t
    exit 1
fi

# Перезагрузка Nginx
echo ""
echo -e "${YELLOW}🔄 Перезагрузка Nginx...${NC}"
systemctl reload nginx
echo -e "${GREEN}✅ Nginx перезагружен${NC}"

# Проверка статуса
echo ""
echo -e "${YELLOW}📊 Проверка статуса Nginx...${NC}"
systemctl status nginx --no-pager -l | head -n 10

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Конфигурация Nginx обновлена успешно!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${CYAN}📋 Полезные команды:${NC}"
echo -e "   Просмотр логов доступа: ${YELLOW}sudo tail -f /var/log/nginx/traktir-access.log${NC}"
echo -e "   Просмотр логов ошибок: ${YELLOW}sudo tail -f /var/log/nginx/traktir-error.log${NC}"
echo -e "   Проверка конфигурации: ${YELLOW}sudo nginx -t${NC}"
echo -e "   Перезагрузка Nginx: ${YELLOW}sudo systemctl reload nginx${NC}"
echo ""


