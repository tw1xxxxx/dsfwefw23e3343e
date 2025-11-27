#!/bin/bash

# Скрипт для обновления логики сохранения фотографий НАПРЯМУЮ НА СЕРВЕРЕ
# Использование: sudo ./UPDATE_PHOTO_LOGIC_SERVER.sh
# 
# ВАЖНО: Этот скрипт редактирует файлы на сервере напрямую
# Убедитесь, что у вас есть резервная копия!

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

PUBLISH_PATH="/home/ddddd23643623343252-/publish"
FILES_CONTROLLER="${PUBLISH_PATH}/Controllers/FilesController.cs"
WWWROOT_BUILD="${PUBLISH_PATH}/wwwroot/build"

echo -e "${CYAN}🔧 Обновление логики сохранения фотографий на сервере...${NC}"
echo -e "${YELLOW}⚠️  ВНИМАНИЕ: Будут изменены файлы на сервере!${NC}"
echo ""
read -p "Продолжить? (y/N): " confirm
if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
    echo "Отменено."
    exit 0
fi

# Проверка прав
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}❌ Ошибка: Запустите с sudo${NC}"
    exit 1
fi

# Создание резервной копии
BACKUP_DIR="${PUBLISH_PATH}/backup_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"
if [ -f "$FILES_CONTROLLER" ]; then
    cp "$FILES_CONTROLLER" "${BACKUP_DIR}/FilesController.cs.backup"
    echo -e "${GREEN}✅ Резервная копия создана: ${BACKUP_DIR}${NC}"
fi

# Проверка существования файлов
if [ ! -f "$FILES_CONTROLLER" ]; then
    echo -e "${RED}❌ Файл FilesController.cs не найден в $PUBLISH_PATH${NC}"
    exit 1
fi

echo ""
echo -e "${YELLOW}📝 Обновление FilesController.cs...${NC}"

# Проверяем, есть ли уже новые методы
if grep -q "UpdatePhoto" "$FILES_CONTROLLER"; then
    echo -e "${YELLOW}⚠️  Методы UpdatePhoto и DeletePhoto уже существуют${NC}"
    read -p "Перезаписать? (y/N): " overwrite
    if [ "$overwrite" != "y" ] && [ "$overwrite" != "Y" ]; then
        echo "Пропускаем обновление FilesController.cs"
    else
        # Удаляем старые методы перед добавлением новых
        sed -i '/\/\/\/ <summary>/,/^        }$/{
            /Обновляет одно фото в массиве/,/^        }$/d
            /Удаляет одно фото из массива/,/^        }$/d
        }' "$FILES_CONTROLLER"
    fi
fi

# Находим место для вставки (после метода SaveFile, перед GetFilesList)
INSERT_LINE=$(grep -n "GetFilesList" "$FILES_CONTROLLER" | head -1 | cut -d: -f1)

if [ -z "$INSERT_LINE" ]; then
    echo -e "${RED}❌ Не найдено место для вставки в FilesController.cs${NC}"
    exit 1
fi

