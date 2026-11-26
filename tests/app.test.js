// Integration tests against a real MySQL/MariaDB database.
// Local run: start MySQL, load db/schema.sql, then set DB_HOST/DB_USER/DB_PASSWORD and run `npm test`.
require('dotenv').config();
const { test, before, after } = require('node:test');
const assert = require('node:assert');
const request = require('supertest');
const { createPool } = require('../src/db');
const { createApp } = require('../src/app');

let pool;
let app;

before(async () => {
  pool = createPool();
  await pool.query('DELETE FROM loans');
  app = createApp(pool);
});

after(async () => {
  await pool.end();
});

const NEW_LOAN = {
  equipmentName: 'Oscilloscope Rigol DS1054Z',
  borrowerName: 'Akmal Rafli Fauzan',
  borrowerId: '24/533033/TK/59053',
  dueDate: '2026-12-04',
};

test('health check reaches the database', async () => {
  const res = await request(app).get('/health');
  assert.strictEqual(res.status, 200);
  assert.strictEqual(res.body.database, 'connected');
});

test('full CRUD flow', async () => {
  const created = await request(app).post('/loans').send(NEW_LOAN);
  assert.strictEqual(created.status, 201);
  assert.strictEqual(created.body.status, 'BORROWED');
  const id = created.body.loanId;

  const one = await request(app).get(`/loans/${id}`);
  assert.strictEqual(one.status, 200);
  assert.strictEqual(one.body.equipmentName, NEW_LOAN.equipmentName);
  assert.strictEqual(one.body.dueDate, '2026-12-04');

  const list = await request(app).get('/loans');
  assert.strictEqual(list.body.count, 1);

  const updated = await request(app).put(`/loans/${id}`).send({ status: 'returned', notes: 'Good condition' });
  assert.strictEqual(updated.status, 200);
  assert.strictEqual(updated.body.status, 'RETURNED');
  assert.ok(updated.body.returnDate);

  const borrowed = await request(app).get('/loans?status=BORROWED');
  assert.strictEqual(borrowed.body.count, 0);

  const del = await request(app).delete(`/loans/${id}`);
  assert.strictEqual(del.status, 200);
  assert.strictEqual((await request(app).get(`/loans/${id}`)).status, 404);
});

test('validation and not-found errors', async () => {
  assert.strictEqual((await request(app).post('/loans').send({ equipmentName: 'Multimeter' })).status, 400);
  assert.strictEqual((await request(app).post('/loans').send({ ...NEW_LOAN, dueDate: '04-12-2026' })).status, 400);
  assert.strictEqual((await request(app).put('/loans/x').send({ status: 'LOST' })).status, 400);
  assert.strictEqual((await request(app).put('/loans/nope').send({ notes: 'x' })).status, 404);
  assert.strictEqual((await request(app).delete('/loans/nope')).status, 404);
  assert.strictEqual((await request(app).get('/unknown')).status, 404);
  const bad = await request(app).post('/loans').set('Content-Type', 'application/json').send('{bad json');
  assert.strictEqual(bad.status, 400);
});
