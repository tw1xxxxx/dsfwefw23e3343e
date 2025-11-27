# Обновление логики сохранения меню

## Проблема
При сохранении/обновлении/удалении одной позиции меню отправлялся весь массив `menu.json`, что вызывало ошибку 413 при большом количестве позиций (более 20).

## Решение
Теперь при сохранении/обновлении/удалении отправляется только одна позиция меню, а не весь массив.

## Что изменилось

### Backend (`FilesController.cs`)
Добавлены новые endpoints:
- `PATCH /api/files/menu/{menuItemId}` - обновление одной позиции меню
- `DELETE /api/files/menu/{menuItemId}` - удаление одной позиции меню

### Frontend (`fileStorage.js`)
Добавлены функции:
- `saveSingleMenuItem(menuItem)` - сохранение одной позиции меню
- `deleteSingleMenuItem(menuItemId)` - удаление одной позиции меню

### Frontend (`Admin.js`)
Обновлены функции:
- `saveMenuItem()` - теперь использует `saveSingleMenuItem()` вместо `autoSaveMenu()`
- `deleteMenuItem()` - теперь использует `deleteSingleMenuItem()` вместо `autoSaveMenu()`

## Что сделать на сервере

### Вариант 1: Полное обновление (рекомендуется)
1. На локальном компьютере пересоберите проект:
   ```powershell
   cd Backend
   dotnet publish -c Release -o publish
   cd ClientApp
   npm run build
   ```
2. Загрузите папку `Backend\publish\` на сервер
3. На сервере перезапустите:
   ```bash
   sudo systemctl restart kestrel-deploy-guide.service
   ```

### Вариант 2: Обновить только backend на сервере
```bash
cd /home/ddddd23643623343252-/Backend
# Загрузите обновленный FilesController.cs
# Пересоберите проект
dotnet publish -c Release -o publish
sudo systemctl restart kestrel-deploy-guide.service
```

**Примечание:** JavaScript файлы нужно пересобрать, так как они минифицированы.

## Результат
- Размер запроса: ~2-5MB вместо 50-100MB+ (для 20+ позиций)
- Нет дублирования позиций меню
- Ошибка 413 должна исчезнуть даже при большом количестве позиций

После обновления при сохранении/обновлении/удалении позиции меню будет отправляться только эта одна позиция.

