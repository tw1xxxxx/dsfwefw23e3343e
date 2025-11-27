# Исправление ошибки CHDIR в systemd service

## Проблема

Ошибка `status=200/CHDIR` означает, что systemd service не может изменить рабочую директорию (CHDIR = Change Directory).

**Причины:**
1. Указанная папка не существует
2. Неправильный путь в service файле
3. Нет прав доступа к папке
4. Папка находится на несуществующем диске/разделе

## Быстрое решение

### Автоматическое исправление:

```bash
cd /home/ddddd23643623343252-/Backend
# или в папку, где находится ваш проект
chmod +x fix-chdir-error.sh
sudo ./fix-chdir-error.sh
```

Скрипт автоматически:
- ✅ Найдет правильный путь к `Backend.dll`
- ✅ Проверит права доступа
- ✅ Обновит service файл
- ✅ Перезагрузит systemd
- ✅ Перезапустит service

## Ручное исправление

### Шаг 1: Найти правильный путь

```bash
# Найти Backend.dll
find /home -name "Backend.dll" -type f 2>/dev/null

# Или проверить возможные пути
ls -la /home/ddddd23643623343252-/Backend/publish/Backend.dll
ls -la /home/efwegewrgwekfqjn22/Backend/publish/Backend.dll
```

### Шаг 2: Проверить права доступа

```bash
# Установить права, если нужно
sudo chmod -R 755 /path/to/Backend/publish
```

### Шаг 3: Обновить service файл

```bash
# Отредактировать service файл
sudo nano /etc/systemd/system/kestrel-deploy-guide.service
```

Изменить строки:
```ini
WorkingDirectory=/правильный/путь/к/publish
ExecStart=/usr/bin/dotnet /правильный/путь/к/publish/Backend.dll
```

### Шаг 4: Перезагрузить и перезапустить

```bash
# Перезагрузить systemd
sudo systemctl daemon-reload

# Перезапустить service
sudo systemctl restart kestrel-deploy-guide.service

# Проверить статус
sudo systemctl status kestrel-deploy-guide.service
```

## Проверка после исправления

```bash
# 1. Статус service (должен быть active)
sudo systemctl status kestrel-deploy-guide.service

# 2. Порт 5000 (должен слушаться)
sudo netstat -tlnp | grep 5000

# 3. Логи (не должно быть ошибок CHDIR)
sudo journalctl -u kestrel-deploy-guide.service -n 50

# 4. Тестовый запрос
curl http://localhost:5000/api/files/list
```

## Важные моменты

1. **Путь должен быть абсолютным** (начинаться с `/`)
2. **Папка должна существовать** до запуска service
3. **Права доступа** должны позволять чтение файлов
4. **После изменения service файла** обязательно выполните `systemctl daemon-reload`

## Если проблема сохраняется

### Проверка 1: Существует ли папка

```bash
ls -la /home/ddddd23643623343252-/Backend/publish/
```

Если папки нет, загрузите папку `publish` на сервер.

### Проверка 2: Правильность пути

```bash
# Показать текущий WorkingDirectory в service
cat /etc/systemd/system/kestrel-deploy-guide.service | grep WorkingDirectory

# Проверить, существует ли этот путь
test -d "$(cat /etc/systemd/system/kestrel-deploy-guide.service | grep WorkingDirectory | cut -d= -f2)" && echo "OK" || echo "NOT FOUND"
```

### Проверка 3: Права доступа

```bash
# Проверить права
ls -la /path/to/publish/

# Установить права, если нужно
sudo chmod -R 755 /path/to/publish/
sudo chown -R root:root /path/to/publish/
```

### Проверка 4: Логи

```bash
# Подробные логи
sudo journalctl -u kestrel-deploy-guide.service -f

# Последние 100 строк
sudo journalctl -u kestrel-deploy-guide.service -n 100 --no-pager
```

## Пример правильного service файла

```ini
[Unit]
Description=Restaurant Website Backend
After=network.target

[Service]
Type=notify
WorkingDirectory=/home/ddddd23643623343252-/Backend/publish
ExecStart=/usr/bin/dotnet /home/ddddd23643623343252-/Backend/publish/Backend.dll
Restart=always
RestartSec=10
KillSignal=SIGINT
SyslogIdentifier=restaurant-backend
User=root
Environment=ASPNETCORE_ENVIRONMENT=Production
Environment=ASPNETCORE_URLS=http://localhost:5000

StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
```

**Важно:** Замените `/home/ddddd23643623343252-/Backend/publish` на реальный путь на вашем сервере!

