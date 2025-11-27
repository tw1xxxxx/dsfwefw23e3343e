#!/bin/bash

# Скрипт для проверки конфигурации Nginx на наличие client_max_body_size
# Использование: sudo ./check-nginx-config.sh

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

CONFIG_FILE="/etc/nginx/sites-available/traktir-tbilisi.ru"

echo -e "${CYAN}🔍 Проверка конфигурации Nginx...${NC}"
echo ""

# Проверка существования файла
if [ ! -f "$CONFIG_FILE" ]; then
    echo -e "${RED}❌ Файл $CONFIG_FILE не найден!${NC}"
    exit 1
fi

# Проверка HTTP блока (порт 80)
echo -e "${YELLOW}📋 Проверка HTTP блока (порт 80)...${NC}"
HTTP_BLOCK=$(sed -n '/listen 80;/,/^}/p' "$CONFIG_FILE")
if echo "$HTTP_BLOCK" | grep -q "client_max_body_size"; then
    SIZE=$(echo "$HTTP_BLOCK" | grep "client_max_body_size" | head -1)
    echo -e "${GREEN}✅ Найдено в HTTP блоке: $SIZE${NC}"
else
    echo -e "${RED}❌ client_max_body_size НЕ найден в HTTP блоке!${NC}"
    echo -e "${YELLOW}   Это проблема!${NC}"
fi

# Проверка HTTPS блока (порт 443)
echo ""
echo -e "${YELLOW}📋 Проверка HTTPS блока (порт 443)...${NC}"
HTTPS_BLOCK=$(sed -n '/listen 443/,/^}/p' "$CONFIG_FILE")
if echo "$HTTPS_BLOCK" | grep -q "client_max_body_size"; then
    SIZE=$(echo "$HTTPS_BLOCK" | grep "client_max_body_size" | head -1)
    echo -e "${GREEN}✅ Найдено в HTTPS блоке: $SIZE${NC}"
else
    echo -e "${RED}❌ client_max_body_size НЕ найден в HTTPS блоке!${NC}"
    echo -e "${YELLOW}   Это проблема!${NC}"
fi

# Показать все вхождения client_max_body_size
echo ""
echo -e "${CYAN}📊 Все вхождения client_max_body_size:${NC}"
grep -n "client_max_body_size" "$CONFIG_FILE" || echo -e "${RED}   Не найдено!${NC}"

# Проверка активной конфигурации
echo ""
echo -e "${YELLOW}📋 Проверка активной конфигурации Nginx...${NC}"
if nginx -T 2>/dev/null | grep -A 5 "listen 80" | grep -q "client_max_body_size"; then
    echo -e "${GREEN}✅ client_max_body_size есть в активной HTTP конфигурации${NC}"
else
    echo -e "${RED}❌ client_max_body_size НЕТ в активной HTTP конфигурации!${NC}"
fi

if nginx -T 2>/dev/null | grep -A 5 "listen 443" | grep -q "client_max_body_size"; then
    echo -e "${GREEN}✅ client_max_body_size есть в активной HTTPS конфигурации${NC}"
else
    echo -e "${RED}❌ client_max_body_size НЕТ в активной HTTPS конфигурации!${NC}"
fi

echo ""
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"


