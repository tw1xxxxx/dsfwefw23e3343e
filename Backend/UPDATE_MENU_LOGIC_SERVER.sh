#!/bin/bash

# Скрипт для обновления логики сохранения меню на сервере
# Этот скрипт обновляет только backend (C# код)

echo "🔄 Обновление логики сохранения меню на сервере..."

# Переходим в директорию проекта
cd /home/ddddd23643623343252-/Backend || exit 1

# Проверяем наличие файла
if [ ! -f "Controllers/FilesController.cs" ]; then
    echo "❌ Файл Controllers/FilesController.cs не найден!"
    exit 1
fi

echo "✅ Файл найден. Пересобираем проект..."

# Пересобираем проект
dotnet publish -c Release -o publish

if [ $? -ne 0 ]; then
    echo "❌ Ошибка при сборке проекта!"
    exit 1
fi

echo "✅ Проект успешно пересобран"

# Перезапускаем сервис
echo "🔄 Перезапускаем сервис..."
sudo systemctl restart kestrel-deploy-guide.service

if [ $? -eq 0 ]; then
    echo "✅ Сервис успешно перезапущен"
    echo ""
    echo "📝 ВАЖНО: JavaScript файлы нужно пересобрать на локальном компьютере"
    echo "   и загрузить на сервер, так как они минифицированы."
    echo ""
    echo "✅ Обновление завершено!"
else
    echo "❌ Ошибка при перезапуске сервиса"
    exit 1
fi

