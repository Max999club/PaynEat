// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: stand-and-wait shops (queue numbers).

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
const patch = (url, token, body) => api().patch(url).set(authHeader(token)).send(body);

const oneAvailableMenuItem = async (token) => {
  const res = await get('/api/v1/menu-items?availableOnly=true&limit=1', token);
  return res.body.data[0];
};

/** บิลกลับบ้าน: เปิด ส่งครัว แล้วเก็บเงินเต็มจำนวนทันที แบบร้านที่ให้ลูกค้าจ่ายตอนสั่ง */
const paidTakeaway = async (waiter, cashier, menuItem) => {
  const created = await post('/api/v1/orders', waiter.token, {
    type: 'takeaway',
    items: [{ menuItemId: menuItem.id, quantity: 1 }],
  });
  assert.equal(created.status, 201);
  const order = created.body.data;
  const sent = await post(`/api/v1/orders/${order.id}/send-to-kitchen`, waiter.token);
  assert.equal(sent.status, 200);
  const fresh = (await get(`/api/v1/orders/${order.id}`, cashier.token)).body.data;
  const paid = await post('/api/v1/payments', cashier.token, {
    orderId: order.id,
    method: 'cash',
    amount: fresh.total,
    received: fresh.total,
  });
  assert.equal(paid.status, 201);
  return fresh;
};

test('บิลกลับบ้านที่จ่ายก่อนทำยังอยู่บนจอครัว พร้อมเลขคิว', async () => {
  const waiter = await login('waiter1', 'waiter123');
  const cashier = await login('cashier', 'cashier123');
  const kitchen = await login('kitchen', 'kitchen123');
  const menuItem = await oneAvailableMenuItem(waiter.token);

  const order = await paidTakeaway(waiter, cashier, menuItem);
  const closed = (await get(`/api/v1/orders/${order.id}`, cashier.token)).body.data;
  assert.equal(closed.status, 'paid');

  const queue = await get('/api/v1/orders/kitchen/queue', kitchen.token);
  assert.equal(queue.status, 200);
  const item = queue.body.data.find((row) => row.orderId === order.id);
  assert.ok(item, 'รายการของบิลที่จ่ายแล้วต้องยังอยู่ในคิวครัว');
  assert.equal(item.queueNumber, order.queueNumber);
  assert.equal(item.orderType, 'takeaway');
});

test('จอเรียกคิว: กำลังทำ → เสร็จแล้ว → รับไปแล้วหายจากจอ และเปิดได้โดยไม่ login', async () => {
  const waiter = await login('waiter1', 'waiter123');
  const cashier = await login('cashier', 'cashier123');
  const kitchen = await login('kitchen', 'kitchen123');
  const menuItem = await oneAvailableMenuItem(waiter.token);

  const order = await paidTakeaway(waiter, cashier, menuItem);
  const itemId = order.items[0].id;
  const board = async () => {
    const res = await api().get('/api/v1/public/queue-board');
    assert.equal(res.status, 200);
    return res.body.data;
  };
  const setStatus = async (status) => {
    const url = `/api/v1/orders/${order.id}/items/${itemId}/status`;
    const res = await patch(url, kitchen.token, { status });
    assert.equal(res.status, 200);
  };

  let data = await board();
  assert.ok(data.storeName);
  assert.ok(data.preparing.includes(order.queueNumber));
  assert.ok(!data.ready.includes(order.queueNumber));

  await setStatus('cooking');
  await setStatus('ready');
  data = await board();
  assert.ok(data.ready.includes(order.queueNumber));
  assert.ok(!data.preparing.includes(order.queueNumber));

  await setStatus('served');
  data = await board();
  assert.ok(!data.ready.includes(order.queueNumber));
  assert.ok(!data.preparing.includes(order.queueNumber));
  assert.deepEqual(Object.keys(data).sort(), ['preparing', 'ready', 'storeName']);
});

test('จอเรียกคิวไม่แสดงบิลร่างที่ยังไม่ส่งครัว และไม่มีออเดอร์ทานที่ร้าน', async () => {
  const waiter = await login('waiter1', 'waiter123');
  const menuItem = await oneAvailableMenuItem(waiter.token);

  const draft = await post('/api/v1/orders', waiter.token, {
    type: 'takeaway',
    items: [{ menuItemId: menuItem.id, quantity: 1 }],
  });
  assert.equal(draft.status, 201);
  const data = (await api().get('/api/v1/public/queue-board')).body.data;
  assert.ok(!data.preparing.includes(draft.body.data.queueNumber));
  assert.ok(!data.ready.includes(draft.body.data.queueNumber));
});
