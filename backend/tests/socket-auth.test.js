// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import test, { after, before } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { io as connect } from 'socket.io-client';
import { app, api, login, authHeader, cleanup } from './helpers/testApp.js';
import { initSocket, closeSocket } from '../src/realtime/socket.js';

// การเชื่อมต่อสด (socket.io) ต้องตรวจบัญชีด้วยกฎเดียวกับ REST: สถานะบัญชีและสิทธิ์จากฐานข้อมูล
let server;
let baseUrl;

before(async () => {
  server = http.createServer(app);
  initSocket(server);
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  closeSocket();
  await new Promise((resolve) => server.close(resolve));
  cleanup();
});

/** ต่อแล้วรอผล: 'connected' พร้อมข้อมูลห้อง หรือข้อความ error ของการปฏิเสธ */
const tryConnect = (token) =>
  new Promise((resolve) => {
    const socket = connect(baseUrl, {
      transports: ['websocket'],
      auth: { token },
      reconnection: false,
    });
    socket.on('connected', (payload) => resolve({ ok: true, socket, payload }));
    socket.on('connect_error', (error) => {
      socket.close();
      resolve({ ok: false, message: error.message });
    });
  });

test('บัญชีที่ใช้งานอยู่ต่อได้ และได้ห้องตามบทบาทจากฐานข้อมูล', async () => {
  const { token } = await login('kitchen', 'kitchen123');
  const result = await tryConnect(token);
  assert.equal(result.ok, true);
  assert.deepEqual(result.payload.rooms, ['room:kitchen']);
  result.socket.close();
});

test('token ที่ยังไม่ได้เลือกสาขาต่อไม่ได้', async () => {
  const body = await login('waiter2', 'waiter123');
  assert.ok(body.pendingToken, 'waiter2 มีสองสาขาจึงต้องได้ token รอเลือกสาขา');
  const result = await tryConnect(body.pendingToken);
  assert.equal(result.ok, false);
});

test(
  'ปิดบัญชีแล้ว เครื่องที่ต่ออยู่ถูกตัด และ token เดิมต่อใหม่ไม่ได้',
  { timeout: 10_000 },
  async () => {
    const admin = await login('admin', 'admin123');
    const cashier = await login('cashier', 'cashier123');
    const live = await tryConnect(cashier.token);
    assert.equal(live.ok, true);

    const disconnected = new Promise((resolve) => live.socket.on('disconnect', resolve));
    const res = await api()
      .patch(`/api/v1/users/${cashier.user.id}`)
      .set(authHeader(admin.token))
      .send({ isActive: false });
    assert.equal(res.status, 200);
    await disconnected;

    const again = await tryConnect(cashier.token);
    assert.equal(again.ok, false);

    await api()
      .patch(`/api/v1/users/${cashier.user.id}`)
      .set(authHeader(admin.token))
      .send({ isActive: true });
  },
);

test('เปลี่ยนบทบาทแล้ว ต่อใหม่ได้ห้องตามบทบาทใหม่ ไม่ใช่ตามที่ฝังใน token', async () => {
  const admin = await login('admin', 'admin123');
  const waiter = await login('waiter1', 'waiter123');
  const res = await api()
    .patch(`/api/v1/users/${waiter.user.id}`)
    .set(authHeader(admin.token))
    .send({ role: 'kitchen' });
  assert.equal(res.status, 200);

  const result = await tryConnect(waiter.token);
  assert.equal(result.ok, true);
  assert.deepEqual(result.payload.rooms, ['room:kitchen']);
  result.socket.close();
});
