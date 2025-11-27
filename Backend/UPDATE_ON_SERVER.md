# Обновление на сервере - сохранение одного фото

## Что изменилось:

✅ При сохранении одного фото отправляется **только это фото** (не весь массив)
✅ Размер запроса уменьшен с ~50-100MB до ~2-5MB
✅ Нет дублирования фотографий

## Способ 1: Полное обновление (рекомендуется)

### На локальном компьютере:

```powershell
# Пересобрать проект
.\build-now.ps1
```

### На сервере:

1. **Загрузите папку `Backend\publish\` на сервер** (замените старую)

2. **Перезапустите backend:**
   ```bash
   sudo systemctl restart kestrel-deploy-guide.service
   ```

3. **Проверьте статус:**
   ```bash
   sudo systemctl status kestrel-deploy-guide.service
   ```

## Способ 2: Обновление только backend на сервере

Если хотите обновить только backend без пересборки:

```bash
cd /home/ddddd23643623343252-/publish
chmod +x UPDATE_PHOTO_LOGIC_SERVER.sh
sudo ./UPDATE_PHOTO_LOGIC_SERVER.sh
```

**НО:** JavaScript файлы нужно будет пересобрать, так как они минифицированы в build.

## Проверка после обновления:

1. **Откройте админ-панель:** `https://traktir-tbilisi.ru/admin`

2. **Попробуйте добавить фото**

3. **Откройте консоль браузера (F12)** - должно быть:
   ```
   💾 saveSinglePhoto: Сохранение фото {id}...
   ✅ saveSinglePhoto: Фото {id} успешно сохранено
   ```

4. **Проверьте размер запроса** в Network tab - должно быть ~2-5MB вместо 50-100MB

## Если ошибка 413 все еще возникает:

1. **Проверьте Nginx конфигурацию:**
   ```bash
   sudo nginx -T | grep client_max_body_size
   ```
   Должно быть `client_max_body_size 200M;` или больше в обоих блоках.

2. **Если нет - обновите:**
   ```bash
   sudo nano /etc/nginx/sites-available/traktir-tbilisi.ru
   # Добавьте client_max_body_size 200M; в оба server блока
   sudo nginx -t
   sudo systemctl reload nginx
   ```

## Новые API endpoints:

- `PATCH /api/files/photos/{photoId}` - обновить одно фото
- `DELETE /api/files/photos/{photoId}` - удалить одно фото

Старый endpoint `POST /api/files/photos.json` все еще работает для обратной совместимости.


