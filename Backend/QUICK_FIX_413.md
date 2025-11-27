# Быстрое исправление ошибки 413

## На сервере выполните:

### 1. Проверьте текущую конфигурацию:

```bash
sudo nginx -T | grep client_max_body_size
```

Если не показывает `client_max_body_size` в обоих блоках - проблема найдена.

### 2. Откройте конфигурацию:

```bash
sudo nano /etc/nginx/sites-available/traktir-tbilisi.ru
```

### 3. Найдите HTTP блок (с `listen 80;`) и добавьте ПОСЛЕ `server_name`:

```nginx
server {
    listen 80;
    server_name traktir-tbilisi.ru;
    
    # ДОБАВЬТЕ ЭТУ СТРОКУ:
    client_max_body_size 200M;
    
    return 404;
}
```

### 4. Найдите HTTPS блок (с `listen 443`) и убедитесь, что есть:

```nginx
server {
    listen 443 ssl;
    server_name traktir-tbilisi.ru;
    
    # УБЕДИТЕСЬ, ЧТО ЕСТЬ:
    client_max_body_size 200M;
    
    # ... остальное
}
```

### 5. Сохраните (Ctrl+O, Enter) и выйдите (Ctrl+X)

### 6. Проверьте и перезагрузите:

```bash
sudo nginx -t
sudo systemctl reload nginx
```

### 7. Проверьте результат:

```bash
sudo nginx -T | grep client_max_body_size
```

Должно показать `client_max_body_size 200M;` дважды (для HTTP и HTTPS).

## Если ошибка все еще возникает:

1. **Увеличьте до 500M:**
   ```nginx
   client_max_body_size 500M;
   ```

2. **Проверьте глобальную конфигурацию:**
   ```bash
   sudo nano /etc/nginx/nginx.conf
   ```
   Убедитесь, что в блоке `http { }` нет маленького лимита.

3. **Перезапустите backend:**
   ```bash
   sudo systemctl restart kestrel-deploy-guide.service
   ```

4. **Проверьте логи:**
   ```bash
   sudo tail -f /var/log/nginx/traktir-error.log
   ```


