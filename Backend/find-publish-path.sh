#!/bin/bash

# Скрипт для поиска папки publish и Backend.dll на сервере
# Использование: sudo ./find-publish-path.sh

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}🔍 Поиск папки publish и Backend.dll...${NC}"
echo ""

# Поиск Backend.dll
echo -e "${YELLOW}📁 Поиск Backend.dll...${NC}"
FOUND_FILES=$(find /home -name "Backend.dll" -type f 2>/dev/null)

if [ -z "$FOUND_FILES" ]; then
    echo -e "${RED}❌ Backend.dll не найден в /home${NC}"
    echo ""
    echo -e "${YELLOW}🔍 Поиск по всей системе (может занять время)...${NC}"
    FOUND_FILES=$(find / -name "Backend.dll" -type f 2>/dev/null | head -10)
fi

if [ -z "$FOUND_FILES" ]; then
    echo -e "${RED}❌ Backend.dll не найден на сервере!${NC}"
    echo ""
    echo -e "${YELLOW}📋 Что делать:${NC}"
    echo "   1. Загрузите папку publish на сервер"
    echo "   2. Путь должен быть: /home/ddddd23643623343252-/Backend/publish/"
    echo "   3. Или укажите другой путь, где находится publish"
    echo ""
    echo -e "${CYAN}📦 Структура папки publish должна быть:${NC}"
    echo "   publish/"
    echo "   ├── Backend.dll"
    echo "   ├── Backend.runtimeconfig.json"
    echo "   ├── appsettings.json"
    echo "   └── wwwroot/"
    echo "       └── build/"
    echo ""
    exit 1
else
    echo -e "${GREEN}✅ Найдены следующие файлы Backend.dll:${NC}"
    echo ""
    while IFS= read -r file; do
        if [ -n "$file" ]; then
            PUBLISH_DIR=$(dirname "$file")
            echo -e "${GREEN}   📄 $file${NC}"
            echo -e "${CYAN}      📁 Папка publish: $PUBLISH_DIR${NC}"
            
            # Проверка содержимого папки
            echo -e "${YELLOW}      📋 Содержимое папки:${NC}"
            ls -lh "$PUBLISH_DIR" | head -10 | sed 's/^/         /'
            echo ""
        fi
    done <<< "$FOUND_FILES"
fi

# Поиск папки Backend
echo ""
echo -e "${YELLOW}📁 Поиск папки Backend...${NC}"
BACKEND_DIRS=$(find /home -type d -name "Backend" 2>/dev/null | head -5)

if [ -n "$BACKEND_DIRS" ]; then
    echo -e "${GREEN}✅ Найдены папки Backend:${NC}"
    while IFS= read -r dir; do
        if [ -n "$dir" ]; then
            echo -e "${CYAN}   📁 $dir${NC}"
            if [ -d "$dir/publish" ]; then
                echo -e "${GREEN}      ✅ Папка publish существует${NC}"
                if [ -f "$dir/publish/Backend.dll" ]; then
                    echo -e "${GREEN}      ✅ Backend.dll найден${NC}"
                else
                    echo -e "${RED}      ❌ Backend.dll не найден${NC}"
                fi
            else
                echo -e "${YELLOW}      ⚠️  Папка publish не найдена${NC}"
            fi
            echo ""
        fi
    done <<< "$BACKEND_DIRS"
fi

# Проверка конкретного пути
echo ""
echo -e "${YELLOW}🔍 Проверка ожидаемого пути...${NC}"
EXPECTED_PATH="/home/ddddd23643623343252-/Backend/publish"
if [ -d "$EXPECTED_PATH" ]; then
    echo -e "${GREEN}✅ Папка существует: $EXPECTED_PATH${NC}"
    if [ -f "$EXPECTED_PATH/Backend.dll" ]; then
        echo -e "${GREEN}✅ Backend.dll найден${NC}"
        ls -lh "$EXPECTED_PATH/Backend.dll"
    else
        echo -e "${RED}❌ Backend.dll не найден в этой папке${NC}"
        echo -e "${YELLOW}   Содержимое папки:${NC}"
        ls -la "$EXPECTED_PATH" | head -10
    fi
else
    echo -e "${RED}❌ Папка не существует: $EXPECTED_PATH${NC}"
    
    # Проверка родительских папок
    PARENT_DIR="/home/ddddd23643623343252-"
    if [ -d "$PARENT_DIR" ]; then
        echo -e "${YELLOW}   Родительская папка существует${NC}"
        echo -e "${CYAN}   Содержимое:${NC}"
        ls -la "$PARENT_DIR" | head -10
    else
        echo -e "${RED}   Родительская папка тоже не существует${NC}"
    fi
fi

echo ""
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📋 Рекомендации:${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "Если Backend.dll найден выше, используйте этот путь в service файле."
echo -e "Если Backend.dll не найден, загрузите папку publish на сервер."
echo ""

