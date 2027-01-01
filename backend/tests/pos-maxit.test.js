// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027.

import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import { api, login, authHeader, cleanup } from './helpers/testApp.js';
import { isPrivateLanIpv4, printingService } from '../src/modules/printing/printing.service.js';

after(cleanup);

const PNG_1PX =
  'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

test('PATCH /settings — ตั้งเบอร์ร้าน โลโก้ และข้อความท้ายใบเสร็จ แล้วอ่านกลับได้ ล้างด้วย "" ได้', async () => {
  const { token } = await login('admin', 'admin123');

  const res = await api()
    .patch('/api/v1/settings')
    .set(authHeader(token))
    .send({ storePhone: '089-600-8999', storeLogo: PNG_1PX, receiptFooter: 'ขอบคุณที่ใช้บริการ' });

  assert.equal(res.status, 200);
  assert.equal(res.body.data.storePhone, '089-600-8999');
  assert.equal(res.body.data.storeLogo, PNG_1PX);
  assert.equal(res.body.data.receiptFooter, 'ขอบคุณที่ใช้บริการ');

  const cleared = await api()
    .patch('/api/v1/settings')
    .set(authHeader(token))
    .send({ storeLogo: '' });
  assert.equal(cleared.status, 200);
  assert.equal(cleared.body.data.storeLogo, '');
  assert.equal(cleared.body.data.storePhone, '089-600-8999');
});

test('PATCH /settings — โลโก้ที่ไม่ใช่รูป data URL ถูกปฏิเสธ', async () => {
  const { token } = await login('admin', 'admin123');
  const res = await api()
    .patch('/api/v1/settings')
    .set(authHeader(token))
    .send({ storeLogo: 'https://example.com/logo.png' });
  assert.notEqual(res.status, 200);
});

test('GET /settings/public-profile — เปิดได้โดยไม่ login และให้แค่ชื่อร้านกับโลโก้', async () => {
  const res = await api().get('/api/v1/settings/public-profile');
  assert.equal(res.status, 200);
  assert.deepEqual(Object.keys(res.body.data).sort(), ['storeLogo', 'storeName']);
});

test('isPrivateLanIpv4 — รับเฉพาะวงแลนส่วนตัว', () => {
  for (const ok of ['192.168.1.50', '10.0.0.9', '172.16.0.1', '172.31.255.254']) {
    assert.equal(isPrivateLanIpv4(ok), true, ok);
  }
  for (const bad of ['127.0.0.1', '8.8.8.8', '172.32.0.1', '169.254.1.1', 'printer.local', '']) {
    assert.equal(isPrivateLanIpv4(bad), false, bad);
  }
});

test('POST /printing/send — ส่งต่อคำสั่งพิมพ์ไปเครื่องพิมพ์ในวงแลน', async () => {
  const sent = [];
  const previous = printingService.setTransportForTests(async (host, port, bytes) => {
    sent.push({ host, port, text: bytes.toString('utf8') });
  });
  try {
    const { token } = await login('cashier', 'cashier123');
    const res = await api()
      .post('/api/v1/printing/send')
      .set(authHeader(token))
      .send({ host: '192.168.1.50', port: 9100, data: Buffer.from('hello').toString('base64') });

    assert.equal(res.status, 200);
    assert.deepEqual(sent, [{ host: '192.168.1.50', port: 9100, text: 'hello' }]);
  } finally {
    printingService.setTransportForTests(previous);
  }
});

test('POST /printing/send — ไม่ส่งออกนอกวงแลน พอร์ตแปลก หรือเมื่อไม่ได้ login', async () => {
  const { token } = await login('cashier', 'cashier123');
  const data = Buffer.from('x').toString('base64');

  const outside = await api()
    .post('/api/v1/printing/send')
    .set(authHeader(token))
    .send({ host: '8.8.8.8', port: 9100, data });
  assert.equal(outside.status, 400);

  const port = await api()
    .post('/api/v1/printing/send')
    .set(authHeader(token))
    .send({ host: '192.168.1.50', port: 22, data });
  assert.equal(port.status, 400);

  const anonymous = await api()
    .post('/api/v1/printing/send')
    .send({ host: '192.168.1.50', port: 9100, data });
  assert.equal(anonymous.status, 401);
});

test('POST /printing/send — เครื่องพิมพ์ไม่ตอบ ได้ 502 พร้อมข้อความ', async () => {
  const previous = printingService.setTransportForTests(async () => {
    throw new Error('ECONNREFUSED');
  });
  try {
    const { token } = await login('cashier', 'cashier123');
    const res = await api()
      .post('/api/v1/printing/send')
      .set(authHeader(token))
      .send({ host: '192.168.1.60', port: 9100, data: Buffer.from('x').toString('base64') });
    assert.equal(res.status, 502);
    assert.match(res.body.error?.message ?? res.body.message ?? '', /192\.168\.1\.60:9100/);
  } finally {
    printingService.setTransportForTests(previous);
  }
});
