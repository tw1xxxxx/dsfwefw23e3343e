# Инструкция по обновлению systemd service

## Что было изменено:

Service файл обновлен для использования папки `publish` вместо `bin/Release/net8.0`:
- `WorkingDirectory`: `/home/efwegewrgwekfqjn22/Backend/publish`
- `ExecStart`: `/home/efwegewrgwekfqjn22/Backend/publish/Backend.dll`

## Способ 1: Автоматическое обновление (рекомендуется)

### На сервере Ubuntu:

1. Загрузите обновленный файл `restaurant.service` на сервер
2. Загрузите скрипт `update-service.sh` на сервер
3. Выполните:

```bash
cd /path/to/Backend
chmod +x update-service.sh
sudo ./update-service.sh
```

Скрипт автоматически:
- ✅ Скопирует service файл в `/etc/systemd/system/`
- ✅ Перезагрузит systemd daemon
- ✅ Перезапустит service
- ✅ Перезагрузит nginx
- ✅ Покажет статус обоих сервисов

## Способ 2: Быстрое обновление

```bash
cd /path/to/Backend
chmod +x update-service-quick.sh
sudo ./update-service-quick.sh
```

## Способ 3: Ручное обновление

### Шаг 1: Копирование service файла

```bash
sudo cp /path/to/Backend/restaurant.service /etc/systemd/system/restaurant.service
sudo chmod 644 /etc/systemd/system/restaurant.service
```

### Шаг 2: Перезагрузка systemd daemon

```bash
sudo systemctl daemon-reload
```

### Шаг 3: Перезапуск service

```bash
sudo systemctl restart restaurant.service
```

### Шаг 4: Перезагрузка nginx

```bash
sudo systemctl reload nginx
```

## Проверка результата

### Проверка статуса service:

```bash
sudo systemctl status restaurant.service
```

Должно показать `active (running)`

### Проверка логов:

```bash
# Логи service
sudo journalctl -u restaurant.service -f

# Логи nginx
sudo tail -f /var/log/nginx/error.log
```

### Проверка работы приложения:

```bash
# Проверка, что порт слушается
sudo netstat -tlnp | grep 5000

# Или
sudo ss -tlnp | grep 5000
```

## Если что-то пошло не так

### Service не запускается:

```bash
# Просмотр подробных логов
sudo journalctl -u restaurant.service -n 50 --no-pager

# Проверка пути к DLL
ls -la /home/efwegewrgwekfqjn22/Backend/publish/Backend.dll

# Проверка прав доступа
ls -la /home/efwegewrgwekfqjn22/Backend/publish/
```

### Nginx возвращает 502:

```bash
# Проверка, что service запущен
sudo systemctl status restaurant.service

# Проверка порта
sudo netstat -tlnp | grep 5000
```

## Важно

⚠️ **Убедитесь, что:**
- Папка `publish` существует на сервере
- Файл `Backend.dll` находится в папке `publish`
- Пути в service файле соответствуют реальным путям на сервере
- Пользователь имеет права на чтение файлов в папке `publish`

