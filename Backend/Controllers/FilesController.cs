using Microsoft.AspNetCore.Mvc;
using System.Text;
using System.Text.Json;
using System.Linq;

namespace Backend.Controllers
{
    [ApiController]
    [Route("api/files")]
    public class FilesController : ControllerBase
    {
        private readonly IWebHostEnvironment _env;
        private readonly ILogger<FilesController> _logger;
        // Блокировки для предотвращения race condition при одновременных запросах
        private static readonly SemaphoreSlim _menuFileSemaphore = new SemaphoreSlim(1, 1);
        private static readonly SemaphoreSlim _photosFileSemaphore = new SemaphoreSlim(1, 1);
        
        public FilesController(IWebHostEnvironment env, ILogger<FilesController> logger)
        {
            _env = env;
            _logger = logger;
        }
        
        /// <summary>
        /// Сохраняет JSON файл в папку wwwroot
        /// </summary>
        /// <param name="filename">Имя файла (например: theme.json, menu.json)</param>
        /// <param name="data">Данные для сохранения (любой JSON объект)</param>
        /// <returns>Результат операции</returns>
        [HttpPost("{filename}")]
        [RequestSizeLimit(200 * 1024 * 1024)] // 200MB лимит для этого endpoint (для больших JSON с base64 изображениями)
        public async Task<IActionResult> SaveFile(string filename, [FromBody] object data)
        {
            _logger.LogInformation($"📥 FilesController: Получен запрос POST /api/files/{filename}");
            try
            {
                // Проверка безопасности имени файла
                if (string.IsNullOrEmpty(filename))
                {
                    return BadRequest(new { success = false, message = "Имя файла не может быть пустым" });
                }
                
                // Разрешаем только .json файлы
                if (!filename.EndsWith(".json", StringComparison.OrdinalIgnoreCase))
                {
                    return BadRequest(new { success = false, message = "Разрешены только файлы .json" });
                }
                
                // Проверка на попытку выхода за пределы директории (защита от path traversal)
                if (filename.Contains("..") || filename.Contains("/") || filename.Contains("\\"))
                {
                    return BadRequest(new { success = false, message = "Недопустимое имя файла" });
                }
                
                // Определяем путь для сохранения файлов
                // В development: Backend/ClientApp/public/
                // В production: wwwroot/ (для доступа через статические файлы)
                string publicPath = null;
                
                if (_env.IsDevelopment())
                {
                    // В development сохраняем в ClientApp/public
                    var clientAppPath = Path.Combine(_env.ContentRootPath, "ClientApp");
                    publicPath = Path.Combine(clientAppPath, "public");
                    
                    // Создаем папки, если их нет
                    if (!Directory.Exists(clientAppPath))
                    {
                        Directory.CreateDirectory(clientAppPath);
                    }
                    if (!Directory.Exists(publicPath))
                    {
                        Directory.CreateDirectory(publicPath);
                    }
                }
                else
                {
                    // В production сохраняем в wwwroot
                    publicPath = _env.WebRootPath;
                    if (string.IsNullOrEmpty(publicPath))
                    {
                        publicPath = Path.Combine(_env.ContentRootPath, "wwwroot");
                    }
                    
                    // Создаем папку, если её нет
                    if (!Directory.Exists(publicPath))
                    {
                        Directory.CreateDirectory(publicPath);
                    }
                }
                
                if (publicPath == null || !Directory.Exists(publicPath))
                {
                    return BadRequest(new { 
                        success = false, 
                        message = $"Не удалось создать папку для сохранения. Путь: {publicPath}" 
                    });
                }
                
                var filePath = Path.Combine(publicPath, filename);
                
                // Сериализуем данные с форматированием (красивый JSON)
                var options = new JsonSerializerOptions
                {
                    WriteIndented = true,
                    Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
                };
                
                var json = JsonSerializer.Serialize(data, options);
                
                // Сохраняем файл асинхронно
                await System.IO.File.WriteAllTextAsync(filePath, json, Encoding.UTF8);
                
                _logger.LogInformation($"Файл {filename} успешно сохранен в {filePath}");
                
                return Ok(new { 
                    success = true, 
                    message = $"Файл {filename} успешно сохранен",
                    path = filePath
                });
            }
            catch (JsonException ex)
            {
                _logger.LogError(ex, $"Ошибка сериализации JSON для файла {filename}");
                return BadRequest(new { 
                    success = false, 
                    message = $"Ошибка обработки данных: {ex.Message}" 
                });
            }
            catch (UnauthorizedAccessException ex)
            {
                _logger.LogError(ex, $"Нет прав доступа для сохранения файла {filename}");
                return StatusCode(403, new { 
                    success = false, 
                    message = "Нет прав доступа для сохранения файла" 
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Ошибка сохранения файла {filename}");
                return StatusCode(500, new { 
                    success = false, 
                    message = $"Ошибка сохранения файла: {ex.Message}" 
                });
            }
        }
        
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
                // Определяем путь для сохранения файлов (как в SaveFile)
                string publicPath = null;
                
                if (_env.IsDevelopment())
                {
                    var clientAppPath = Path.Combine(_env.ContentRootPath, "ClientApp");
                    publicPath = Path.Combine(clientAppPath, "public");
                    
                    if (!Directory.Exists(clientAppPath))
                    {
                        Directory.CreateDirectory(clientAppPath);
                    }
                    if (!Directory.Exists(publicPath))
                    {
                        Directory.CreateDirectory(publicPath);
                    }
                }
                else
                {
                    publicPath = _env.WebRootPath;
                    if (string.IsNullOrEmpty(publicPath))
                    {
                        publicPath = Path.Combine(_env.ContentRootPath, "wwwroot");
                    }
                    
                    if (!Directory.Exists(publicPath))
                    {
                        Directory.CreateDirectory(publicPath);
                    }
                }
                
                if (publicPath == null || !Directory.Exists(publicPath))
                {
                    return BadRequest(new { 
                        success = false, 
                        message = $"Не удалось создать папку для сохранения. Путь: {publicPath}" 
                    });
                }
                
                var photosFilePath = Path.Combine(publicPath, "photos.json");
                
                // Используем семафор для предотвращения race condition при одновременных запросах
                await _photosFileSemaphore.WaitAsync();
                try
                {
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
                    
                    _logger.LogInformation($"📋 FilesController: Загружено {photos.Count} фотографий из photos.json перед добавлением {photoId}");
                
                // Находим фото по ID и обновляем или добавляем
                bool found = false;
                for (int i = 0; i < photos.Count; i++)
                {
                    var photoObj = JsonSerializer.Serialize(photos[i]);
                    var photoEl = JsonSerializer.Deserialize<JsonElement>(photoObj);
                    if (photoEl.TryGetProperty("id", out var idProp))
                    {
                        // Поддерживаем как числовые, так и строковые ID
                        string existingId = idProp.ValueKind == JsonValueKind.Number 
                            ? idProp.GetInt64().ToString() 
                            : idProp.GetString() ?? "";
                        
                        if (existingId == photoId)
                        {
                            photos[i] = photoData;
                            found = true;
                                _logger.LogInformation($"🔄 FilesController: Фото {photoId} обновлено (было найдено в массиве)");
                            break;
                        }
                    }
                }
                
                if (!found)
                {
                    // Добавляем новое фото
                    photos.Add(photoData);
                        _logger.LogInformation($"➕ FilesController: Фото {photoId} добавлено как новое (всего фотографий: {photos.Count})");
                }
                
                // Сохраняем обновленный массив
                var options = new JsonSerializerOptions
                {
                    WriteIndented = true,
                    Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
                };
                
                var json = JsonSerializer.Serialize(photos, options);
                await System.IO.File.WriteAllTextAsync(photosFilePath, json, Encoding.UTF8);
                    
                    _logger.LogInformation($"💾 FilesController: photos.json сохранен, всего фотографий: {photos.Count}");
                }
                finally
                {
                    _photosFileSemaphore.Release();
                }
                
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
                // Определяем путь для сохранения файлов (как в SaveFile)
                string publicPath = null;
                
                if (_env.IsDevelopment())
                {
                    var clientAppPath = Path.Combine(_env.ContentRootPath, "ClientApp");
                    publicPath = Path.Combine(clientAppPath, "public");
                }
                else
                {
                    publicPath = _env.WebRootPath;
                    if (string.IsNullOrEmpty(publicPath))
                    {
                        publicPath = Path.Combine(_env.ContentRootPath, "wwwroot");
                    }
                }
                
                if (publicPath == null || !Directory.Exists(publicPath))
                {
                    return BadRequest(new { 
                        success = false, 
                        message = $"Папка не найдена. Путь: {publicPath}" 
                    });
                }
                
                var photosFilePath = Path.Combine(publicPath, "photos.json");
                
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
                        // Поддерживаем как числовые, так и строковые ID
                        string id = idProp.ValueKind == JsonValueKind.Number 
                            ? idProp.GetInt64().ToString() 
                            : idProp.GetString() ?? "";
                        
                        if (id != photoId)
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

        /// <summary>
        /// Обновляет одну позицию меню в массиве menu.json (для оптимизации - не отправляем весь массив)
        /// </summary>
        [HttpPatch("menu/{menuItemId}")]
        [RequestSizeLimit(50 * 1024 * 1024)] // 50MB для одной позиции меню
        public async Task<IActionResult> UpdateMenuItem(string menuItemId, [FromBody] object menuItemData)
        {
            var requestTime = DateTime.Now;
            _logger.LogInformation($"═══════════════════════════════════════════════════════════");
            _logger.LogInformation($"📥 FilesController: === НАЧАЛО ОБНОВЛЕНИЯ ПОЗИЦИИ МЕНЮ ===");
            _logger.LogInformation($"📥 FilesController: ID позиции: {menuItemId}");
            _logger.LogInformation($"📥 FilesController: Время запроса: {requestTime:yyyy-MM-dd HH:mm:ss.fff}");
            
            // Пытаемся извлечь название позиции из данных для логирования
            try
            {
                var itemJson = JsonSerializer.Serialize(menuItemData);
                var itemEl = JsonSerializer.Deserialize<JsonElement>(itemJson);
                if (itemEl.TryGetProperty("name", out var nameProp))
                {
                    string itemName = nameProp.GetString() ?? "неизвестно";
                    _logger.LogInformation($"📥 FilesController: Название позиции: {itemName}");
                }
            }
            catch
            {
                // Игнорируем ошибки извлечения имени
            }
            
            try
            {
                // Определяем путь для сохранения файлов (как в SaveFile)
                string publicPath = null;
                
                if (_env.IsDevelopment())
                {
                    var clientAppPath = Path.Combine(_env.ContentRootPath, "ClientApp");
                    publicPath = Path.Combine(clientAppPath, "public");
                    
                    if (!Directory.Exists(clientAppPath))
                    {
                        Directory.CreateDirectory(clientAppPath);
                    }
                    if (!Directory.Exists(publicPath))
                    {
                        Directory.CreateDirectory(publicPath);
                    }
                }
                else
                {
                    publicPath = _env.WebRootPath;
                    if (string.IsNullOrEmpty(publicPath))
                    {
                        publicPath = Path.Combine(_env.ContentRootPath, "wwwroot");
                    }
                    
                    if (!Directory.Exists(publicPath))
                    {
                        Directory.CreateDirectory(publicPath);
                    }
                }
                
                if (publicPath == null || !Directory.Exists(publicPath))
                {
                    return BadRequest(new { 
                        success = false, 
                        message = $"Не удалось создать папку для сохранения. Путь: {publicPath}" 
                    });
                }
                
                var menuFilePath = Path.Combine(publicPath, "menu.json");
                
                // Используем семафор для предотвращения race condition при одновременных запросах
                await _menuFileSemaphore.WaitAsync();
                try
                {
                // Загружаем существующий массив меню
                var menuItems = new List<object>();
                if (System.IO.File.Exists(menuFilePath))
                {
                    var existingJson = await System.IO.File.ReadAllTextAsync(menuFilePath, Encoding.UTF8);
                    if (!string.IsNullOrWhiteSpace(existingJson))
                    {
                        var existingMenu = JsonSerializer.Deserialize<JsonElement>(existingJson);
                        if (existingMenu.ValueKind == JsonValueKind.Array)
                        {
                            foreach (var item in existingMenu.EnumerateArray())
                            {
                                menuItems.Add(JsonSerializer.Deserialize<object>(item.GetRawText())!);
                            }
                        }
                    }
                }
                    
                    _logger.LogInformation($"📋 FilesController: Загружено {menuItems.Count} позиций из menu.json перед добавлением {menuItemId}");
                    _logger.LogInformation($"📋 FilesController: Путь к файлу: {menuFilePath}");
                
                // Находим позицию по ID и обновляем или добавляем
                bool found = false;
                    // Нормализуем входящий ID для сравнения (приводим к строке)
                    string normalizedMenuItemId = menuItemId?.ToString() ?? "";
                    
                    _logger.LogInformation($"🔍 FilesController: Ищем позицию с ID: '{normalizedMenuItemId}' (нормализованный)");
                    
                    // Логируем все существующие ID для отладки
                    var existingIds = new List<string>();
                for (int i = 0; i < menuItems.Count; i++)
                {
                    var itemObj = JsonSerializer.Serialize(menuItems[i]);
                    var itemEl = JsonSerializer.Deserialize<JsonElement>(itemObj);
                    if (itemEl.TryGetProperty("id", out var idProp))
                    {
                        // Поддерживаем как числовые, так и строковые ID
                        string existingId = idProp.ValueKind == JsonValueKind.Number 
                            ? idProp.GetInt64().ToString() 
                            : idProp.GetString() ?? "";
                            existingIds.Add(existingId);
                        
                            // Сравниваем нормализованные строки
                            if (existingId == normalizedMenuItemId)
                        {
                                _logger.LogWarning($"⚠️ FilesController: Позиция с ID '{menuItemId}' УЖЕ СУЩЕСТВУЕТ в меню (индекс: {i})");
                                _logger.LogWarning($"⚠️ FilesController: Обновляем существующую позицию вместо добавления новой");
                                _logger.LogWarning($"⚠️ FilesController: Это означает, что позиция будет ПЕРЕЗАПИСАНА, а не добавлена!");
                            menuItems[i] = menuItemData;
                            found = true;
                                _logger.LogInformation($"🔄 FilesController: Позиция {menuItemId} обновлена (была найдена в меню, индекс: {i})");
                            break;
                        }
                        }
                    }
                    
                    if (!found)
                    {
                        _logger.LogInformation($"🔍 FilesController: Позиция с ID '{menuItemId}' НЕ найдена в существующих позициях");
                        _logger.LogInformation($"🔍 FilesController: Существующие ID ({existingIds.Count}): {string.Join(", ", existingIds.Take(10))}{(existingIds.Count > 10 ? "..." : "")}");
                        
                        // ВАЖНО: Проверяем, не пытаемся ли мы добавить позицию с ID, который уже есть в массиве
                        // Это может произойти, если все позиции из Excel получили одинаковый ID
                        if (existingIds.Contains(normalizedMenuItemId))
                        {
                            _logger.LogError($"❌ FilesController: КРИТИЧЕСКАЯ ОШИБКА! Позиция с ID '{menuItemId}' найдена в списке existingIds, но не найдена в цикле поиска!");
                            _logger.LogError($"❌ FilesController: Это может означать проблему с сравнением ID или race condition");
                    }
                }
                
                if (!found)
                {
                    // Добавляем новую позицию
                    _logger.LogInformation($"➕ FilesController: === ДОБАВЛЯЕМ НОВУЮ ПОЗИЦИЮ ===");
                    _logger.LogInformation($"➕ FilesController: ID новой позиции: {menuItemId}");
                    _logger.LogInformation($"➕ FilesController: Текущее количество позиций в меню: {menuItems.Count}");
                        // ВАЖНО: Проверяем, что ID в теле запроса совпадает с ID в URL
                        try
                        {
                            var newItemObj = JsonSerializer.Serialize(menuItemData);
                            var newItemEl = JsonSerializer.Deserialize<JsonElement>(newItemObj);
                            if (newItemEl.TryGetProperty("id", out var newIdProp))
                            {
                                string newId = newIdProp.ValueKind == JsonValueKind.Number 
                                    ? newIdProp.GetInt64().ToString() 
                                    : newIdProp.GetString() ?? "";
                                
                                // Проверяем совпадение ID
                                if (newId != normalizedMenuItemId)
                                {
                                    _logger.LogWarning($"⚠️ FilesController: Несоответствие ID! ID в URL: {menuItemId}, ID в теле запроса: {newId}");
                                    // Исправляем ID в данных, чтобы он совпадал с URL
                                    var correctedItemObj = JsonSerializer.Serialize(menuItemData);
                                    var correctedItemEl = JsonSerializer.Deserialize<JsonElement>(correctedItemObj);
                                    var correctedDict = new Dictionary<string, object>();
                                    foreach (var prop in correctedItemEl.EnumerateObject())
                                    {
                                        if (prop.Name == "id")
                                        {
                                            // Заменяем ID на правильный из URL
                                            if (long.TryParse(normalizedMenuItemId, out long numericId))
                                            {
                                                correctedDict["id"] = numericId;
                                            }
                                            else
                                            {
                                                correctedDict["id"] = normalizedMenuItemId;
                                            }
                                        }
                                        else
                                        {
                                            correctedDict[prop.Name] = JsonSerializer.Deserialize<object>(prop.Value.GetRawText());
                                        }
                                    }
                                    menuItemData = correctedDict;
                                    _logger.LogInformation($"🔧 FilesController: ID исправлен на {normalizedMenuItemId}");
                                }
                                
                                _logger.LogInformation($"🆔 FilesController: ID новой позиции: {newId}, ID из URL: {menuItemId}");
                            }
                        }
                        catch (Exception ex)
                        {
                            _logger.LogWarning($"⚠️ FilesController: Не удалось извлечь ID из новой позиции: {ex.Message}");
                        }
                        
                    menuItems.Add(menuItemData);
                    _logger.LogInformation($"✅ FilesController: Позиция {menuItemId} добавлена как новая");
                    _logger.LogInformation($"✅ FilesController: Новое количество позиций в меню: {menuItems.Count}");
                }
                
                // Сохраняем обновленный массив
                var options = new JsonSerializerOptions
                {
                    WriteIndented = true,
                    Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
                };
                
                var json = JsonSerializer.Serialize(menuItems, options);
                await System.IO.File.WriteAllTextAsync(menuFilePath, json, Encoding.UTF8);
                
                    _logger.LogInformation($"💾 FilesController: menu.json сохранен на диск");
                    _logger.LogInformation($"💾 FilesController: Всего позиций в файле: {menuItems.Count}");
                    _logger.LogInformation($"💾 FilesController: Размер JSON: {json.Length} символов");
                }
                finally
                {
                    _menuFileSemaphore.Release();
                    _logger.LogInformation($"🔓 FilesController: Семафор освобожден");
                }
                
                var elapsed = (DateTime.Now - requestTime).TotalMilliseconds;
                _logger.LogInformation($"✅ FilesController: Позиция меню {menuItemId} успешно обработана за {elapsed:F2}ms");
                _logger.LogInformation($"═══════════════════════════════════════════════════════════");
                
                return Ok(new { 
                    success = true, 
                    message = $"Позиция меню {menuItemId} успешно обновлена"
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Ошибка обновления позиции меню {menuItemId}");
                return StatusCode(500, new { 
                    success = false, 
                    message = $"Ошибка обновления позиции меню: {ex.Message}" 
                });
            }
        }

        /// <summary>
        /// Пакетное добавление/обновление позиций меню (одна запись файла на все элементы)
        /// </summary>
        [HttpPost("menu/bulk")]
        [RequestSizeLimit(200 * 1024 * 1024)]
        public async Task<IActionResult> BulkUpdateMenu([FromBody] JsonElement menuItemsData)
        {
            _logger.LogInformation("📥 FilesController: === НАЧАЛО ПАКЕТНОГО ОБНОВЛЕНИЯ МЕНЮ ===");
            try
            {
                if (menuItemsData.ValueKind != JsonValueKind.Array)
                {
                    return BadRequest(new { success = false, message = "Данные должны быть массивом" });
                }

                var incomingItems = menuItemsData.EnumerateArray().ToList();
                if (incomingItems.Count == 0)
                {
                    return BadRequest(new { success = false, message = "Массив позиций пустой" });
                }

                string publicPath = null;

                if (_env.IsDevelopment())
                {
                    var clientAppPath = Path.Combine(_env.ContentRootPath, "ClientApp");
                    publicPath = Path.Combine(clientAppPath, "public");

                    if (!Directory.Exists(clientAppPath))
                    {
                        Directory.CreateDirectory(clientAppPath);
                    }
                    if (!Directory.Exists(publicPath))
                    {
                        Directory.CreateDirectory(publicPath);
                    }
                }
                else
                {
                    publicPath = _env.WebRootPath;
                    if (string.IsNullOrEmpty(publicPath))
                    {
                        publicPath = Path.Combine(_env.ContentRootPath, "wwwroot");
                    }

                    if (!Directory.Exists(publicPath))
                    {
                        Directory.CreateDirectory(publicPath);
                    }
                }

                if (publicPath == null || !Directory.Exists(publicPath))
                {
                    return BadRequest(new
                    {
                        success = false,
                        message = $"Не удалось создать папку для сохранения. Путь: {publicPath}"
                    });
                }

                var menuFilePath = Path.Combine(publicPath, "menu.json");

                await _menuFileSemaphore.WaitAsync();
                try
                {
                    var menuItems = new List<object>();
                    if (System.IO.File.Exists(menuFilePath))
                    {
                        var existingJson = await System.IO.File.ReadAllTextAsync(menuFilePath, Encoding.UTF8);
                        if (!string.IsNullOrWhiteSpace(existingJson))
                        {
                            var existingMenu = JsonSerializer.Deserialize<JsonElement>(existingJson);
                            if (existingMenu.ValueKind == JsonValueKind.Array)
                            {
                                foreach (var item in existingMenu.EnumerateArray())
                                {
                                    menuItems.Add(JsonSerializer.Deserialize<object>(item.GetRawText())!);
                                }
                            }
                        }
                    }

                    _logger.LogInformation($"📋 FilesController: Текущее количество позиций: {menuItems.Count}");

                    // Создаём быстрый поиск по существующим ID
                    var indexById = new Dictionary<string, int>();
                    for (int i = 0; i < menuItems.Count; i++)
                    {
                        var serialized = JsonSerializer.Serialize(menuItems[i]);
                        var element = JsonSerializer.Deserialize<JsonElement>(serialized);
                        if (element.TryGetProperty("id", out var idProp))
                        {
                            string existingId = idProp.ValueKind == JsonValueKind.Number
                                ? idProp.GetInt64().ToString()
                                : idProp.GetString() ?? "";
                            if (!indexById.ContainsKey(existingId))
                            {
                                indexById[existingId] = i;
                            }
                        }
                    }

                    int addedCount = 0;
                    int updatedCount = 0;
                    int processedCount = 0;
                    int skippedCount = 0;

                    foreach (var incoming in incomingItems)
                    {
                        if (!incoming.TryGetProperty("id", out var idProp))
                        {
                            skippedCount++;
                            continue;
                        }

                        string incomingId = idProp.ValueKind == JsonValueKind.Number
                            ? idProp.GetInt64().ToString()
                            : idProp.GetString() ?? "";

                        if (string.IsNullOrWhiteSpace(incomingId))
                        {
                            skippedCount++;
                            continue;
                        }

                        processedCount++;
                        var incomingObject = JsonSerializer.Deserialize<object>(incoming.GetRawText())!;

                        if (indexById.TryGetValue(incomingId, out var existingIndex))
                        {
                            menuItems[existingIndex] = incomingObject;
                            updatedCount++;
                        }
                        else
                        {
                            menuItems.Add(incomingObject);
                            indexById[incomingId] = menuItems.Count - 1;
                            addedCount++;
                        }
                    }

                    var options = new JsonSerializerOptions
                    {
                        WriteIndented = true,
                        Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
                    };

                    var json = JsonSerializer.Serialize(menuItems, options);
                    await System.IO.File.WriteAllTextAsync(menuFilePath, json, Encoding.UTF8);

                    _logger.LogInformation($"💾 FilesController: menu.json сохранен одним файлом. Всего позиций: {menuItems.Count}");
                    _logger.LogInformation($"📊 FilesController: Добавлено: {addedCount}, обновлено: {updatedCount}, пропущено: {skippedCount}");

                    return Ok(new
                    {
                        success = true,
                        addedCount,
                        updatedCount,
                        skippedCount,
                        totalProcessed = processedCount,
                        message = "Позиции меню успешно сохранены"
                    });
                }
                finally
                {
                    _menuFileSemaphore.Release();
                    _logger.LogInformation("🔓 FilesController: Семафор (bulk) освобожден");
                }
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Ошибка пакетного обновления меню");
                return StatusCode(500, new
                {
                    success = false,
                    message = $"Ошибка пакетного обновления меню: {ex.Message}"
                });
            }
        }

        /// <summary>
        /// Пакетное удаление позиций меню
        /// </summary>
        [HttpPost("menu/bulk-delete")]
        public async Task<IActionResult> BulkDeleteMenuItems([FromBody] List<string> menuItemIds)
        {
            _logger.LogInformation("🗑️ FilesController: === НАЧАЛО ПАКЕТНОГО УДАЛЕНИЯ ПОЗИЦИЙ ===");
            try
            {
                if (menuItemIds == null || menuItemIds.Count == 0)
                {
                    return BadRequest(new { success = false, message = "Список ID пуст" });
                }

                menuItemIds = menuItemIds
                    .Where(id => !string.IsNullOrWhiteSpace(id))
                    .Select(id => id.Trim())
                    .ToList();

                if (menuItemIds.Count == 0)
                {
                    return BadRequest(new { success = false, message = "Корректных ID не найдено" });
                }

                string publicPath = null;

                if (_env.IsDevelopment())
                {
                    var clientAppPath = Path.Combine(_env.ContentRootPath, "ClientApp");
                    publicPath = Path.Combine(clientAppPath, "public");

                    if (!Directory.Exists(clientAppPath))
                    {
                        Directory.CreateDirectory(clientAppPath);
                    }
                    if (!Directory.Exists(publicPath))
                    {
                        Directory.CreateDirectory(publicPath);
                    }
                }
                else
                {
                    publicPath = _env.WebRootPath;
                    if (string.IsNullOrEmpty(publicPath))
                    {
                        publicPath = Path.Combine(_env.ContentRootPath, "wwwroot");
                    }

                    if (!Directory.Exists(publicPath))
                    {
                        Directory.CreateDirectory(publicPath);
                    }
                }

                if (publicPath == null || !Directory.Exists(publicPath))
                {
                    return BadRequest(new
                    {
                        success = false,
                        message = $"Папка не найдена. Путь: {publicPath}"
                    });
                }

                var menuFilePath = Path.Combine(publicPath, "menu.json");

                await _menuFileSemaphore.WaitAsync();
                try
                {
                    if (!System.IO.File.Exists(menuFilePath))
                    {
                        return NotFound(new { success = false, message = "Файл menu.json не найден" });
                    }

                    var existingJson = await System.IO.File.ReadAllTextAsync(menuFilePath, Encoding.UTF8);
                    var existingMenu = JsonSerializer.Deserialize<JsonElement>(existingJson);

                    if (existingMenu.ValueKind != JsonValueKind.Array)
                    {
                        return BadRequest(new { success = false, message = "Неверный формат menu.json" });
                    }

                    var normalizedIds = new HashSet<string>(menuItemIds.Select(id => id), StringComparer.OrdinalIgnoreCase);

                    var menuItems = new List<object>();
                    int removedCount = 0;

                    foreach (var item in existingMenu.EnumerateArray())
                    {
                        var itemObj = JsonSerializer.Serialize(item);
                        var itemEl = JsonSerializer.Deserialize<JsonElement>(itemObj);
                        string id = "";
                        if (itemEl.TryGetProperty("id", out var idProp))
                        {
                            id = idProp.ValueKind == JsonValueKind.Number
                                ? idProp.GetInt64().ToString()
                                : idProp.GetString() ?? "";
                        }

                        if (!string.IsNullOrWhiteSpace(id) && normalizedIds.Contains(id))
                        {
                            removedCount++;
                            continue;
                        }

                        menuItems.Add(JsonSerializer.Deserialize<object>(item.GetRawText())!);
                    }

                    var options = new JsonSerializerOptions
                    {
                        WriteIndented = true,
                        Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
                    };

                    var json = JsonSerializer.Serialize(menuItems, options);
                    await System.IO.File.WriteAllTextAsync(menuFilePath, json, Encoding.UTF8);

                    _logger.LogInformation($"🗑️ FilesController: Пакетное удаление завершено. Удалено: {removedCount}, осталось: {menuItems.Count}");

                    return Ok(new
                    {
                        success = true,
                        removedCount,
                        remaining = menuItems.Count
                    });
                }
                finally
                {
                    _menuFileSemaphore.Release();
                }
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Ошибка пакетного удаления позиций меню");
                return StatusCode(500, new
                {
                    success = false,
                    message = $"Ошибка пакетного удаления позиций меню: {ex.Message}"
                });
            }
        }

        /// <summary>
        /// Удаляет одну позицию меню из массива menu.json
        /// </summary>
        [HttpDelete("menu/{menuItemId}")]
        public async Task<IActionResult> DeleteMenuItem(string menuItemId)
        {
            _logger.LogInformation($"🗑️ FilesController: Удаление позиции меню {menuItemId}");
            try
            {
                // Определяем путь для сохранения файлов (как в SaveFile)
                string publicPath = null;
                
                if (_env.IsDevelopment())
                {
                    var clientAppPath = Path.Combine(_env.ContentRootPath, "ClientApp");
                    publicPath = Path.Combine(clientAppPath, "public");
                }
                else
                {
                    publicPath = _env.WebRootPath;
                    if (string.IsNullOrEmpty(publicPath))
                    {
                        publicPath = Path.Combine(_env.ContentRootPath, "wwwroot");
                    }
                }
                
                if (publicPath == null || !Directory.Exists(publicPath))
                {
                    return BadRequest(new { 
                        success = false, 
                        message = $"Папка не найдена. Путь: {publicPath}" 
                    });
                }
                
                var menuFilePath = Path.Combine(publicPath, "menu.json");
                
                if (!System.IO.File.Exists(menuFilePath))
                {
                    return NotFound(new { success = false, message = "Файл menu.json не найден" });
                }
                
                // Загружаем существующий массив
                var existingJson = await System.IO.File.ReadAllTextAsync(menuFilePath, Encoding.UTF8);
                var existingMenu = JsonSerializer.Deserialize<JsonElement>(existingJson);
                
                if (existingMenu.ValueKind != JsonValueKind.Array)
                {
                    return BadRequest(new { success = false, message = "Неверный формат menu.json" });
                }
                
                // Фильтруем позиции с указанным ID
                var menuItems = new List<object>();
                foreach (var item in existingMenu.EnumerateArray())
                {
                    var itemObj = JsonSerializer.Serialize(item);
                    var itemEl = JsonSerializer.Deserialize<JsonElement>(itemObj);
                    if (itemEl.TryGetProperty("id", out var idProp))
                    {
                        // Поддерживаем как числовые, так и строковые ID
                        string id = idProp.ValueKind == JsonValueKind.Number 
                            ? idProp.GetInt64().ToString() 
                            : idProp.GetString() ?? "";
                        
                        if (id != menuItemId)
                        {
                            menuItems.Add(JsonSerializer.Deserialize<object>(item.GetRawText())!);
                        }
                    }
                }
                
                // Сохраняем обновленный массив
                var options = new JsonSerializerOptions
                {
                    WriteIndented = true,
                    Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
                };
                
                var json = JsonSerializer.Serialize(menuItems, options);
                await System.IO.File.WriteAllTextAsync(menuFilePath, json, Encoding.UTF8);
                
                _logger.LogInformation($"✅ Позиция меню {menuItemId} успешно удалена");
                
                return Ok(new { 
                    success = true, 
                    message = $"Позиция меню {menuItemId} успешно удалена"
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Ошибка удаления позиции меню {menuItemId}");
                return StatusCode(500, new { 
                    success = false, 
                    message = $"Ошибка удаления позиции меню: {ex.Message}" 
                });
            }
        }

        /// <summary>
        /// Получает список всех JSON файлов в wwwroot
        /// </summary>
        [HttpGet("list")]
        public IActionResult GetFilesList()
        {
            try
            {
                var wwwrootPath = _env.WebRootPath;
                if (string.IsNullOrEmpty(wwwrootPath) || !Directory.Exists(wwwrootPath))
                {
                    return Ok(new { success = true, files = new string[0] });
                }
                
                var files = Directory.GetFiles(wwwrootPath, "*.json")
                    .Select(f => Path.GetFileName(f))
                    .ToArray();
                
                return Ok(new { success = true, files });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Ошибка получения списка файлов");
                return StatusCode(500, new { 
                    success = false, 
                    message = $"Ошибка получения списка файлов: {ex.Message}" 
                });
            }
        }
    }
}

