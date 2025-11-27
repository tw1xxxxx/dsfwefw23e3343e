# Проверка исправления ошибки 413

## Быстрая проверка на сервере:

```bash
# 1. Проверить все лимиты в активной конфигурации
sudo nginx -T | grep -i "client_max_body_size"

# Должно показать минимум 2 раза (для HTTP и HTTPS блоков)
# Идеально, если показывает 3 раза (включая глобальный в nginx.conf)
```

## Если лимиты не установлены:

### Вариант 1: Автоматическое исправление (рекомендуется)

```bash
cd /home/ddddd23643623343252-/Backend
chmod +x fix-413-all.sh
sudo ./fix-413-all.sh
```

Этот скрипт:
- ✅ Установит `client_max_body_size 500M` везде
- ✅ Обновит nginx.conf
- ✅ Обновит конфигурацию сайта
- ✅ Перезагрузит Nginx
- ✅ Перезапустит backend

### Вариант 2: Ручное исправление

#### 1. Проверьте глобальную конфигурацию:

```bash
sudo nano /etc/nginx/nginx.conf
```

В блоке `http { }` добавьте (если нет):
```nginx
http {
    client_max_body_size 500M;
    # ... остальное
}
```

#### 2. Обновите конфигурацию сайта:

```bash
sudo nano /etc/nginx/sites-available/traktir-tbilisi.ru
```

**В HTTP блоке:**
```nginx
server {
    listen 80;
    server_name traktir-tbilisi.ru;
    
    client_max_body_size 500M;
    client_body_buffer_size 128k;
    
    return 404;
}
```

**В HTTPS блоке:**
```nginx
server {
    listen 443 ssl;
    server_name traktir-tbilisi.ru;
    
    client_max_body_size 500M;
    client_body_buffer_size 128k;
    
    # ... остальное
}
```

#### 3. Сохраните и перезагрузите:

```bash
sudo nginx -t
sudo systemctl reload nginx
sudo systemctl restart kestrel-deploy-guide.service
```

## Проверка после исправления:

```bash
# 1. Проверить активную конфигурацию
sudo nginx -T | grep client_max_body_size

# 2. Проверить статус backend
sudo systemctl status kestrel-deploy-guide.service

# 3. Проверить порт
sudo netstat -tlnp | grep 5000

# 4. Проверить логи
sudo tail -f /var/log/nginx/traktir-error.log
```

## Если ошибка все еще возникает:

1. **Проверьте размер файла photos.json:**
   ```bash
   find /home -name "photos.json" -exec ls -lh {} \;
   ```

2. **Попробуйте увеличить до 1GB (временно для теста):**
   ```nginx
   client_max_body_size 1024M;
   ```

3. **Проверьте, что backend перезапущен с новыми лимитами:**
   ```bash
   # Убедитесь, что используется новая версия с лимитами 200MB
   sudo systemctl restart kestrel-deploy-guide.service
   ```

4. **Проверьте логи backend:**
   ```bash
   sudo journalctl -u kestrel-deploy-guide.service -f
   ```


