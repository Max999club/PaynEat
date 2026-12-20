// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import { api, cleanup } from './helpers/testApp.js';

after(cleanup);

const attempt = (username, password) =>
  api().post('/api/v1/auth/login').send({ username, password });

test('ล็อกอินผิด 5 ครั้งจากเครื่องเดียวกัน ครั้งต่อไปได้ 429 แม้รหัสถูก', async () => {
  for (let i = 0; i < 5; i += 1) {
    const res = await attempt('manager', `wrong-${i}`);
    assert.equal(res.status, 401);
  }
  const blocked = await attempt('manager', 'manager123');
  assert.equal(blocked.status, 429);
});

test('การจำกัดเป็นรายชื่อผู้ใช้ บัญชีอื่นยังล็อกอินได้ตามปกติ', async () => {
  const res = await attempt('cashier', 'cashier123');
  assert.equal(res.status, 200);
});

test('ล็อกอินถูกแล้วล้างตัวนับ ผิดต่ออีกไม่กี่ครั้งยังไม่ถูกจำกัด', async () => {
  for (let i = 0; i < 4; i += 1) await attempt('kitchen', `wrong-${i}`);
  assert.equal((await attempt('kitchen', 'kitchen123')).status, 200);
  for (let i = 0; i < 4; i += 1) {
    assert.equal((await attempt('kitchen', `wrong-again-${i}`)).status, 401);
  }
  assert.equal((await attempt('kitchen', 'kitchen123')).status, 200);
});

test('ชื่อผู้ใช้ตัวพิมพ์ใหญ่เล็กต่างกันนับรวมกัน', async () => {
  for (let i = 0; i < 5; i += 1) await attempt(i % 2 ? 'WAITER1' : 'waiter1', `wrong-${i}`);
  assert.equal((await attempt('waiter1', 'waiter123')).status, 429);
});
