# 📍 Где хранятся позиции меню

## 🗂️ Структура хранения данных меню

### 1. **На сервере (файловая система)**

Меню хранится в файле `menu.json` в зависимости от режима работы:

#### **Development режим** (разработка):
```
Backend/ClientApp/public/menu.json
```
- Полный путь: `C:\restaurant-website (2)\restaurant-website\Backend\ClientApp\public\menu.json`
- Используется при запуске через `dotnet run` или Visual Studio
- Файл доступен через статические файлы React dev server

#### **Production режим** (продакшн):
```
Backend/wwwroot/menu.json
```
- Полный путь: `C:\restaurant-website (2)\restaurant-website\Backend\wwwroot\menu.json`
- Используется при деплое на сервер
- Файл доступен через ASP.NET Core статические файлы

**Код определения пути:**
```56:86:Backend/Controllers/FilesController.cs
if (_env.IsDevelopment())
{
    // В development сохраняем в ClientApp/public
    var clientAppPath = Path.Combine(_env.ContentRootPath, "ClientApp");
    publicPath = Path.Combine(clientAppPath, "public");
}
else
{
    // В production сохраняем в wwwroot
    publicPath = _env.WebRootPath;
    if (string.IsNullOrEmpty(publicPath))
    {
        publicPath = Path.Combine(_env.ContentRootPath, "wwwroot");
    }
}
```

---

### 2. **На клиенте (браузер)**

#### **localStorage** (метаданные без изображений):
```javascript
localStorage.getItem('restaurant-menu-metadata')
```
- **Ключ**: `restaurant-menu-metadata`
- **Содержит**: только метаданные (id, name, price, weight, description, category)
- **НЕ содержит**: base64 изображения (слишком большие)
- **Назначение**: быстрая загрузка для мгновенного отображения меню

**Структура метаданных:**
```json
[
  {
    "id": "1",
    "name": "Хачапури",
    "price": 350,
    "weight": "300г",
    "description": "Традиционное грузинское блюдо",
    "category": "hot"
  }
]
```

#### **Браузерный кеш** (полный файл):
- **URL**: `/menu.json`
- **Кеш**: 1 час (max-age=3600)
- **Содержит**: полный файл со всеми изображениями в base64
- **Назначение**: кеширование для быстрой повторной загрузки

---

### 3. **Как происходит загрузка**

#### **Оптимизированная загрузка:**

1. **Мгновенное отображение** (из localStorage):
   ```javascript
   // Загружаем метаданные из localStorage
   const metadata = localStorage.getItem('restaurant-menu-metadata');
   // Показываем меню с placeholder изображениями
   ```

2. **Фоновая загрузка** (с сервера):
   ```javascript
   // Загружаем полное меню с сервера
   fetch('/menu.json', { cache: 'default' })
   // Обновляем изображения после загрузки
   ```

**Код загрузки:**
```201:255:Backend/ClientApp/src/utils/fileStorage.js
// Загрузка меню из файла (оптимизированная версия)
// Сначала возвращает метаданные из localStorage для быстрого отображения,
// затем загружает полное меню с сервера в фоне
// Работает одинаково для мобильных и десктопных устройств
export const loadMenu = async (useCache = true) => {
  console.log('📥 loadMenu: Начало загрузки меню...');
  
  // Если включено кеширование, сначала пытаемся загрузить метаданные из localStorage
  // для мгновенного отображения на всех устройствах (мобильных и десктопных)
  if (useCache) {
    try {
      const metadata = localStorage.getItem('restaurant-menu-metadata');
      if (metadata) {
        const parsedMetadata = JSON.parse(metadata);
        if (Array.isArray(parsedMetadata) && parsedMetadata.length > 0) {
          console.log('📥 loadMenu: Найдены метаданные в localStorage, используем для быстрого отображения');
          // Возвращаем метаданные с placeholder для изображений
          const menuItemsWithPlaceholders = parsedMetadata.map(item => ({
            ...item,
            image: 'data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMzAwIiBoZWlnaHQ9IjIwMCIgeG1sbnM9Imh0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnIj48cmVjdCB3aWR0aD0iMTAwJSIgaGVpZ2h0PSIxMDAlIiBmaWxsPSIjZGRkIi8+PHRleHQgeD0iNTAlIiB5PSI1MCUiIGZvbnQtZmFtaWx5PSJBcmlhbCIgZm9udC1zaXplPSIxNCIgZmlsbD0iIzk5OSIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZHk9Ii4zZW0iPkxvYWRpbmcuLi48L3RleHQ+PC9zdmc+'
          }));
          console.log(`📥 loadMenu: Возвращаем ${menuItemsWithPlaceholders.length} позиций с метаданными`);
          
          // Загружаем полное меню в фоне и обновляем изображения
          loadMenuFromServer().then(fullMenu => {
            if (fullMenu && fullMenu.length > 0) {
              console.log('📥 loadMenu: Полное меню загружено в фоне, обновляем изображения');
              // Обновляем метаданные в localStorage
              const newMetadata = fullMenu.map(item => ({
                id: item.id,
                name: item.name,
                price: item.price,
                weight: item.weight,
                description: item.description,
                category: item.category,
              }));
              localStorage.setItem('restaurant-menu-metadata', JSON.stringify(newMetadata));
              
              // Отправляем событие для обновления UI (если компонент подписан)
              window.dispatchEvent(new CustomEvent('menuUpdated', { detail: fullMenu }));
            }
          }).catch(error => {
            console.warn('⚠️ loadMenu: Ошибка загрузки полного меню в фоне:', error);
          });
          
          return menuItemsWithPlaceholders;
        }
      }
    } catch (error) {
      console.warn('⚠️ loadMenu: Ошибка загрузки метаданных из localStorage:', error);
    }
  }
  
  // Если метаданных нет или кеширование отключено, загружаем с сервера
  return await loadMenuFromServer();
};
```

