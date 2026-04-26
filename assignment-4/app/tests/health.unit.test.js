const request = require('supertest');
const { app, items } = require('../src/index');

describe('API Health Check - Unit Tests', () => {
  beforeEach(() => {
    // Clear items before each test
    Object.keys(items).forEach((key) => {
      delete items[key];
    });
  });

  describe('GET /health', () => {
    test('should return healthy status', async () => {
      const response = await request(app)
        .get('/health')
        .expect(200);

      expect(response.body).toHaveProperty('status', 'healthy');
      expect(response.body).toHaveProperty('timestamp');
      expect(response.body).toHaveProperty('uptime');
    });

    test('should return valid timestamp', async () => {
      const response = await request(app)
        .get('/health')
        .expect(200);

      const timestamp = new Date(response.body.timestamp);
      expect(timestamp instanceof Date && !Number.isNaN(timestamp)).toBe(true);
    });
  });
});
