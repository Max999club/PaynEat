// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: QR address setting.

import test, { after } from 'node:test';
import assert from 'node:assert/strict';

process.env.SHOP_LAN_ADDRESSES = '10.52.236.229, 192.168.1.27,not-an-ip,300.1.1.1';
const { api, login, authHeader, cleanup } = await import('./helpers/testApp.js');

after(cleanup);

test('ที่อยู่ของ QR: เห็นเลขเครื่องในวง LAN ตั้งเองได้ และล้างกลับเป็นให้แอปเลือก', async () => {
  const admin = await login('admin', 'admin123');
  const cashier = await login('cashier', 'cashier123');

  const first = await api().get('/api/v1/counter-qr/address').set(authHeader(admin.token));
  assert.equal(first.status, 200);
  assert.deepEqual(first.body.data, {
    baseUrl: null,
    lanAddresses: ['10.52.236.229', '192.168.1.27'],
  });

  const forCashier = await api().get('/api/v1/counter-qr/address').set(authHeader(cashier.token));
  assert.equal(forCashier.status, 200);
  const denied = await api()
    .put('/api/v1/counter-qr/address')
    .set(authHeader(cashier.token))
    .send({ baseUrl: 'http://192.168.1.27:8080' });
  assert.equal(denied.status, 403);
  assert.equal((await api().get('/api/v1/counter-qr').set(authHeader(cashier.token))).status, 403);

  const bad = await api()
    .put('/api/v1/counter-qr/address')
    .set(authHeader(admin.token))
    .send({ baseUrl: 'javascript:alert(1)' });
  assert.equal(bad.status, 422);

  const saved = await api()
    .put('/api/v1/counter-qr/address')
    .set(authHeader(admin.token))
    .send({ baseUrl: 'http://192.168.1.27:8080' });
  assert.equal(saved.status, 200);
  assert.equal(saved.body.data.baseUrl, 'http://192.168.1.27:8080/');

  const cleared = await api()
    .put('/api/v1/counter-qr/address')
    .set(authHeader(admin.token))
    .send({ baseUrl: '' });
  assert.equal(cleared.status, 200);
  assert.equal(cleared.body.data.baseUrl, null);
});