---

### 4. **Как происходит сохранение**

#### **Сохранение через API:**

**Endpoint**: `POST /api/files/menu.json`

**Код сохранения:**
```362:414:Backend/ClientApp/src/utils/fileStorage.js
// Сохранение меню в файл проекта
export const saveMenu = async (menuItems) => {
  console.log('💾 saveMenu: Начало сохранения меню, позиций:', menuItems?.length || 0);
  
  if (!Array.isArray(menuItems)) {
    console.error('❌ saveMenu: menuItems не является массивом:', typeof menuItems);
    return { success: false, message: 'menuItems должен быть массивом' };
  }
  
  // Проверяем, что все элементы меню имеют изображения (для отладки)
  const itemsWithImages = menuItems.filter(item => item.image && item.image.startsWith('data:image'));
  console.log(`💾 saveMenu: Позиций с изображениями: ${itemsWithImages.length} из ${menuItems.length}`);
  
  // НЕ сохраняем в localStorage - меню с base64 изображениями слишком большие
  // и могут превысить лимит localStorage (обычно 5-10MB)
  // Вместо этого сохраняем только на сервер
  
  // Сохраняем напрямую в файл проекта через API
  console.log('💾 saveMenu: Отправка на сервер...');
  const result = await saveToProjectFile(menuItems, 'menu.json');
  
  if (result.success) {
    console.log('✅ saveMenu: Меню успешно сохранено в файл:', result.path);
    console.log(`✅ saveMenu: Всего позиций сохранено: ${menuItems.length}, с изображениями: ${itemsWithImages.length}`);
    
    // Если сохранение на сервер успешно, пытаемся сохранить только метаданные в localStorage
    // (без base64 изображений) для быстрого доступа
    // ВАЖНО: Сохраняем метаданные даже для пустого массива, чтобы система знала, что меню было сохранено
    try {
      // Сохраняем только метаданные (без base64 изображений) для кеширования
      const menuMetadata = menuItems.map(item => ({
        id: item.id,
        name: item.name,
        price: item.price,
        weight: item.weight,
        description: item.description,
        category: item.category,
        // НЕ сохраняем image - это слишком большой объем данных
      }));
      // Сохраняем метаданные даже если массив пустой (это валидное состояние)
      localStorage.setItem('restaurant-menu-metadata', JSON.stringify(menuMetadata));
      console.log(`💾 saveMenu: Метаданные меню сохранены в localStorage (${menuMetadata.length} позиций)`);
    } catch (storageError) {
      // Если localStorage переполнен, просто игнорируем ошибку
      // Главное - данные сохранены на сервере
      console.warn('⚠️ saveMenu: Не удалось сохранить метаданные в localStorage:', storageError);
    }
  } else {
    console.error('❌ saveMenu: Ошибка сохранения:', result.message);
  }
  
  return result;
};
```

---

## 📊 Схема хранения данных

```
┌─────────────────────────────────────────────────────────────┐
│                    СЕРВЕР (Файловая система)                  │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  Development:  Backend/ClientApp/public/menu.json            │
│  Production:   Backend/wwwroot/menu.json                     │
│                                                               │
│  Содержит: Полный массив позиций с base64 изображениями     │
│                                                               │
└─────────────────────────────────────────────────────────────┘
                          ↕ API (POST /api/files/menu.json)
┌─────────────────────────────────────────────────────────────┐
│                    КЛИЕНТ (Браузер)                           │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  1. localStorage: 'restaurant-menu-metadata'                │
│     └─ Метаданные (без изображений)                         │
│        • id, name, price, weight, description, category     │
│                                                               │
│  2. Браузерный кеш: /menu.json                               │
│     └─ Полный файл (кеш 1 час)                              │
│        • Все данные с base64 изображениями                   │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

---

## 🔍 Как найти файл menu.json

### В Development:
```bash
# Windows
cd Backend\ClientApp\public
dir menu.json

# Linux/Mac
cd Backend/ClientApp/public
ls -la menu.json
```

### В Production:
```bash
# Windows
cd Backend\wwwroot
dir menu.json

# Linux/Mac
cd Backend/wwwroot
ls -la menu.json
```

---

## ⚙️ Настройки кеширования

### Браузерный кеш:
- **Время жизни**: 1 час (3600 секунд)
- **Настройка**: `Cache-Control: max-age=3600`
- **Файл**: `/menu.json`

### localStorage:
- **Ключ**: `restaurant-menu-metadata`
- **Содержимое**: только метаданные (без изображений)
- **Обновление**: при каждом сохранении меню

---

## 📝 Примечания

1. **Размер файла**: menu.json может быть очень большим из-за base64 изображений (может достигать нескольких мегабайт)

2. **Оптимизация**: 
   - Метаданные в localStorage для быстрого отображения
   - Полный файл загружается асинхронно в фоне
   - Браузерный кеш для повторных загрузок

3. **Безопасность**: 
   - Файл доступен только для чтения через статические файлы
   - Запись только через API с проверкой прав

4. **Синхронизация**: 
   - При сохранении меню обновляются и серверный файл, и метаданные в localStorage

