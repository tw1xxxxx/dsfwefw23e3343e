# РАЗВЕРТЫВАНИЕ НА VDS С НАСТРОЙКОЙ ДОМЕНА
==========================================

## ✅ ДА, МОЖНО! 

Ваш проект полностью готов для развертывания на VDS. Это идеальный вариант, так как:
- ✅ Полный контроль над сервером
- ✅ Можно установить .NET 8.0 Runtime
- ✅ Можно настроить nginx как reverse proxy
- ✅ Можно настроить домен и SSL сертификат
- ✅ Автозапуск через systemd

---

## ТРЕБОВАНИЯ К VDS

- **ОС**: Ubuntu 20.04+ или Debian 11+ (рекомендуется Ubuntu 22.04)
- **RAM**: минимум 1GB (рекомендуется 2GB+)
- **Диск**: минимум 10GB свободного места
- **Доступ**: SSH с правами root или sudo

---

## ШАГ 1: ПОДКЛЮЧЕНИЕ К VDS

```bash
ssh root@ваш_ip_адрес
# или
ssh ваш_пользователь@ваш_ip_адрес
```

---

## ШАГ 2: ОБНОВЛЕНИЕ СИСТЕМЫ

```bash
# Ubuntu/Debian
sudo apt update && sudo apt upgrade -y

# Установка необходимых пакетов
sudo apt install -y curl wget unzip software-properties-common
```

---

## ШАГ 3: УСТАНОВКА .NET 8.0 RUNTIME

```bash
# Добавляем репозиторий Microsoft
wget https://packages.microsoft.com/config/ubuntu/22.04/packages-microsoft-prod.deb -O packages-microsoft-prod.deb
sudo dpkg -i packages-microsoft-prod.deb
rm packages-microsoft-prod.deb

# Обновляем список пакетов
sudo apt update

# Устанавливаем .NET 8.0 Runtime
sudo apt install -y aspnetcore-runtime-8.0

# Проверяем установку
dotnet --version
# Должно показать: 8.0.x
```

**Для других версий Ubuntu/Debian:**
- Ubuntu 20.04: замените `22.04` на `20.04` в URL
- Debian 11: используйте `packages-microsoft-prod.deb` для Debian 11

---

## ШАГ 4: СОЗДАНИЕ ПОЛЬЗОВАТЕЛЯ ДЛЯ ПРИЛОЖЕНИЯ (опционально, но рекомендуется)

```bash
# Создаем пользователя для приложения
sudo useradd -m -s /bin/bash restaurant
sudo mkdir -p /var/www/restaurant
sudo chown restaurant:restaurant /var/www/restaurant
```

---

## ШАГ 5: ЗАГРУЗКА ФАЙЛОВ НА VDS

### Вариант A: Через SCP (с вашего компьютера)

```bash
# Из папки проекта на вашем компьютере
scp -r dict/* root@ваш_ip:/var/www/restaurant/
# или если используете пользователя restaurant
scp -r dict/* restaurant@ваш_ip:/var/www/restaurant/
```

### Вариант B: Через SFTP (FileZilla, WinSCP и т.д.)

1. Подключитесь к VDS через SFTP
2. Загрузите ВСЕ содержимое папки `dict/` в `/var/www/restaurant/`

### Вариант C: Через Git (если проект в репозитории)

```bash
# На VDS
cd /var/www
sudo git clone ваш_репозиторий restaurant
cd restaurant
sudo cp -r dict/* /var/www/restaurant/
```

---

## ШАГ 6: НАСТРОЙКА ПРАВ ДОСТУПА

```bash
cd /var/www/restaurant

# Устанавливаем владельца
sudo chown -R restaurant:restaurant /var/www/restaurant

# Устанавливаем права на файлы
sudo chmod 755 Backend.dll
sudo chmod 755 Backend.exe
sudo chmod 644 appsettings.json
sudo chmod 644 web.config

# Устанавливаем права на папку wwwroot (должна быть доступна для записи!)
sudo chmod -R 775 wwwroot/
sudo chown -R restaurant:restaurant wwwroot/
```

---

## ШАГ 7: НАСТРОЙКА SYSTEMD СЕРВИСА

Создайте файл сервиса:

```bash
sudo nano /etc/systemd/system/restaurant.service
```

Вставьте следующее содержимое:

```ini
[Unit]
Description=Restaurant Website Backend
After=network.target

[Service]
Type=notify
WorkingDirectory=/var/www/restaurant
ExecStart=/usr/bin/dotnet /var/www/restaurant/Backend.dll
Restart=always
RestartSec=10
KillSignal=SIGINT
SyslogIdentifier=restaurant-backend
User=restaurant
Environment=ASPNETCORE_ENVIRONMENT=Production
Environment=ASPNETCORE_URLS=http://localhost:5000

[Install]
WantedBy=multi-user.target
```

**Если используете root**, замените `User=restaurant` на `User=root`.

