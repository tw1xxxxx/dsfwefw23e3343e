#!/bin/bash

# Скрипт для обновления логики сохранения фотографий на сервере
# Теперь при сохранении одного фото отправляется только оно, а не весь массив
# Использование: sudo ./update-photo-save-logic.sh

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

PUBLISH_PATH="/home/ddddd23643623343252-/publish"
FILES_CONTROLLER="${PUBLISH_PATH}/Controllers/FilesController.cs"
ADMIN_JS="${PUBLISH_PATH}/wwwroot/build/static/js"
FILE_STORAGE_JS="${PUBLISH_PATH}/wwwroot/build/static/js"

echo -e "${CYAN}🔧 Обновление логики сохранения фотографий...${NC}"
echo ""

# Проверка прав
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}❌ Ошибка: Запустите с sudo${NC}"
    exit 1
fi

# Проверка существования файлов
if [ ! -f "$FILES_CONTROLLER" ]; then
    echo -e "${RED}❌ Файл FilesController.cs не найден в $PUBLISH_PATH${NC}"
    exit 1
fi

echo -e "${YELLOW}⚠️  ВНИМАНИЕ: Этот скрипт изменит файлы на сервере${NC}"
echo -e "${YELLOW}   Убедитесь, что у вас есть резервная копия!${NC}"
read -p "Продолжить? (y/N): " confirm
if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
    echo "Отменено."
    exit 0
fi

# Создание резервной копии
BACKUP_DIR="${PUBLISH_PATH}/backup_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"
cp "$FILES_CONTROLLER" "${BACKUP_DIR}/FilesController.cs.backup"
echo -e "${GREEN}✅ Резервная копия создана: ${BACKUP_DIR}${NC}"

echo ""
echo -e "${YELLOW}📝 Обновление FilesController.cs...${NC}"

# Добавляем новый метод для сохранения одного фото
# Ищем место после метода SaveFile
TEMP_FILE=$(mktemp)

# Копируем файл до метода SaveFile
sed -n '1,/\[HttpPost("{filename}")\]/{p}' "$FILES_CONTROLLER" > "$TEMP_FILE"

# Добавляем новый метод для сохранения одного фото
cat >> "$TEMP_FILE" << 'ENDPATCH'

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
                List<object> photos = new List<object>();
                if (System.IO.File.Exists(photosFilePath))
                {
                    var existingJson = await System.IO.File.ReadAllTextAsync(photosFilePath, Encoding.UTF8);
                    var existingPhotos = JsonSerializer.Deserialize<JsonElement>(existingJson);
                    if (existingPhotos.ValueKind == JsonValueKind.Array)
                    {
                        foreach (var item in existingPhotos.EnumerateArray())
                        {
                            photos.Add(JsonSerializer.Deserialize<object>(item.GetRawText()));
                        }
                    }
                }
                
                // Находим фото по ID и обновляем или добавляем
                var photoJson = JsonSerializer.Serialize(photoData);
                var photoElement = JsonSerializer.Deserialize<JsonElement>(photoJson);
                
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
                            photos.Add(JsonSerializer.Deserialize<object>(item.GetRawText()));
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

# Копируем остальную часть файла после метода SaveFile
# Находим конец метода SaveFile и копируем все после него
sed -n '/^        \/\/\/ <summary>/,${p}' "$FILES_CONTROLLER" | sed -n '/^        \/\/\/ Получает список/,${p}' >> "$TEMP_FILE"

# Заменяем оригинальный файл
mv "$TEMP_FILE" "$FILES_CONTROLLER"

echo -e "${GREEN}✅ FilesController.cs обновлен${NC}"

echo ""
echo -e "${YELLOW}📝 Обновление JavaScript файлов...${NC}"
echo -e "${YELLOW}   ⚠️  JavaScript файлы минифицированы, нужно пересобрать проект${NC}"
echo -e "${YELLOW}   Загрузите обновленные файлы Admin.js и fileStorage.js на сервер${NC}"

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Обновление завершено!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${CYAN}📋 Следующие шаги:${NC}"
echo -e "   1. Пересоберите проект локально с обновленными файлами${NC}"
echo -e "   2. Загрузите новую папку publish на сервер${NC}"
echo -e "   3. Перезапустите backend: ${YELLOW}sudo systemctl restart kestrel-deploy-guide.service${NC}"
echo ""


