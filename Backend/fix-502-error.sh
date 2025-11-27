#!/bin/bash

# Скрипт для диагностики и исправления ошибки 502 Bad Gateway
# Использование: sudo ./fix-502-error.sh

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

SERVICE_NAME="restaurant.service"
PUBLISH_PATH="/home/efwegewrgwekfqjn22/Backend/publish"
DLL_PATH="$PUBLISH_PATH/Backend.dll"

echo -e "${CYAN}🔍 Диагностика ошибки 502 Bad Gateway...${NC}"
echo ""

# Проверка 1: Существование папки publish
echo -e "${YELLOW}📁 Проверка папки publish...${NC}"
if [ -d "$PUBLISH_PATH" ]; then
    echo -e "${GREEN}✅ Папка $PUBLISH_PATH существует${NC}"
else
    echo -e "${RED}❌ Папка $PUBLISH_PATH не найдена!${NC}"
    echo -e "${YELLOW}   Убедитесь, что вы загрузили папку publish на сервер${NC}"
    exit 1
fi

# Проверка 2: Существование Backend.dll
echo ""
echo -e "${YELLOW}📄 Проверка файла Backend.dll...${NC}"
if [ -f "$DLL_PATH" ]; then
    echo -e "${GREEN}✅ Файл Backend.dll найден${NC}"
    ls -lh "$DLL_PATH"
else
    echo -e "${RED}❌ Файл Backend.dll не найден в $PUBLISH_PATH${NC}"
    exit 1
fi

# Проверка 3: Права доступа
echo ""
echo -e "${YELLOW}🔐 Проверка прав доступа...${NC}"
if [ -r "$DLL_PATH" ]; then
    echo -e "${GREEN}✅ Файл доступен для чтения${NC}"
else
    echo -e "${YELLOW}⚠️  Устанавливаем права доступа...${NC}"
    chmod -R 755 "$PUBLISH_PATH"
    echo -e "${GREEN}✅ Права установлены${NC}"
fi

# Проверка 4: Статус service
echo ""
echo -e "${YELLOW}🔧 Проверка статуса service...${NC}"
if systemctl is-active --quiet "$SERVICE_NAME"; then
    echo -e "${GREEN}✅ Service запущен${NC}"
else
    echo -e "${RED}❌ Service не запущен!${NC}"
    echo -e "${YELLOW}   Пытаемся запустить...${NC}"
    systemctl start "$SERVICE_NAME"
    sleep 3
    if systemctl is-active --quiet "$SERVICE_NAME"; then
        echo -e "${GREEN}✅ Service запущен${NC}"
    else
        echo -e "${RED}❌ Не удалось запустить service${NC}"
        echo -e "${YELLOW}   Просмотр логов:${NC}"
        journalctl -u "$SERVICE_NAME" -n 20 --no-pager
        exit 1
    fi
fi

# Проверка 5: Порт 5000
echo ""
echo -e "${YELLOW}🌐 Проверка порта 5000...${NC}"
if netstat -tlnp 2>/dev/null | grep -q ":5000 " || ss -tlnp 2>/dev/null | grep -q ":5000 "; then
    echo -e "${GREEN}✅ Порт 5000 слушается${NC}"
    netstat -tlnp 2>/dev/null | grep ":5000 " || ss -tlnp 2>/dev/null | grep ":5000 "
else
    echo -e "${RED}❌ Порт 5000 не слушается!${NC}"
    echo -e "${YELLOW}   Приложение не запущено или не может привязаться к порту${NC}"
    echo -e "${YELLOW}   Просмотр логов:${NC}"
    journalctl -u "$SERVICE_NAME" -n 30 --no-pager
    exit 1
fi

# Проверка 6: Nginx конфигурация
echo ""
echo -e "${YELLOW}⚙️  Проверка Nginx конфигурации...${NC}"
if nginx -t 2>&1 | grep -q "successful"; then
    echo -e "${GREEN}✅ Конфигурация Nginx валидна${NC}"
else
    echo -e "${RED}❌ Ошибка в конфигурации Nginx!${NC}"
    nginx -t
    exit 1
fi

# Проверка 7: Тестовый запрос к приложению
echo ""
echo -e "${YELLOW}🧪 Тестовый запрос к приложению...${NC}"
if curl -s -o /dev/null -w "%{http_code}" http://localhost:5000/api/files/list | grep -q "200\|404"; then
    echo -e "${GREEN}✅ Приложение отвечает на запросы${NC}"
else
    echo -e "${YELLOW}⚠️  Приложение не отвечает или возвращает ошибку${NC}"
    echo -e "${YELLOW}   Попробуем перезапустить service...${NC}"
    systemctl restart "$SERVICE_NAME"
    sleep 3
fi

# Перезагрузка Nginx
echo ""
echo -e "${YELLOW}🔄 Перезагрузка Nginx...${NC}"
systemctl reload nginx
echo -e "${GREEN}✅ Nginx перезагружен${NC}"

# Финальная проверка
echo ""
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📊 Финальная проверка:${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
echo ""

systemctl status "$SERVICE_NAME" --no-pager -l | head -n 15

echo ""
echo -e "${GREEN}✅ Диагностика завершена${NC}"
echo ""
echo -e "${CYAN}📋 Если проблема сохраняется:${NC}"
echo -e "   1. Просмотр логов service: ${YELLOW}sudo journalctl -u ${SERVICE_NAME} -f${NC}"
echo -e "   2. Просмотр логов nginx: ${YELLOW}sudo tail -f /var/log/nginx/error.log${NC}"
echo -e "   3. Проверка пути в service: ${YELLOW}cat /etc/systemd/system/${SERVICE_NAME}${NC}"
echo ""

