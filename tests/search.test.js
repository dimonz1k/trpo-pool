const test = require('node:test');
const assert = require('node:assert');
const { findIndex } = require('../src/services/search.service');
const app = require('../src/app');

test('findIndex: опорные значения', () => {
  assert.equal(findIndex('Абонемент в бассейн на 8 занятий', 'бассейн'), 12);
  assert.equal(findIndex('hello world', 'world'), 6);
  assert.equal(findIndex('hello world', 'cat'), -1);
  assert.equal(findIndex('abc', 'abcd'), -1);
  assert.equal(findIndex('aaa', 'aa'), 0);
  assert.equal(findIndex('Дорожка 3', 'Дорожка 3'), 0);
});

test('HTTP: позитивные и негативные сценарии', async () => {
  const server = app.listen(0);
  const base = 'http://127.0.0.1:' + server.address().port;
  const get = async (q) => { const r = await fetch(base + '/api/v1/string-search' + q); return [r.status, await r.json()]; };
  const post = async (body) => { const r = await fetch(base + '/api/v1/string-search', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body }); return [r.status, await r.json()]; };
  try {
    let [s, b] = await get('?text=' + encodeURIComponent('Абонемент в бассейн') + '&pattern=' + encodeURIComponent('бассейн'));
    assert.equal(s, 200); assert.equal(b.data.index, 12);
    [s, b] = await get('?text=hello&pattern=zz');
    assert.equal(s, 200); assert.equal(b.data.index, -1);
    [s, b] = await get('?text=hello');
    assert.equal(s, 400); assert.equal(b.error.code, 'VALIDATION_ERROR');
    [s, b] = await get('?text=hello&pattern=');
    assert.equal(s, 400); assert.equal(b.error.code, 'EMPTY_STRING');
    [s, b] = await get('?text=' + 'a'.repeat(1001) + '&pattern=a');
    assert.equal(s, 400); assert.equal(b.error.code, 'STRING_TOO_LONG');
    [s, b] = await get('?text=a&text=b&pattern=a');
    assert.equal(s, 400); assert.equal(b.error.code, 'VALIDATION_ERROR');
    [s, b] = await post(JSON.stringify({ text: 'Сеанс на дорожке 2', pattern: 'дорожке' }));
    assert.equal(s, 200); assert.equal(b.data.index, 9);
    [s, b] = await post(JSON.stringify({ text: 15, pattern: '1' }));
    assert.equal(s, 400); assert.equal(b.error.code, 'VALIDATION_ERROR');
    [s, b] = await post('{"text": ');
    assert.equal(s, 400); assert.equal(b.error.code, 'VALIDATION_ERROR');
    const r = await fetch(base + '/api/v1/string-searches');
    assert.equal(r.status, 404);
  } finally {
    server.close();
  }
});
