# Исправление ошибки 413 Request Entity Too Large в Nginx

## Проблема

Ошибка 413 возникает при загрузке больших файлов (например, base64 изображений в photos.json). Это означает, что Nginx отклоняет запрос из-за превышения лимита размера тела запроса.

## Причина

В вашей конфигурации `client_max_body_size 100M;` есть только в HTTPS блоке (порт 443), но отсутствует в HTTP блоке (порт 80). Когда запрос приходит через HTTP и редиректится на HTTPS, он может быть отклонен до редиректа.

## Решение

### Вариант 1: Автоматическое исправление

```bash
cd /home/ddddd23643623343252-/Backend
chmod +x fix-413-nginx.sh
sudo ./fix-413-nginx.sh
```

### Вариант 2: Ручное исправление

Откройте конфигурацию:

```bash
sudo nano /etc/nginx/sites-available/traktir-tbilisi.ru
```

**Добавьте `client_max_body_size 100M;` в HTTP блок:**

Найдите блок:
```nginx
server {
    if ($host = traktir-tbilisi.ru) {
        return 301 https://$host$request_uri;
    } # managed by Certbot

    listen 80;
    server_name traktir-tbilisi.ru;
    return 404; # managed by Certbot
}
```

Измените на:
```nginx
server {
    if ($host = traktir-tbilisi.ru) {
        return 301 https://$host$request_uri;
    } # managed by Certbot

    listen 80;
    server_name traktir-tbilisi.ru;
    
    # ВАЖНО: Добавьте эту строку!
    client_max_body_size 100M;
    
    return 404; # managed by Certbot
}
```

**Или используйте полный редирект:**

```nginx
server {
    listen 80;
    server_name traktir-tbilisi.ru www.traktir-tbilisi.ru;
    
    # ВАЖНО: client_max_body_size должен быть и здесь!
    client_max_body_size 100M;
    
    # Редирект на HTTPS
    return 301 https://$host$request_uri;
}
```

### После редактирования:

```bash
# 1. Проверить конфигурацию
sudo nginx -t

# 2. Перезагрузить Nginx
sudo systemctl reload nginx

# 3. Проверить статус
sudo systemctl status nginx
```

## Увеличение лимита (если 100M недостаточно)

Если ошибка 413 все еще возникает, увеличьте лимит:

```nginx
# В обоих server блоках измените:
client_max_body_size 200M;  # или больше
```

Также проверьте лимиты в ASP.NET Core (они уже настроены в Program.cs на 100MB).

## Проверка после исправления

```bash
# Проверить конфигурацию
sudo nginx -t

# Просмотреть активную конфигурацию
sudo nginx -T | grep client_max_body_size

# Должно показать client_max_body_size в обоих блоках
```

## Полная правильная конфигурация

См. файл `nginx-traktir-fixed.conf` для полной правильной конфигурации с исправлениями.

## Дополнительные настройки

Если проблема сохраняется, также проверьте:

1. **Лимиты в ASP.NET Core** (уже настроены в Program.cs):
   ```csharp
   options.Limits.MaxRequestBodySize = 100 * 1024 * 1024; // 100MB
   ```

2. **Лимиты в контроллере** (уже настроены в FilesController.cs):
   ```csharp
   [RequestSizeLimit(100 * 1024 * 1024)] // 100MB
   ```

3. **Проверьте логи Nginx:**
   ```bash
   sudo tail -f /var/log/nginx/traktir-error.log
   ```


