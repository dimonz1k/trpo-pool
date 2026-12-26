const MAX_LENGTH = 1000;

// Поиск первого вхождения подстроки pattern в строке text.
// Возвращает индекс начала совпадения (нумерация с 0) или -1, если совпадения нет.
function findIndex(text, pattern) {
  if (pattern.length > text.length) return -1;
  for (let i = 0; i <= text.length - pattern.length; i++) {
    let j = 0;
    while (j < pattern.length && text[i + j] === pattern[j]) {
      j++;
    }
    if (j === pattern.length) return i;
  }
  return -1;
}

module.exports = { findIndex, MAX_LENGTH };
