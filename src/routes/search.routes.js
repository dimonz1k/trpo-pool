const { Router } = require('express');
const { search } = require('../controllers/search.controller');

const router = Router();
router.get('/', search);   // GET  /api/v1/string-search?text=...&pattern=...
router.post('/', search);  // POST /api/v1/string-search  { "text": "...", "pattern": "..." }

module.exports = router;
