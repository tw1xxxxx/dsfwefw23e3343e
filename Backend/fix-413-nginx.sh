#!/bin/bash

# Скрипт для исправления ошибки 413 в Nginx
# Использование: sudo ./fix-413-nginx.sh

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

CONFIG_FILE="/etc/nginx/sites-available/traktir-tbilisi.ru"

echo -e "${CYAN}🔧 Исправление ошибки 413 в Nginx...${NC}"
echo ""

# Проверка прав
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}❌ Ошибка: Запустите с sudo${NC}"
    exit 1
fi

# Проверка существования файла
if [ ! -f "$CONFIG_FILE" ]; then
    echo -e "${RED}❌ Файл $CONFIG_FILE не найден!${NC}"
    exit 1
fi

# Создание резервной копии
echo -e "${YELLOW}📋 Создание резервной копии...${NC}"
cp "$CONFIG_FILE" "${CONFIG_FILE}.backup.$(date +%Y%m%d_%H%M%S)"
echo -e "${GREEN}✅ Резервная копия создана${NC}"

# Проверка, есть ли client_max_body_size в HTTP блоке
if grep -A 10 "listen 80;" "$CONFIG_FILE" | grep -q "client_max_body_size"; then
    echo -e "${YELLOW}⚠️  client_max_body_size уже есть в HTTP блоке${NC}"
else
    echo -e "${YELLOW}📝 Добавление client_max_body_size в HTTP блок...${NC}"
    
    # Создаем временный файл
    TEMP_FILE=$(mktemp)
    
    # Копируем файл и добавляем client_max_body_size после listen 80;
    awk '
    /listen 80;/ {
        print
        getline
        if ($0 !~ /client_max_body_size/) {
            print "    client_max_body_size 100M;"
        }
        print
        next
    }
    { print }
    ' "$CONFIG_FILE" > "$TEMP_FILE"
    
    # Более простой способ - использовать sed
    # Добавляем client_max_body_size после server_name в HTTP блоке
    sed -i '/listen 80;/,/return 404/ {
        /server_name traktir-tbilisi.ru;/a\
    client_max_body_size 100M;
    }' "$CONFIG_FILE"
    
    echo -e "${GREEN}✅ client_max_body_size добавлен в HTTP блок${NC}"
fi

# Проверка, есть ли client_max_body_size в HTTPS блоке
if grep -A 5 "listen 443 ssl" "$CONFIG_FILE" | grep -q "client_max_body_size"; then
    echo -e "${GREEN}✅ client_max_body_size есть в HTTPS блоке${NC}"
else
    echo -e "${YELLOW}📝 Добавление client_max_body_size в HTTPS блок...${NC}"
    sed -i '/listen 443 ssl/,/location \// {
        /server_name traktir-tbilisi.ru;/a\
\
    # Максимальный размер загружаемых файлов\
    client_max_body_size 100M;
    }' "$CONFIG_FILE"
    echo -e "${GREEN}✅ client_max_body_size добавлен в HTTPS блок${NC}"
fi

# Проверка конфигурации
echo ""
echo -e "${YELLOW}🔍 Проверка конфигурации Nginx...${NC}"
if nginx -t 2>&1 | grep -q "successful"; then
    echo -e "${GREEN}✅ Конфигурация валидна${NC}"
else
    echo -e "${RED}❌ Ошибка в конфигурации!${NC}"
    nginx -t
    echo -e "${YELLOW}⚠️  Восстанавливаем резервную копию...${NC}"
    cp "${CONFIG_FILE}.backup."* "$CONFIG_FILE" 2>/dev/null || true
    exit 1
fi

# Перезагрузка Nginx
echo ""
echo -e "${YELLOW}🔄 Перезагрузка Nginx...${NC}"
systemctl reload nginx
echo -e "${GREEN}✅ Nginx перезагружен${NC}"

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Ошибка 413 исправлена!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${CYAN}📋 Проверка:${NC}"
echo -e "   Проверьте, что в обоих server блоках есть: ${YELLOW}client_max_body_size 100M;${NC}"
echo ""


