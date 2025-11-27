# Инструкция по настройке Nginx

## Конфигурация для traktir-tbilisi.ru

Файл `nginx-traktir.conf` содержит конфигурацию для домена `traktir-tbilisi.ru`.

### Основные настройки:

1. **Проксирование на порт 5000** - все запросы перенаправляются на ASP.NET Core приложение
2. **Увеличенный лимит загрузки** - `client_max_body_size 100M` для больших base64 изображений
3. **Кэширование статических файлов** - оптимизация загрузки CSS, JS, изображений
4. **Логирование** - отдельные логи для доступа и ошибок

## Установка конфигурации

### Автоматическая установка:

```bash
cd /home/ddddd23643623343252-
# Загрузите файл nginx-traktir.conf в эту папку
chmod +x update-nginx.sh
sudo ./update-nginx.sh
```

### Ручная установка:

```bash
# 1. Копировать конфигурацию
sudo cp nginx-traktir.conf /etc/nginx/sites-available/traktir-tbilisi

# 2. Создать символическую ссылку
sudo ln -s /etc/nginx/sites-available/traktir-tbilisi /etc/nginx/sites-enabled/traktir-tbilisi

# 3. Удалить дефолтную конфигурацию (опционально)
sudo rm /etc/nginx/sites-enabled/default

# 4. Проверить конфигурацию
sudo nginx -t

# 5. Перезагрузить Nginx
sudo systemctl reload nginx
```

## Проверка работы

```bash
# Проверить статус Nginx
sudo systemctl status nginx

# Проверить конфигурацию
sudo nginx -t

# Просмотр логов
sudo tail -f /var/log/nginx/traktir-access.log
sudo tail -f /var/log/nginx/traktir-error.log

# Проверить, что порт 5000 слушается
sudo netstat -tlnp | grep 5000
```

## Настройка HTTPS (SSL)

После настройки HTTP, установите SSL сертификат:

```bash
# Установить Certbot
sudo apt install -y certbot python3-certbot-nginx

# Получить SSL сертификат
sudo certbot --nginx -d traktir-tbilisi.ru -d www.traktir-tbilisi.ru

# Certbot автоматически обновит конфигурацию для HTTPS
```

## Изменение конфигурации

### Изменить домен:

Отредактируйте строку `server_name` в файле `nginx-traktir.conf`:

```nginx
server_name ваш-новый-домен.ru www.ваш-новый-домен.ru;
```

### Изменить порт приложения:

Если ваше приложение работает на другом порту (не 5000), измените:

```nginx
proxy_pass http://127.0.0.1:ВАШ_ПОРТ;
```

### Изменить лимит загрузки:

```nginx
client_max_body_size 200M;  # Увеличить до 200MB
```

## Решение проблем

### Ошибка 502 Bad Gateway

```bash
# Проверить, что приложение запущено
sudo systemctl status kestrel-deploy-guide.service

# Проверить порт
sudo netstat -tlnp | grep 5000

# Проверить логи Nginx
sudo tail -n 50 /var/log/nginx/traktir-error.log
```

### Ошибка 413 Request Entity Too Large

Убедитесь, что в конфигурации установлено:
```nginx
client_max_body_size 100M;
```

### Nginx не запускается

```bash
# Проверить конфигурацию
sudo nginx -t

# Просмотреть ошибки
sudo journalctl -u nginx -n 50
```

## Структура конфигурации

```
/etc/nginx/
├── sites-available/
│   └── traktir-tbilisi          # Конфигурация (создается скриптом)
└── sites-enabled/
    └── traktir-tbilisi -> ../sites-available/traktir-tbilisi  # Символическая ссылка
```

## Дополнительные настройки

### Ограничение доступа по IP (опционально):

```nginx
location /admin {
    allow 192.168.1.0/24;  # Разрешить только с этой подсети
    deny all;
    proxy_pass http://127.0.0.1:5000;
    # ... остальные настройки proxy
}
```

### Rate limiting (защита от DDoS):

```nginx
limit_req_zone $binary_remote_addr zone=api_limit:10m rate=10r/s;

location /api {
    limit_req zone=api_limit burst=20;
    proxy_pass http://127.0.0.1:5000;
    # ... остальные настройки proxy
}
```


