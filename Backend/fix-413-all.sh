#!/bin/bash

# Полное исправление ошибки 413 - проверяет и исправляет ВСЕ места
# Использование: sudo ./fix-413-all.sh

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

SITE_CONFIG="/etc/nginx/sites-available/traktir-tbilisi.ru"
NGINX_MAIN="/etc/nginx/nginx.conf"
BODY_SIZE="500M"  # Увеличиваем до 500M для надежности

echo -e "${CYAN}🔧 Полное исправление ошибки 413...${NC}"
echo -e "${YELLOW}   Устанавливаем client_max_body_size $BODY_SIZE везде${NC}"
echo ""

# Проверка прав
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}❌ Ошибка: Запустите с sudo${NC}"
    exit 1
fi

# Шаг 1: Проверка и исправление основного конфига nginx.conf
echo -e "${YELLOW}📋 Шаг 1: Проверка /etc/nginx/nginx.conf...${NC}"
if [ -f "$NGINX_MAIN" ]; then
    # Создаем резервную копию
    cp "$NGINX_MAIN" "${NGINX_MAIN}.backup.$(date +%Y%m%d_%H%M%S)"
    
    # Проверяем, есть ли client_max_body_size в http блоке
    if grep -q "client_max_body_size" "$NGINX_MAIN"; then
        # Заменяем существующее значение
        sed -i "s/client_max_body_size.*/client_max_body_size $BODY_SIZE;/g" "$NGINX_MAIN"
        echo -e "${GREEN}✅ Обновлен client_max_body_size в nginx.conf${NC}"
    else
        # Добавляем в http блок
        sed -i '/^http {/a\
    client_max_body_size '"$BODY_SIZE"';
' "$NGINX_MAIN"
        echo -e "${GREEN}✅ Добавлен client_max_body_size в nginx.conf${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  Файл $NGINX_MAIN не найден${NC}"
fi

# Шаг 2: Исправление конфигурации сайта
echo ""
echo -e "${YELLOW}📋 Шаг 2: Исправление конфигурации сайта...${NC}"
if [ ! -f "$SITE_CONFIG" ]; then
    echo -e "${RED}❌ Файл $SITE_CONFIG не найден!${NC}"
    exit 1
fi

# Создаем резервную копию
cp "$SITE_CONFIG" "${SITE_CONFIG}.backup.$(date +%Y%m%d_%H%M%S)"

# Создаем временный файл
TEMP_FILE=$(mktemp)

# Обрабатываем файл
IN_HTTP_BLOCK=0
IN_HTTPS_BLOCK=0
HTTP_ADDED=0
HTTPS_ADDED=0

while IFS= read -r line || [ -n "$line" ]; do
    # Определяем блоки
    if [[ "$line" =~ "listen 80" ]]; then
        IN_HTTP_BLOCK=1
        IN_HTTPS_BLOCK=0
        HTTP_ADDED=0
    fi
    
    if [[ "$line" =~ "listen 443" ]]; then
        IN_HTTPS_BLOCK=1
        IN_HTTP_BLOCK=0
        HTTPS_ADDED=0
    fi
    
    # Заменяем существующие client_max_body_size
    if [[ "$line" =~ "client_max_body_size" ]]; then
        echo "    client_max_body_size $BODY_SIZE;" >> "$TEMP_FILE"
        if [ $IN_HTTP_BLOCK -eq 1 ]; then
            HTTP_ADDED=1
        fi
        if [ $IN_HTTPS_BLOCK -eq 1 ]; then
            HTTPS_ADDED=1
        fi
        continue
    fi
    
    # Добавляем client_max_body_size если его нет
    if [ $IN_HTTP_BLOCK -eq 1 ] && [ $HTTP_ADDED -eq 0 ]; then
        if [[ "$line" =~ "server_name" ]]; then
            echo "$line" >> "$TEMP_FILE"
            echo "" >> "$TEMP_FILE"
            echo "    # Максимальный размер загружаемых файлов" >> "$TEMP_FILE"
            echo "    client_max_body_size $BODY_SIZE;" >> "$TEMP_FILE"
            echo "    client_body_buffer_size 128k;" >> "$TEMP_FILE"
            HTTP_ADDED=1
            continue
        fi
    fi
    
    if [ $IN_HTTPS_BLOCK -eq 1 ] && [ $HTTPS_ADDED -eq 0 ]; then
        if [[ "$line" =~ "server_name" ]]; then
            echo "$line" >> "$TEMP_FILE"
            echo "" >> "$TEMP_FILE"
            echo "    # Максимальный размер загружаемых файлов" >> "$TEMP_FILE"
            echo "    client_max_body_size $BODY_SIZE;" >> "$TEMP_FILE"
            echo "    client_body_buffer_size 128k;" >> "$TEMP_FILE"
            HTTPS_ADDED=1
            continue
        fi
    fi
    
    # Сбрасываем флаги при закрытии блока
    if [[ "$line" =~ "^}" ]]; then
        IN_HTTP_BLOCK=0
        IN_HTTPS_BLOCK=0
    fi
    
    echo "$line" >> "$TEMP_FILE"
done < "$SITE_CONFIG"

# Заменяем оригинальный файл
mv "$TEMP_FILE" "$SITE_CONFIG"
chmod 644 "$SITE_CONFIG"

echo -e "${GREEN}✅ Конфигурация сайта обновлена${NC}"

# Шаг 3: Проверка конфигурации
echo ""
echo -e "${YELLOW}🔍 Шаг 3: Проверка конфигурации...${NC}"
if nginx -t 2>&1 | grep -q "successful"; then
    echo -e "${GREEN}✅ Конфигурация валидна${NC}"
else
    echo -e "${RED}❌ Ошибка в конфигурации!${NC}"
    nginx -t
    exit 1
fi

# Шаг 4: Показываем все установленные лимиты
echo ""
echo -e "${CYAN}📊 Установленные лимиты:${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
nginx -T 2>/dev/null | grep -i "client_max_body_size" || echo -e "${RED}   Не найдено!${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"

# Шаг 5: Перезагрузка Nginx
echo ""
echo -e "${YELLOW}🔄 Шаг 4: Перезагрузка Nginx...${NC}"
systemctl reload nginx
echo -e "${GREEN}✅ Nginx перезагружен${NC}"

# Шаг 6: Перезапуск backend (чтобы применить новые лимиты)
echo ""
echo -e "${YELLOW}🔄 Шаг 5: Перезапуск backend...${NC}"
systemctl restart kestrel-deploy-guide.service
sleep 3
if systemctl is-active --quiet kestrel-deploy-guide.service; then
    echo -e "${GREEN}✅ Backend перезапущен${NC}"
else
    echo -e "${YELLOW}⚠️  Backend не запущен, проверьте логи${NC}"
    journalctl -u kestrel-deploy-guide.service -n 10 --no-pager
fi

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Исправление завершено!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${CYAN}📋 Проверка:${NC}"
echo -e "   1. Проверьте лимиты: ${YELLOW}sudo nginx -T | grep client_max_body_size${NC}"
echo -e "   2. Проверьте статус backend: ${YELLOW}sudo systemctl status kestrel-deploy-guide.service${NC}"
echo -e "   3. Попробуйте загрузить фото снова${NC}"
echo ""


