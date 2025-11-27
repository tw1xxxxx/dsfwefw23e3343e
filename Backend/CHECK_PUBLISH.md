# Проверка наличия папки publish на сервере

## Проблема

Ошибка `No such file or directory` означает, что папка `publish` или файл `Backend.dll` не существует по указанному пути.

## Быстрая проверка

### 1. Найти Backend.dll на сервере:

```bash
find /home -name "Backend.dll" -type f 2>/dev/null
```

### 2. Проверить ожидаемый путь:

```bash
ls -la /home/ddddd23643623343252-/Backend/publish/Backend.dll
```

### 3. Проверить структуру папок:

```bash
# Проверить пользователя
ls -la /home/ddddd23643623343252-/

# Проверить папку Backend
ls -la /home/ddddd23643623343252-/Backend/

# Проверить папку publish (если существует)
ls -la /home/ddddd23643623343252-/Backend/publish/
```

## Автоматическая проверка

```bash
cd /home/ddddd23643623343252-/Backend
chmod +x find-publish-path.sh
sudo ./find-publish-path.sh
```

## Решение

### Вариант 1: Папка publish не загружена на сервер

**Что делать:**
1. Загрузите папку `Backend\publish\` с локального компьютера на сервер
2. Путь на сервере должен быть: `/home/ddddd23643623343252-/Backend/publish/`

**Как загрузить:**
```bash
# С локального компьютера (Windows PowerShell)
# Используйте SCP, SFTP или другой способ

# Пример через SCP:
scp -r Backend\publish\ user@server:/home/ddddd23643623343252-/Backend/
```

### Вариант 2: Папка находится в другом месте

**Что делать:**
1. Найдите, где находится `Backend.dll`:
   ```bash
   find / -name "Backend.dll" -type f 2>/dev/null
   ```

2. Обновите service файл с правильным путем:
   ```bash
   sudo nano /etc/systemd/system/kestrel-deploy-guide.service
   ```
   
   Измените:
   ```ini
   WorkingDirectory=/правильный/путь/к/publish
   ExecStart=/usr/bin/dotnet /правильный/путь/к/publish/Backend.dll
   ```

3. Перезагрузите systemd:
   ```bash
   sudo systemctl daemon-reload
   sudo systemctl restart kestrel-deploy-guide.service
   ```

### Вариант 3: Создать папку и загрузить файлы

```bash
# Создать структуру папок
mkdir -p /home/ddddd23643623343252-/Backend/publish

# Загрузить файлы из локальной папки Backend\publish\
# Затем установить права
chmod -R 755 /home/ddddd23643623343252-/Backend/publish
```

## Структура папки publish

Папка `publish` должна содержать:

```
publish/
├── Backend.dll                    # Основной файл (ОБЯЗАТЕЛЬНО)
├── Backend.runtimeconfig.json    # Конфигурация runtime
├── appsettings.json              # Настройки приложения
├── wwwroot/                      # Статические файлы
│   └── build/                    # React приложение
│       ├── index.html
│       └── static/
└── другие .dll файлы...
```

## Проверка после загрузки

```bash
# 1. Проверить наличие файла
ls -la /home/ddddd23643623343252-/Backend/publish/Backend.dll

# 2. Проверить права
ls -lh /home/ddddd23643623343252-/Backend/publish/Backend.dll

# 3. Обновить service
sudo cp kestrel-deploy-guide.service /etc/systemd/system/kestrel-deploy-guide.service
sudo systemctl daemon-reload
sudo systemctl restart kestrel-deploy-guide.service

# 4. Проверить статус
sudo systemctl status kestrel-deploy-guide.service
```

