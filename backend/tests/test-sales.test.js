// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales.

import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import { api, login, authHeader, cleanup } from './helpers/testApp.js';

after(cleanup);

const get = (url, token) => api().get(url).set(authHeader(token));
const post = (url, token, body) =>
  api()
    .post(url)
    .set(authHeader(token))
    .send(body ?? {});

test('ล้างยอดทดสอบ: admin เท่านั้น ต้องพิมพ์ยืนยัน ลบเฉพาะยอดขาย เมนูและพนักงานอยู่ครบ', async () => {
  const admin = await login('admin', 'admin123');
  const waiter = await login('waiter1', 'waiter123');
  const cashier = await login('cashier', 'cashier123');

  const menuItem = (await get('/api/v1/menu-items?availableOnly=true&limit=1', waiter.token)).body
    .data[0];
  const created = await post('/api/v1/orders', waiter.token, {
    type: 'takeaway',
    items: [{ menuItemId: menuItem.id, quantity: 1 }],
  });
  assert.equal(created.status, 201);
  const order = created.body.data;
  const paid = await post('/api/v1/payments', cashier.token, {
    orderId: order.id,
    method: 'cash',
    amount: order.total,
    received: order.total,
  });
  assert.equal(paid.status, 201);

  const before = await get('/api/v1/test-sales/summary', admin.token);
  assert.equal(before.status, 200);
  assert.ok(before.body.data.orders >= 1);
  assert.ok(before.body.data.payments >= 1);
  const menuCount = (await get('/api/v1/menu-items?limit=200', admin.token)).body.data.length;
  const staffCount = (await get('/api/v1/users', admin.token)).body.data.length;

  assert.equal((await get('/api/v1/test-sales/summary', cashier.token)).status, 403);
  assert.equal(
    (await post('/api/v1/test-sales/clear', cashier.token, { confirm: 'ล้างยอดทดสอบ' })).status,
    403,
  );
  const wrong = await post('/api/v1/test-sales/clear', admin.token, { confirm: 'ล้าง' });
  assert.equal(wrong.status, 422);
  assert.ok((await get('/api/v1/test-sales/summary', admin.token)).body.data.orders >= 1);

  const cleared = await post('/api/v1/test-sales/clear', admin.token, { confirm: 'ล้างยอดทดสอบ' });
  assert.equal(cleared.status, 200);
  assert.equal(cleared.body.data.cleared.orders, before.body.data.orders);

  assert.deepEqual((await get('/api/v1/test-sales/summary', admin.token)).body.data, {
    orders: 0,
    payments: 0,
    shifts: 0,
  });
  assert.equal(
    (await get('/api/v1/menu-items?limit=200', admin.token)).body.data.length,
    menuCount,
  );
  assert.equal((await get('/api/v1/users', admin.token)).body.data.length, staffCount);
  assert.equal((await get(`/api/v1/orders/${order.id}`, admin.token)).status, 404);

  // ขายต่อได้ทันที เลขคิวเริ่ม 1 ใหม่
  const next = await post('/api/v1/orders', waiter.token, {
    type: 'takeaway',
    items: [{ menuItemId: menuItem.id, quantity: 1 }],
  });
  assert.equal(next.status, 201);
  assert.equal(next.body.data.queueNumber, 1);

  const logs = await get('/api/v1/audit-logs?limit=20', admin.token);
  assert.ok(logs.body.data.some((log) => log.action === 'sales.clear_test'));
});
