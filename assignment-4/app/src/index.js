const express = require('express');
const bodyParser = require('body-parser');
const { v4: uuidv4 } = require('uuid');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(bodyParser.json());

// In-memory data store
const items = {};

// Health check endpoint
app.get('/health', (req, res) => {
  res.status(200).json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
  });
});

// Create item
app.post('/api/items', (req, res) => {
  const { name, description } = req.body;

  if (!name) {
    return res.status(400).json({ error: 'Name is required' });
  }

  const id = uuidv4();
  const item = {
    id,
    name,
    description: description || '',
    createdAt: new Date().toISOString(),
  };

  items[id] = item;

  res.status(201).json(item);
  return null;
});

// Get all items
app.get('/api/items', (req, res) => {
  const itemList = Object.values(items);
  res.status(200).json({
    count: itemList.length,
    items: itemList,
  });
});

// Get item by ID
app.get('/api/items/:id', (req, res) => {
  const { id } = req.params;
  const item = items[id];

  if (!item) {
    return res.status(404).json({ error: 'Item not found' });
  }

  res.status(200).json(item);
  return null;
});

// Update item
app.put('/api/items/:id', (req, res) => {
  const { id } = req.params;
  const { name, description } = req.body;

  const item = items[id];
  if (!item) {
    return res.status(404).json({ error: 'Item not found' });
  }

  if (name) {
    item.name = name;
  }
  if (description !== undefined) {
    item.description = description;
  }
  item.updatedAt = new Date().toISOString();

  res.status(200).json(item);
  return null;
});

// Delete item
app.delete('/api/items/:id', (req, res) => {
  const { id } = req.params;

  if (!items[id]) {
    return res.status(404).json({ error: 'Item not found' });
  }

  delete items[id];
  res.status(204).send();
  return null;
});

// Arithmetic operations for unit testing
const add = (a, b) => a + b;
const subtract = (a, b) => a - b;
const multiply = (a, b) => a * b;
const divide = (a, b) => {
  if (b === 0) {
    throw new Error('Division by zero');
  }
  return a / b;
};

module.exports = {
  app,
  add,
  subtract,
  multiply,
  divide,
  items,
};

// Start server only if this is the main module
if (require.main === module) {
  app.listen(PORT, () => {
    console.log(`Server running on port ${PORT}`);
    console.log(`Health check: http://localhost:${PORT}/health`);
  });
}
