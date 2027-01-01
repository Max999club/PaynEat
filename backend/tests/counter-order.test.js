// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR ordering.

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

let counterToken;
let menuItem;
let ticket;
let order;

test('ผู้ดูแลดู QR หน้าร้านได้ token เดิมทุกครั้ง พนักงานเสิร์ฟดูไม่ได้', async () => {
  const admin = await login('admin', 'admin123');
  const first = await get('/api/v1/counter-qr', admin.token);
  assert.equal(first.status, 200);
  counterToken = first.body.data.token;
  assert.match(counterToken, /^[0-9a-f-]{36}$/);
  const second = await get('/api/v1/counter-qr', admin.token);
  assert.equal(second.body.data.token, counterToken);

  const waiter = await login('waiter1', 'waiter123');
  assert.equal((await get('/api/v1/counter-qr', waiter.token)).status, 403);
  assert.equal((await api().get('/api/v1/counter-qr')).status, 401);
});

test('ลูกค้าเปิดหน้าร้านและเมนูได้โดยไม่ login เมนูไม่มีข้อมูลภายในของร้าน', async () => {
  const info = await api().get(`/api/v1/public/counter/${counterToken}`);
  assert.equal(info.status, 200);
  assert.ok(info.body.data.storeName);

  const menu = await api().get(`/api/v1/public/counter/${counterToken}/menu`);
  assert.equal(menu.status, 200);
  assert.ok(menu.body.data.items.length > 0);
  menuItem = menu.body.data.items.find((item) => item.optionGroups.length === 0);
  assert.ok(menuItem, 'ต้องมีเมนูที่ไม่มีตัวเลือกอย่างน้อย 1 อย่าง');
  for (const item of menu.body.data.items) {
    assert.equal(item.ingredients, undefined);
    assert.equal(item.barcode, undefined);
  }

  const wrong = await api().get('/api/v1/public/counter/00000000-0000-4000-8000-000000000000');
  assert.equal(wrong.status, 404);
});

test('ลูกค้าสั่งแล้วได้เลขคิว บิลรอชำระ ยังไม่เข้าครัวและไม่ขึ้นจอเรียกคิว', async () => {
  const res = await api()
    .post(`/api/v1/public/counter/${counterToken}/orders`)
    .send({ items: [{ menuItemId: menuItem.id, quantity: 2 }] });
  assert.equal(res.status, 201);
  ticket = res.body.data.ticket;
  assert.equal(res.body.data.stage, 'awaiting_payment');
  assert.ok(Number.isInteger(res.body.data.queueNumber));
  assert.ok(res.body.data.total > 0);

  const cashier = await login('cashier', 'cashier123');
  const orderId = Number(ticket.split('.')[0]);
  order = (await get(`/api/v1/orders/${orderId}`, cashier.token)).body.data;
  assert.equal(order.type, 'takeaway');
  assert.equal(order.status, 'open');
  assert.equal(order.queueNumber, res.body.data.queueNumber);

  const kitchen = await login('kitchen', 'kitchen123');
  const queue = await get('/api/v1/orders/kitchen/queue', kitchen.token);
  assert.equal(queue.body.data.filter((row) => row.orderId === order.id).length, 0);
  const board = (await api().get('/api/v1/public/queue-board')).body.data;
  assert.ok(!board.preparing.includes(order.queueNumber));
});

test('บัตรคิวเปลี่ยนขั้นเอง: รอชำระ → กำลังทำ → เสร็จแล้ว → รับแล้ว', async () => {
  const stage = async () => {
    const res = await api().get(`/api/v1/public/counter/orders/${ticket}`);
    assert.equal(res.status, 200);
    return res.body.data.stage;
  };
  assert.equal(await stage(), 'awaiting_payment');

  const [id, signature] = ticket.split('.');
  const forged = `${Number(id) + 1}.${signature}`;
  assert.equal((await api().get(`/api/v1/public/counter/orders/${forged}`)).status, 404);

  const cashier = await login('cashier', 'cashier123');
  const paid = await post('/api/v1/payments', cashier.token, {
    orderId: order.id,
    method: 'cash',
    amount: order.total,
    received: order.total,
  });
  assert.equal(paid.status, 201);
  assert.equal(await stage(), 'preparing');

  const kitchen = await login('kitchen', 'kitchen123');
  const queue = await get('/api/v1/orders/kitchen/queue', kitchen.token);
  assert.ok(queue.body.data.some((row) => row.orderId === order.id));

  const itemId = order.items[0].id;
  const setStatus = async (status) => {
    const url = `/api/v1/orders/${order.id}/items/${itemId}/status`;
    const res = await patch(url, kitchen.token, { status });
    assert.equal(res.status, 200);
  };
  await setStatus('cooking');
  await setStatus('ready');
  assert.equal(await stage(), 'ready');
  await setStatus('served');
  assert.equal(await stage(), 'picked_up');
});

test('เปลี่ยน QR ใหม่แล้ว QR เดิมสั่งไม่ได้ แต่บัตรคิวที่ออกไปแล้วยังดูได้', async () => {
  const admin = await login('admin', 'admin123');
  const res = await post('/api/v1/counter-qr/regenerate', admin.token);
  assert.equal(res.status, 200);
  assert.notEqual(res.body.data.token, counterToken);

  const old = await api()
    .post(`/api/v1/public/counter/${counterToken}/orders`)
    .send({ items: [{ menuItemId: menuItem.id, quantity: 1 }] });
  assert.equal(old.status, 404);
  assert.equal((await api().get(`/api/v1/public/counter/orders/${ticket}`)).status, 200);
  counterToken = res.body.data.token;
});

test('กันแกล้งสั่ง: เครื่องละ 5 บิลใน 10 นาที และบรรทัดละไม่เกิน 20 ชิ้น', async () => {
  const send = (quantity) =>
    api()
      .post(`/api/v1/public/counter/${counterToken}/orders`)
      .send({ items: [{ menuItemId: menuItem.id, quantity }] });

  assert.equal((await send(21)).status, 422);
  // นับไปแล้ว 2 ครั้ง: บิลแรกของไฟล์นี้ และครั้งที่ส่งด้วย QR เดิม (บิลที่ผิดรูปแบบไม่ถูกนับ)
  for (let i = 0; i < 3; i += 1) assert.equal((await send(1)).status, 201);
  assert.equal((await send(1)).status, 429);
});
