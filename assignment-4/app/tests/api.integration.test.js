const request = require('supertest');
const { app, items } = require('../src/index');

describe('API Items CRUD - Integration Tests', () => {
  beforeEach(() => {
    // Clear items before each test
    Object.keys(items).forEach((key) => {
      delete items[key];
    });
  });

  describe('POST /api/items', () => {
    test('should create an item with name', async () => {
      const response = await request(app)
        .post('/api/items')
        .send({
          name: 'Test Item',
          description: 'A test item',
        })
        .expect(201);

      expect(response.body).toHaveProperty('id');
      expect(response.body.name).toBe('Test Item');
      expect(response.body.description).toBe('A test item');
      expect(response.body).toHaveProperty('createdAt');
    });

    test('should fail to create item without name', async () => {
      const response = await request(app)
        .post('/api/items')
        .send({ description: 'Missing name' })
        .expect(400);

      expect(response.body).toHaveProperty('error');
    });
  });

  describe('GET /api/items', () => {
    test('should return empty list initially', async () => {
      const response = await request(app)
        .get('/api/items')
        .expect(200);

      expect(response.body.count).toBe(0);
      expect(response.body.items).toEqual([]);
    });

    test('should return created items', async () => {
      // Create two items
      const item1 = await request(app)
        .post('/api/items')
        .send({ name: 'Item 1' });

      const item2 = await request(app)
        .post('/api/items')
        .send({ name: 'Item 2' });

      const response = await request(app)
        .get('/api/items')
        .expect(200);

      expect(response.body.count).toBe(2);
      expect(response.body.items).toHaveLength(2);
    });
  });

  describe('GET /api/items/:id', () => {
    test('should retrieve item by ID', async () => {
      const createResponse = await request(app)
        .post('/api/items')
        .send({ name: 'Retrieve Test' });

      const itemId = createResponse.body.id;

      const response = await request(app)
        .get(`/api/items/${itemId}`)
        .expect(200);

      expect(response.body.id).toBe(itemId);
      expect(response.body.name).toBe('Retrieve Test');
    });

    test('should return 404 for non-existent item', async () => {
      const response = await request(app)
        .get('/api/items/non-existent-id')
        .expect(404);

      expect(response.body).toHaveProperty('error');
    });
  });
});
