# Полное исправление ошибки 413 Request Entity Too Large

## Шаг 1: Проверка текущей конфигурации

```bash
cd /home/ddddd23643623343252-/Backend
chmod +x check-nginx-config.sh
sudo ./check-nginx-config.sh
```

Это покажет, где именно отсутствует `client_max_body_size`.

## Шаг 2: Полное исправление (рекомендуется)

```bash
chmod +x fix-413-complete.sh
sudo ./fix-413-complete.sh
```

Этот скрипт:
- ✅ Установит `client_max_body_size 200M` в оба блока (HTTP и HTTPS)
- ✅ Создаст резервную копию
- ✅ Проверит конфигурацию
- ✅ Перезагрузит Nginx

## Шаг 3: Ручное исправление (если скрипт не помог)

### Откройте конфигурацию:

```bash
sudo nano /etc/nginx/sites-available/traktir-tbilisi.ru
```

### Найдите HTTP блок и добавьте:

```nginx
server {
    if ($host = traktir-tbilisi.ru) {
        return 301 https://$host$request_uri;
    }

    listen 80;
    server_name traktir-tbilisi.ru;
    
    # ДОБАВЬТЕ ЭТИ СТРОКИ:
    client_max_body_size 200M;
    client_body_buffer_size 128k;
    
    return 404;
}
```

### Найдите HTTPS блок и убедитесь, что есть:

```nginx
server {
    listen 443 ssl http2;
    server_name traktir-tbilisi.ru;
    
    # УБЕДИТЕСЬ, ЧТО ЕСТЬ ЭТИ СТРОКИ:
    client_max_body_size 200M;
    client_body_buffer_size 128k;
    
    # ... остальная конфигурация
}
```

### Сохраните и перезагрузите:

```bash
sudo nginx -t
sudo systemctl reload nginx
```

## Шаг 4: Проверка глобальной конфигурации Nginx

Также проверьте основной конфиг:

```bash
sudo nano /etc/nginx/nginx.conf
```

Убедитесь, что в блоке `http { }` нет ограничений:

```nginx
http {
    # Если есть client_max_body_size здесь, убедитесь что он достаточно большой
    # или удалите, чтобы использовались значения из server блоков
    # client_max_body_size 200M;
    
    # ... остальная конфигурация
}
```

## Шаг 5: Увеличение лимитов в ASP.NET Core

Если ошибка все еще возникает, возможно нужно увеличить лимиты в backend.

Проверьте файл `Program.cs` в папке `publish` (если он там есть) или обновите исходный код:

```csharp
// Увеличить до 200MB
options.Limits.MaxRequestBodySize = 200 * 1024 * 1024; // 200MB
```

Затем пересоберите и перезагрузите приложение.

## Шаг 6: Проверка после исправления

```bash
# 1. Проверить активную конфигурацию
sudo nginx -T | grep client_max_body_size

# Должно показать client_max_body_size в обоих блоках

# 2. Проверить логи
sudo tail -f /var/log/nginx/traktir-error.log

# 3. Попробовать загрузить фото снова
```

## Если ошибка все еще возникает

### Вариант 1: Увеличить лимит до 500M

В обоих server блоках измените:
```nginx
client_max_body_size 500M;
```

### Вариант 2: Проверить размер файла

```bash
# Проверить размер photos.json на сервере
ls -lh /home/ddddd23643623343252-/publish/wwwroot/photos.json

# Если файл очень большой, возможно нужно оптимизировать изображения
```

### Вариант 3: Временное отключение лимита (НЕ рекомендуется для production)

```nginx
client_max_body_size 0;  # Без лимита (опасно!)
```

## Дополнительные настройки для больших файлов

Добавьте в оба server блока:

```nginx
client_max_body_size 200M;
client_body_buffer_size 128k;
client_body_timeout 60s;
proxy_request_buffering off;  # Отключить буферизацию для больших запросов
```

## Проверка всех мест с лимитами

```bash
# Nginx
sudo nginx -T | grep -i "max_body\|body_size"

# Проверить системные лимиты
ulimit -a | grep -i file

# Проверить размер файла photos.json
find /home -name "photos.json" -exec ls -lh {} \;
```


