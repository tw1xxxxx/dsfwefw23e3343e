#!/bin/bash

# Полное исправление ошибки 413 - устанавливает client_max_body_size везде
# Использование: sudo ./fix-413-complete.sh

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

CONFIG_FILE="/etc/nginx/sites-available/traktir-tbilisi.ru"
BODY_SIZE="200M"  # Увеличиваем до 200M для надежности

echo -e "${CYAN}🔧 Полное исправление ошибки 413...${NC}"
echo -e "${YELLOW}   Устанавливаем client_max_body_size $BODY_SIZE${NC}"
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
BACKUP_FILE="${CONFIG_FILE}.backup.$(date +%Y%m%d_%H%M%S)"
echo -e "${YELLOW}📋 Создание резервной копии...${NC}"
cp "$CONFIG_FILE" "$BACKUP_FILE"
echo -e "${GREEN}✅ Резервная копия: $BACKUP_FILE${NC}"

# Создаем временный файл с исправлениями
TEMP_FILE=$(mktemp)

# Обрабатываем файл построчно
IN_HTTP_BLOCK=0
IN_HTTPS_BLOCK=0
HTTP_HAS_SIZE=0
HTTPS_HAS_SIZE=0

while IFS= read -r line; do
    # Определяем блоки
    if [[ "$line" =~ "listen 80" ]]; then
        IN_HTTP_BLOCK=1
        IN_HTTPS_BLOCK=0
        HTTP_HAS_SIZE=0
    fi
    
    if [[ "$line" =~ "listen 443" ]]; then
        IN_HTTPS_BLOCK=1
        IN_HTTP_BLOCK=0
        HTTPS_HAS_SIZE=0
    fi
    
    # Проверяем, есть ли уже client_max_body_size
    if [[ "$line" =~ "client_max_body_size" ]]; then
        if [ $IN_HTTP_BLOCK -eq 1 ]; then
            HTTP_HAS_SIZE=1
        fi
        if [ $IN_HTTPS_BLOCK -eq 1 ]; then
            HTTPS_HAS_SIZE=1
        fi
        # Заменяем на новое значение
        echo "    client_max_body_size $BODY_SIZE;" >> "$TEMP_FILE"
        continue
    fi
    
    # Добавляем client_max_body_size если его нет
    if [ $IN_HTTP_BLOCK -eq 1 ] && [ $HTTP_HAS_SIZE -eq 0 ]; then
        if [[ "$line" =~ "server_name" ]]; then
            echo "$line" >> "$TEMP_FILE"
            echo "" >> "$TEMP_FILE"
            echo "    # Максимальный размер загружаемых файлов" >> "$TEMP_FILE"
            echo "    client_max_body_size $BODY_SIZE;" >> "$TEMP_FILE"
            HTTP_HAS_SIZE=1
            continue
        fi
    fi
    
    if [ $IN_HTTPS_BLOCK -eq 1 ] && [ $HTTPS_HAS_SIZE -eq 0 ]; then
        if [[ "$line" =~ "server_name" ]]; then
            echo "$line" >> "$TEMP_FILE"
            echo "" >> "$TEMP_FILE"
            echo "    # Максимальный размер загружаемых файлов" >> "$TEMP_FILE"
            echo "    client_max_body_size $BODY_SIZE;" >> "$TEMP_FILE"
            HTTPS_HAS_SIZE=1
            continue
        fi
    fi
    
    # Сбрасываем флаги при закрытии блока
    if [[ "$line" =~ "^}" ]]; then
        IN_HTTP_BLOCK=0
        IN_HTTPS_BLOCK=0
    fi
    
    echo "$line" >> "$TEMP_FILE"
done < "$CONFIG_FILE"

# Заменяем оригинальный файл
mv "$TEMP_FILE" "$CONFIG_FILE"
chmod 644 "$CONFIG_FILE"

echo -e "${GREEN}✅ Конфигурация обновлена${NC}"

# Проверка конфигурации
echo ""
echo -e "${YELLOW}🔍 Проверка конфигурации...${NC}"
if nginx -t 2>&1 | grep -q "successful"; then
    echo -e "${GREEN}✅ Конфигурация валидна${NC}"
else
    echo -e "${RED}❌ Ошибка в конфигурации!${NC}"
    nginx -t
    echo -e "${YELLOW}⚠️  Восстанавливаем резервную копию...${NC}"
    cp "$BACKUP_FILE" "$CONFIG_FILE"
    exit 1
fi

# Перезагрузка Nginx
echo ""
echo -e "${YELLOW}🔄 Перезагрузка Nginx...${NC}"
systemctl reload nginx
echo -e "${GREEN}✅ Nginx перезагружен${NC}"

# Проверка результата
echo ""
echo -e "${CYAN}📊 Проверка результата:${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
grep -n "client_max_body_size" "$CONFIG_FILE" || echo -e "${RED}   Не найдено!${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"

echo ""
echo -e "${GREEN}✅ Готово! client_max_body_size установлен в $BODY_SIZE${NC}"
echo -e "${YELLOW}   Если ошибка сохраняется, проверьте также настройки в ASP.NET Core${NC}"
echo ""


