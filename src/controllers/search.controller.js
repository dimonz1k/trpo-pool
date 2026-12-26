const { findIndex, MAX_LENGTH } = require('../services/search.service');
const { ApiError } = require('../middleware/errors');

const fail = (code, message, field, fieldMessage) =>
  new ApiError(400, code, message, [{ field, message: fieldMessage }]);

// Проверка одной строки: наличие, тип, пустота, длина
function checkString(value, field) {
  if (value === undefined || value === null) {
    throw fail('VALIDATION_ERROR', 'Не переданы обе строки', field, `Поле ${field} обязательно`);
  }
  if (typeof value !== 'string') {
    throw fail('VALIDATION_ERROR', 'Обе строки должны быть строками', field, `Поле ${field} должно быть строкой`);
  }
  if (value.length === 0) {
    throw fail('EMPTY_STRING', 'Передана пустая строка', field, `Поле ${field} не должно быть пустым`);
  }
  if (value.length > MAX_LENGTH) {
    throw fail('STRING_TOO_LONG', `Длина строки не должна превышать ${MAX_LENGTH} символов`,
      field, `Длина поля ${field} — ${value.length} символов`);
  }
}

// GET берёт строки из строки запроса, POST — из JSON-тела
function search(req, res, next) {
  try {
    const source = req.method === 'GET' ? req.query : (req.body || {});
    const { text, pattern } = source;
    checkString(text, 'text');
    checkString(pattern, 'pattern');
    const index = findIndex(text, pattern);
    console.log(`[search] "${text}" <- "${pattern}" : index = ${index}`); // вывод результата на экран сервера
    res.status(200).json({ data: { text, pattern, index } });
  } catch (err) {
    next(err);
  }
}

module.exports = { search };