# Создаем временный файл с новыми методами
TEMP_METHODS=$(mktemp)
cat > "$TEMP_METHODS" << 'ENDPATCH'
        
        /// <summary>
        /// Обновляет одно фото в массиве photos.json (для оптимизации - не отправляем весь массив)
        /// </summary>
        [HttpPatch("photos/{photoId}")]
        [RequestSizeLimit(50 * 1024 * 1024)] // 50MB для одного фото
        public async Task<IActionResult> UpdatePhoto(string photoId, [FromBody] object photoData)
        {
            _logger.LogInformation($"📥 FilesController: Обновление фото {photoId}");
            try
            {
                var wwwrootPath = _env.WebRootPath;
                if (string.IsNullOrEmpty(wwwrootPath))
                {
                    wwwrootPath = Path.Combine(_env.ContentRootPath, "wwwroot");
                }
                
                var photosFilePath = Path.Combine(wwwrootPath, "photos.json");
                
                // Загружаем существующий массив фотографий
                var photos = new List<object>();
                if (System.IO.File.Exists(photosFilePath))
                {
                    var existingJson = await System.IO.File.ReadAllTextAsync(photosFilePath, Encoding.UTF8);
                    if (!string.IsNullOrWhiteSpace(existingJson))
                    {
                        var existingPhotos = JsonSerializer.Deserialize<JsonElement>(existingJson);
                        if (existingPhotos.ValueKind == JsonValueKind.Array)
                        {
                            foreach (var item in existingPhotos.EnumerateArray())
                            {
                                photos.Add(JsonSerializer.Deserialize<object>(item.GetRawText())!);
                            }
                        }
                    }
                }
                
                // Находим фото по ID и обновляем или добавляем
                bool found = false;
                for (int i = 0; i < photos.Count; i++)
                {
                    var photoObj = JsonSerializer.Serialize(photos[i]);
                    var photoEl = JsonSerializer.Deserialize<JsonElement>(photoObj);
                    if (photoEl.TryGetProperty("id", out var idProp) && 
                        idProp.GetString() == photoId)
                    {
                        photos[i] = photoData;
                        found = true;
                        break;
                    }
                }
                
                if (!found)
                {
                    // Добавляем новое фото
                    photos.Add(photoData);
                }
                
                // Сохраняем обновленный массив
                var options = new JsonSerializerOptions
                {
                    WriteIndented = true,
                    Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
                };
                
                var json = JsonSerializer.Serialize(photos, options);
                await System.IO.File.WriteAllTextAsync(photosFilePath, json, Encoding.UTF8);
                
                _logger.LogInformation($"✅ Фото {photoId} успешно обновлено");
                
                return Ok(new { 
                    success = true, 
                    message = $"Фото {photoId} успешно обновлено"
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Ошибка обновления фото {photoId}");
                return StatusCode(500, new { 
                    success = false, 
                    message = $"Ошибка обновления фото: {ex.Message}" 
                });
            }
        }

        /// <summary>
        /// Удаляет одно фото из массива photos.json
        /// </summary>
        [HttpDelete("photos/{photoId}")]
        public async Task<IActionResult> DeletePhoto(string photoId)
        {
            _logger.LogInformation($"🗑️ FilesController: Удаление фото {photoId}");
            try
            {
                var wwwrootPath = _env.WebRootPath;
                if (string.IsNullOrEmpty(wwwrootPath))
                {
                    wwwrootPath = Path.Combine(_env.ContentRootPath, "wwwroot");
                }
                
                var photosFilePath = Path.Combine(wwwrootPath, "photos.json");
                
                if (!System.IO.File.Exists(photosFilePath))
                {
                    return NotFound(new { success = false, message = "Файл photos.json не найден" });
                }
                
                // Загружаем существующий массив
                var existingJson = await System.IO.File.ReadAllTextAsync(photosFilePath, Encoding.UTF8);
                var existingPhotos = JsonSerializer.Deserialize<JsonElement>(existingJson);
                
                if (existingPhotos.ValueKind != JsonValueKind.Array)
                {
                    return BadRequest(new { success = false, message = "Неверный формат photos.json" });
                }
                
                // Фильтруем фото с указанным ID
                var photos = new List<object>();
                foreach (var item in existingPhotos.EnumerateArray())
                {
                    var photoObj = JsonSerializer.Serialize(item);
                    var photoEl = JsonSerializer.Deserialize<JsonElement>(photoObj);
                    if (photoEl.TryGetProperty("id", out var idProp))
                    {
                        if (idProp.GetString() != photoId)
                        {
                            photos.Add(JsonSerializer.Deserialize<object>(item.GetRawText())!);
                        }
                    }
                }
                
                // Сохраняем обновленный массив
                var options = new JsonSerializerOptions
                {
                    WriteIndented = true,
                    Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
                };
                
                var json = JsonSerializer.Serialize(photos, options);
                await System.IO.File.WriteAllTextAsync(photosFilePath, json, Encoding.UTF8);
                
                _logger.LogInformation($"✅ Фото {photoId} успешно удалено");
                
                return Ok(new { 
                    success = true, 
                    message = $"Фото {photoId} успешно удалено"
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Ошибка удаления фото {photoId}");
                return StatusCode(500, new { 
                    success = false, 
                    message = $"Ошибка удаления фото: {ex.Message}" 
                });
            }
        }

ENDPATCH

# Вставляем новые методы перед GetFilesList
sed -i "${INSERT_LINE}r $TEMP_METHODS" "$FILES_CONTROLLER"
rm "$TEMP_METHODS"

echo -e "${GREEN}✅ FilesController.cs обновлен${NC}"

echo ""
echo -e "${YELLOW}📝 Обновление JavaScript файлов...${NC}"
echo -e "${YELLOW}   ⚠️  JavaScript файлы минифицированы в build${NC}"
echo -e "${YELLOW}   Нужно пересобрать проект локально и загрузить новую папку publish${NC}"

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Обновление завершено!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${CYAN}📋 Следующие шаги:${NC}"
echo -e "   1. Пересоберите проект локально: ${YELLOW}.\build-now.ps1${NC}"
echo -e "   2. Загрузите новую папку publish на сервер${NC}"
echo -e "   3. Перезапустите backend: ${YELLOW}sudo systemctl restart kestrel-deploy-guide.service${NC}"
echo ""