Сохраните файл (Ctrl+O, Enter, Ctrl+X) и выполните:

```bash
# Перезагружаем systemd
sudo systemctl daemon-reload

# Включаем автозапуск
sudo systemctl enable restaurant

# Запускаем сервис
sudo systemctl start restaurant

# Проверяем статус
sudo systemctl status restaurant
```

Если всё хорошо, вы увидите `active (running)`.

**Просмотр логов:**
```bash
sudo journalctl -u restaurant -f
```

---

## ШАГ 8: УСТАНОВКА И НАСТРОЙКА NGINX

```bash
# Устанавливаем nginx
sudo apt install -y nginx

# Запускаем nginx
sudo systemctl start nginx
sudo systemctl enable nginx
```

Создайте конфигурацию для вашего сайта:

```bash
sudo nano /etc/nginx/sites-available/restaurant
```

Вставьте следующее (замените `your-domain.com` на ваш домен):

```nginx
server {
    listen 80;
    server_name your-domain.com www.your-domain.com;

    # Логи
    access_log /var/log/nginx/restaurant-access.log;
    error_log /var/log/nginx/restaurant-error.log;

    # Проксирование на ASP.NET Core приложение
    location / {
        proxy_pass http://localhost:5000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection keep-alive;
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        
        # Таймауты для долгих запросов
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
    }

    # Статические файлы (опционально, для оптимизации)
    location /static/ {
        alias /var/www/restaurant/wwwroot/build/static/;
        expires 1y;
        add_header Cache-Control "public, immutable";
    }
}
```

Активируйте конфигурацию:

```bash
# Создаем символическую ссылку
sudo ln -s /etc/nginx/sites-available/restaurant /etc/nginx/sites-enabled/

# Удаляем дефолтную конфигурацию (опционально)
sudo rm /etc/nginx/sites-enabled/default

# Проверяем конфигурацию nginx
sudo nginx -t

# Перезагружаем nginx
sudo systemctl reload nginx
```

---

## ШАГ 9: НАСТРОЙКА FIREWALL

```bash
# Устанавливаем ufw (если не установлен)
sudo apt install -y ufw

# Разрешаем SSH (важно сделать ПЕРВЫМ!)
sudo ufw allow 22/tcp

# Разрешаем HTTP и HTTPS
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Включаем firewall
sudo ufw enable

# Проверяем статус
sudo ufw status
```

---

## ШАГ 10: НАСТРОЙКА ДОМЕНА

### 10.1. Настройка DNS записей

В панели управления вашего домена (где вы покупали домен) добавьте A-записи:

```
Тип: A
Имя: @ (или оставьте пустым для корневого домена)
Значение: IP_адрес_вашего_VDS
TTL: 3600 (или автоматически)

Тип: A
Имя: www
Значение: IP_адрес_вашего_VDS
TTL: 3600
```

**Пример:**
- Если ваш домен: `restaurant.ru`
- IP вашего VDS: `123.45.67.89`

То записи будут:
```
A    @    123.45.67.89
A    www  123.45.67.89
```

### 10.2. Проверка DNS

Подождите 5-30 минут для распространения DNS записей, затем проверьте:

```bash
# На вашем компьютере
ping your-domain.com
nslookup your-domain.com
```

Должен вернуться IP адрес вашего VDS.

---

## ШАГ 11: УСТАНОВКА SSL СЕРТИФИКАТА (Let's Encrypt)

```bash
# Устанавливаем Certbot
sudo apt install -y certbot python3-certbot-nginx

# Получаем SSL сертификат
sudo certbot --nginx -d your-domain.com -d www.your-domain.com

# Следуйте инструкциям:
# - Введите email
# - Согласитесь с условиями
# - Certbot автоматически настроит nginx
```

Certbot автоматически:
- ✅ Получит SSL сертификат
- ✅ Настроит nginx для HTTPS
- ✅ Настроит автоматическое обновление сертификата

**Проверка автоматического обновления:**
```bash
sudo certbot renew --dry-run
```

---

## ШАГ 12: ПРОВЕРКА РАБОТЫ

1. **Откройте сайт в браузере:**
   - `https://your-domain.com`
   - `https://your-domain.com/swagger` (API документация)
   - `https://your-domain.com/admin` (админ-панель)

2. **Проверьте логи:**
   ```bash
   # Логи приложения
   sudo journalctl -u restaurant -n 50
   
   # Логи nginx
   sudo tail -f /var/log/nginx/restaurant-access.log
   sudo tail -f /var/log/nginx/restaurant-error.log
   ```

3. **Проверьте статус сервисов:**
   ```bash
   sudo systemctl status restaurant
   sudo systemctl status nginx
   ```

---

## УПРАВЛЕНИЕ СЕРВИСОМ

