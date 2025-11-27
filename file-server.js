const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = 3001;
const PUBLIC_DIR = path.join(__dirname, 'public');

// Создаем папку public, если её нет
if (!fs.existsSync(PUBLIC_DIR)) {
  fs.mkdirSync(PUBLIC_DIR, { recursive: true });
}

const server = http.createServer((req, res) => {
  // Включаем CORS
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');

  // Обработка preflight запросов
  if (req.method === 'OPTIONS') {
    res.writeHead(200);
    res.end();
    return;
  }

  // Обработка POST запросов для сохранения файлов
  if (req.method === 'POST' && req.url.startsWith('/save/')) {
    const filename = req.url.replace('/save/', '');
    
    // Проверяем, что файл имеет расширение .json
    if (!filename.endsWith('.json')) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ success: false, message: 'Разрешены только файлы .json' }));
      return;
    }

    // Проверяем, что имя файла безопасно (нет путей)
    if (filename.includes('/') || filename.includes('..')) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ success: false, message: 'Недопустимое имя файла' }));
      return;
    }

    const filePath = path.join(PUBLIC_DIR, filename);
    let body = '';

    req.on('data', (chunk) => {
      body += chunk.toString();
    });

    req.on('end', () => {
      try {
        // Парсим JSON для валидации
        const data = JSON.parse(body);
        
        // Форматируем JSON с отступами
        const formattedData = JSON.stringify(data, null, 2);
        
        // Сохраняем файл
        fs.writeFileSync(filePath, formattedData, 'utf8');
        
        console.log(`Файл ${filename} успешно сохранен в ${filePath}`);
        
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ 
          success: true, 
          message: `Файл ${filename} успешно сохранен` 
        }));
      } catch (error) {
        console.error(`Ошибка сохранения файла ${filename}:`, error);
        res.writeHead(500, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ 
          success: false, 
          message: `Ошибка сохранения файла: ${error.message}` 
        }));
      }
    });

    req.on('error', (error) => {
      console.error('Ошибка запроса:', error);
      res.writeHead(500, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ 
        success: false, 
        message: `Ошибка запроса: ${error.message}` 
      }));
    });
  } else {
    res.writeHead(404, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ success: false, message: 'Метод не найден' }));
  }
});

server.listen(PORT, () => {
  console.log(`Файловый сервер запущен на http://localhost:${PORT}`);
  console.log(`Файлы сохраняются в папку: ${PUBLIC_DIR}`);
});

