const path = require('path');
const express = require('express');
const searchRoutes = require('./routes/search.routes');
const { notFound, errorHandler } = require('./middleware/errors');

const app = express();
app.use(express.json());
app.use(express.static(path.join(__dirname, '..', 'public')));

app.get('/health', (req, res) => res.json({ data: { status: 'ok' } }));
app.use('/api/v1/string-search', searchRoutes);

app.use(notFound);
app.use(errorHandler);

module.exports = app;