```bash
# Запуск
sudo systemctl start restaurant

# Остановка
sudo systemctl stop restaurant

# Перезапуск
sudo systemctl restart restaurant

# Просмотр статуса
sudo systemctl status restaurant

# Просмотр логов в реальном времени
sudo journalctl -u restaurant -f

# Просмотр последних 100 строк логов
sudo journalctl -u restaurant -n 100
```

---

## ОБНОВЛЕНИЕ ПРИЛОЖЕНИЯ

```bash
# 1. Останавливаем сервис
sudo systemctl stop restaurant

# 2. Делаем бэкап (рекомендуется)
sudo cp -r /var/www/restaurant /var/www/restaurant.backup

# 3. Загружаем новые файлы (через SCP, SFTP или Git)
# ... загрузите новые файлы ...

# 4. Устанавливаем права
sudo chown -R restaurant:restaurant /var/www/restaurant
sudo chmod 755 /var/www/restaurant/Backend.dll
sudo chmod -R 775 /var/www/restaurant/wwwroot/

# 5. Запускаем сервис
sudo systemctl start restaurant

# 6. Проверяем статус
sudo systemctl status restaurant
```

---

## РЕШЕНИЕ ПРОБЛЕМ

### Проблема: "dotnet: command not found"
```bash
# Проверьте установку
dotnet --version

# Если не установлен, повторите ШАГ 3
```

### Проблема: "Port 5000 is already in use"
```bash
# Проверьте, что использует порт
sudo netstat -tulpn | grep 5000

# Или измените порт в appsettings.json
sudo nano /var/www/restaurant/appsettings.json
# Измените "Url": "http://localhost:5000" на другой порт
# И обновите nginx конфигурацию
```

### Проблема: "Permission denied"
```bash
# Проверьте права доступа
ls -la /var/www/restaurant

# Установите правильные права (см. ШАГ 6)
```

### Проблема: Сайт не открывается
1. Проверьте статус сервисов:
   ```bash
   sudo systemctl status restaurant
   sudo systemctl status nginx
   ```

2. Проверьте логи:
   ```bash
   sudo journalctl -u restaurant -n 50
   sudo tail -n 50 /var/log/nginx/restaurant-error.log
   ```

3. Проверьте firewall:
   ```bash
   sudo ufw status
   ```

4. Проверьте DNS:
   ```bash
   nslookup your-domain.com
   ```

### Проблема: SSL сертификат не работает
```bash
# Проверьте конфигурацию nginx
sudo nginx -t

# Проверьте статус certbot
sudo certbot certificates

# Попробуйте обновить сертификат вручную
sudo certbot renew
```

---

## ДОПОЛНИТЕЛЬНЫЕ НАСТРОЙКИ

### Настройка автоматического бэкапа

Создайте скрипт бэкапа:

```bash
sudo nano /usr/local/bin/restaurant-backup.sh
```

```bash
#!/bin/bash
BACKUP_DIR="/var/backups/restaurant"
DATE=$(date +%Y%m%d_%H%M%S)
mkdir -p $BACKUP_DIR
tar -czf $BACKUP_DIR/restaurant_$DATE.tar.gz -C /var/www/restaurant wwwroot/
# Удаляем бэкапы старше 7 дней
find $BACKUP_DIR -name "restaurant_*.tar.gz" -mtime +7 -delete
```

```bash
sudo chmod +x /usr/local/bin/restaurant-backup.sh

# Добавляем в cron (ежедневно в 3:00)
sudo crontab -e
# Добавьте строку:
0 3 * * * /usr/local/bin/restaurant-backup.sh
```

### Мониторинг дискового пространства

```bash
# Установка утилиты
sudo apt install -y htop

# Проверка места
df -h
```

---

## БЕЗОПАСНОСТЬ

1. **Регулярно обновляйте систему:**
   ```bash
   sudo apt update && sudo apt upgrade -y
   ```

2. **Настройте SSH ключи** (вместо паролей):
   ```bash
   # На вашем компьютере
   ssh-copy-id root@ваш_ip
   ```

3. **Отключите вход по паролю** (после настройки ключей):
   ```bash
   sudo nano /etc/ssh/sshd_config
   # Установите: PasswordAuthentication no
   sudo systemctl restart sshd
   ```

4. **Настройте fail2ban** (защита от брутфорса):
   ```bash
   sudo apt install -y fail2ban
   sudo systemctl enable fail2ban
   sudo systemctl start fail2ban
   ```

---

## ГОТОВО! 🎉

Ваш сайт должен быть доступен по адресу:
- **https://your-domain.com**
- **https://your-domain.com/swagger** (API)
- **https://your-domain.com/admin** (админ-панель)

---

## КОНТАКТЫ И ПОДДЕРЖКА

Если возникли проблемы:
1. Проверьте логи (см. раздел "Решение проблем")
2. Убедитесь, что все шаги выполнены правильно
3. Проверьте документацию .NET Core: https://docs.microsoft.com/dotnet/core/

---

**Удачи с развертыванием! 🚀**








