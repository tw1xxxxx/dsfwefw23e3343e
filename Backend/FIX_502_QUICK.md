# Быстрое исправление ошибки 502 Bad Gateway

## Причина ошибки

502 Bad Gateway означает, что Nginx не может подключиться к backend приложению на порту 5000.

## Быстрое решение

### Шаг 1: Проверка и запуск service

```bash
# Проверить статус
sudo systemctl status restaurant.service

# Если не запущен, запустить
sudo systemctl start restaurant.service

# Если запущен, но не работает, перезапустить
sudo systemctl restart restaurant.service
```

### Шаг 2: Проверка порта 5000

```bash
# Проверить, слушается ли порт
sudo netstat -tlnp | grep 5000
# или
sudo ss -tlnp | grep 5000
```

Если порт не слушается, проблема в приложении.

### Шаг 3: Просмотр логов

```bash
# Логи service
sudo journalctl -u restaurant.service -n 50 --no-pager

# Логи nginx
sudo tail -n 50 /var/log/nginx/error.log
```

### Шаг 4: Автоматическая диагностика

```bash
cd /home/efwegewrgwekfqjn22/Backend
chmod +x fix-502-error.sh
sudo ./fix-502-error.sh
```

## Частые проблемы и решения

### Проблема 1: Service не запускается

**Причина:** Неправильный путь к DLL или отсутствие файла

**Решение:**
```bash
# Проверить путь в service файле
cat /etc/systemd/system/restaurant.service | grep ExecStart

# Проверить, существует ли файл
ls -la /home/efwegewrgwekfqjn22/Backend/publish/Backend.dll

# Если файла нет, загрузите папку publish на сервер
```

### Проблема 2: Порт уже занят

**Причина:** Другое приложение использует порт 5000

**Решение:**
```bash
# Найти процесс, использующий порт
sudo lsof -i :5000
# или
sudo netstat -tlnp | grep 5000

# Остановить процесс или изменить порт в appsettings.json
```

### Проблема 3: Недостаточно прав

**Причина:** Пользователь не имеет прав на чтение файлов

**Решение:**
```bash
# Установить права
sudo chmod -R 755 /home/efwegewrgwekfqjn22/Backend/publish
sudo chown -R root:root /home/efwegewrgwekfqjn22/Backend/publish
```

### Проблема 4: .NET Runtime не установлен

**Причина:** Отсутствует .NET 8.0 Runtime

**Решение:**
```bash
# Проверить версию
dotnet --version

# Если не установлен, установить:
wget https://dot.net/v1/dotnet-install.sh
chmod +x dotnet-install.sh
./dotnet-install.sh --channel 8.0 --runtime aspnetcore
```

### Проблема 5: Неправильный путь в service файле

**Причина:** Пути в service файле не соответствуют реальным путям на сервере

**Решение:**
```bash
# Проверить текущий путь
cat /etc/systemd/system/restaurant.service

# Обновить service файл (см. UPDATE_SERVICE.md)
sudo cp /path/to/restaurant.service /etc/systemd/system/restaurant.service
sudo systemctl daemon-reload
sudo systemctl restart restaurant.service
```

## Проверка после исправления

```bash
# 1. Проверить статус service
sudo systemctl status restaurant.service

# 2. Проверить порт
sudo netstat -tlnp | grep 5000

# 3. Тестовый запрос
curl http://localhost:5000/api/files/list

# 4. Проверить сайт в браузере
```

## Если ничего не помогает

1. **Полная перезагрузка:**
   ```bash
   sudo systemctl stop restaurant.service
   sudo systemctl start restaurant.service
   sudo systemctl reload nginx
   ```

2. **Проверка всех компонентов:**
   ```bash
   # .NET Runtime
   dotnet --version
   
   # Service файл
   cat /etc/systemd/system/restaurant.service
   
   # Файлы приложения
   ls -la /home/efwegewrgwekfqjn22/Backend/publish/
   
   # Nginx конфигурация
   sudo nginx -t
   ```

3. **Просмотр всех логов:**
   ```bash
   # Логи service
   sudo journalctl -u restaurant.service -f
   
   # Логи nginx
   sudo tail -f /var/log/nginx/error.log
   sudo tail -f /var/log/nginx/access.log
   ```

