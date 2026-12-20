// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import test, { after, afterEach, before } from 'node:test';
import assert from 'node:assert/strict';
import { api, login, authHeader, cleanup } from './helpers/testApp.js';
import { setMailTransportForTests } from '../src/core/mailer.js';
import { dailySummaryService } from '../src/modules/daily-summary/daily-summary.service.js';
import { settingsRepository } from '../src/modules/settings/settings.repository.js';
import { storeClock } from '../src/modules/settings/storeClock.js';

// สรุปยอดประจำวันทางอีเมล (docs/DECISIONS.md #105)

const fakeTransport = ({ fail = false } = {}) => {
  const sent = [];
  return {
    sent,
    sendMail: async (message) => {
      if (fail) throw new Error('421 try again later');
      sent.push(message);
      return { messageId: `<summary-${sent.length}@payneat.local>` };
    },
  };
};

let admin;
let manager;
let cashier;

const patch = (token, body) => api().patch('/api/v1/settings').set(authHeader(token)).send(body);
const sendNow = (token) =>
  api().post('/api/v1/settings/daily-summary/send').set(authHeader(token)).send({});

before(async () => {
  admin = await login('admin', 'admin123');
  manager = await login('manager', 'manager123');
  cashier = await login('cashier', 'cashier123');
});

afterEach(async () => {
  setMailTransportForTests(null);
  dailySummaryService.resetForTests();
  settingsRepository.set('daily_summary_last_sent', '');
  await patch(admin.token, { dailySummaryEmail: '', dailySummaryTime: '23:00' });
});

after(cleanup);

// เวลา UTC ที่นาฬิการ้าน (Asia/Bangkok, UTC+7 ไม่มีเวลาออมแสง) อ่านได้ `hh:mm` ของวันที่ 2026-05-10
const bangkok = (hhmm) => new Date(`2026-05-10T${hhmm}:00+07:00`);

test('ตั้งอีเมลและเวลาส่งได้ ค่าเริ่มต้นคือไม่ส่ง เวลา 23:00', async () => {
  const before = await api().get('/api/v1/settings').set(authHeader(admin.token));
  assert.equal(before.body.data.dailySummaryEmail, '');
  assert.equal(before.body.data.dailySummaryTime, '23:00');

  const res = await patch(manager.token, {
    dailySummaryEmail: 'owner@example.com, partner@example.com',
    dailySummaryTime: '22:30',
  });
  assert.equal(res.status, 200);
  assert.equal(res.body.data.dailySummaryEmail, 'owner@example.com, partner@example.com');
  assert.equal(res.body.data.dailySummaryTime, '22:30');
});

test('อีเมลหรือเวลาผิดรูปแบบได้ 422 และพนักงานทั่วไปแก้ไม่ได้', async () => {
  assert.equal((await patch(admin.token, { dailySummaryEmail: 'not-an-email' })).status, 422);
  assert.equal((await patch(admin.token, { dailySummaryTime: '25:00' })).status, 422);
  assert.equal((await patch(admin.token, { dailySummaryTime: '9:00' })).status, 422);
  assert.equal((await patch(cashier.token, { dailySummaryEmail: 'a@example.com' })).status, 403);
});

test('ปุ่มส่งทดสอบ: ยังไม่ตั้งอีเมลได้ 400, แคชเชียร์ได้ 403, ตั้งแล้วส่งข้อความอ่านง่าย', async () => {
  const transport = fakeTransport();
  setMailTransportForTests(transport);

  assert.equal((await sendNow(admin.token)).status, 400);
  assert.equal((await sendNow(cashier.token)).status, 403);

  await patch(admin.token, { dailySummaryEmail: 'owner@example.com' });
  const res = await sendNow(manager.token);
  assert.equal(res.status, 200);
  assert.equal(res.body.data.to, 'owner@example.com');
  assert.equal(res.body.data.date, storeClock.today());

  assert.equal(transport.sent.length, 1);
  const [mail] = transport.sent;
  assert.equal(mail.to, 'owner@example.com');
  assert.match(mail.subject, /^\[PaynEat\] สรุปยอด .+ \d{4}-\d{2}-\d{2}: [\d,]+\.\d{2} บาท$/);
  assert.match(mail.text, /ยอดขายสุทธิ: [\d,]+\.\d{2} บาท/);
  assert.match(mail.text, /จำนวนบิล: \d+ บิล/);
  assert.match(mail.text, /แยกตามช่องทางชำระเงิน:/);
  assert.match(mail.text, /เมนูขายดี 5 อันดับ:/);
  // ปุ่มทดสอบไม่นับเป็นรอบอัตโนมัติ — คืนนี้ยังส่งตามเวลาเหมือนเดิม
  assert.equal(settingsRepository.get('daily_summary_last_sent') || null, null);
});

test('ตัวตั้งเวลาส่งครั้งเดียวต่อวันหลังถึงเวลาที่ตั้ง', async () => {
  const transport = fakeTransport();
  setMailTransportForTests(transport);
  await patch(admin.token, { dailySummaryEmail: 'owner@example.com', dailySummaryTime: '22:00' });

  assert.equal(await dailySummaryService.tick(bangkok('21:59')), null);
  assert.equal(transport.sent.length, 0);

  assert.equal(await dailySummaryService.tick(bangkok('22:00')), '2026-05-10');
  assert.equal(transport.sent.length, 1);
  assert.match(transport.sent[0].text, /วันที่ 2026-05-10/);
  assert.equal(settingsRepository.get('daily_summary_last_sent'), '2026-05-10');

  // นาทีต่อๆ ไปของวันเดียวกันไม่ส่งซ้ำ
  assert.equal(await dailySummaryService.tick(bangkok('22:01')), null);
  assert.equal(await dailySummaryService.tick(bangkok('23:59')), null);
  assert.equal(transport.sent.length, 1);

  // วันถัดไปส่งใหม่
  const nextDay = new Date('2026-05-11T22:05:00+07:00');
  assert.equal(await dailySummaryService.tick(nextDay), '2026-05-11');
  assert.equal(transport.sent.length, 2);
});

test('ไม่ตั้งอีเมลไว้ ตัวตั้งเวลาไม่ส่งอะไร', async () => {
  const transport = fakeTransport();
  setMailTransportForTests(transport);
  assert.equal(await dailySummaryService.tick(bangkok('23:30')), null);
  assert.equal(transport.sent.length, 0);
});

test('ส่งไม่สำเร็จ รอ 15 นาทีแล้วลองใหม่ ไม่จดว่าส่งแล้ว', async () => {
  setMailTransportForTests(fakeTransport({ fail: true }));
  await patch(admin.token, { dailySummaryEmail: 'owner@example.com', dailySummaryTime: '22:00' });

  assert.equal(await dailySummaryService.tick(bangkok('22:00')), null);
  assert.equal(settingsRepository.get('daily_summary_last_sent') || null, null);

  const transport = fakeTransport();
  setMailTransportForTests(transport);
  assert.equal(await dailySummaryService.tick(bangkok('22:10')), null);
  assert.equal(transport.sent.length, 0);
  assert.equal(await dailySummaryService.tick(bangkok('22:15')), '2026-05-10');
  assert.equal(transport.sent.length, 1);
});
