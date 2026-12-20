// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import bcrypt from 'bcryptjs';
import { randomBytes } from 'node:crypto';

// SEED_PROFILE=shop — ชุดเริ่มต้นของร้านจริงจากตัวติดตั้ง deploy/shop/ ไม่ใช้ helpers/testApp.js เพราะต้องการ
// ฐานข้อมูลว่างและ env ของตัวเอง (เหมือน seed-production-safety.test.js)
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const dbFile = path.join(root, `data/test-seed-shop-${process.pid}-${Date.now()}.sqlite`);

process.env.JWT_SECRET = randomBytes(32).toString('hex');
process.env.DATABASE_FILE = dbFile;
process.env.NODE_ENV = 'production';
process.env.SEED_PROFILE = 'shop';

after(() => {
  for (const suffix of ['', '-wal', '-shm']) {
    const file = `${dbFile}${suffix}`;
    if (fs.existsSync(file)) fs.rmSync(file);
  }
});

const PASSWORDS = {
  SEED_ADMIN_PASSWORD: 'shop-admin-pw-123',
  SEED_MANAGER_PASSWORD: 'shop-manager-pw-123',
  SEED_WAITER1_PASSWORD: 'shop-waiter1-pw',
  SEED_WAITER2_PASSWORD: 'shop-waiter2-pw',
  SEED_KITCHEN_PASSWORD: 'shop-kitchen-pw',
  SEED_CASHIER_PASSWORD: 'shop-cashier-pw',
};

test('shop profile ไม่ยอมสร้างบัญชีถ้ายังไม่ได้ตั้งรหัสผ่านครบ', async () => {
  const { seed } = await import('../src/db/seed.js');
  assert.throws(() => seed(), /SEED_ADMIN_PASSWORD/);
});

test('shop profile สร้างบัญชีด้วยรหัสของร้าน สาขาเดียว และโต๊ะ 10 ตัว โดยไม่มีข้อมูลเดโม', async () => {
  Object.assign(process.env, PASSWORDS);
  const { seed } = await import('../src/db/seed.js');
  const db = seed();

  const admin = db.prepare('SELECT password_hash FROM users WHERE username = ?').get('admin');
  assert.equal(bcrypt.compareSync('shop-admin-pw-123', admin.password_hash), true);
  assert.equal(bcrypt.compareSync('admin123', admin.password_hash), false);
  assert.equal(db.prepare('SELECT COUNT(*) AS c FROM users').get().c, 6);

  const branches = db.prepare('SELECT code FROM branches').all();
  assert.deepEqual(
    branches.map((b) => b.code),
    ['MAIN'],
  );
  assert.equal(db.prepare('SELECT COUNT(*) AS c FROM dining_tables').get().c, 10);
  assert.ok(db.prepare('SELECT COUNT(*) AS c FROM categories').get().c > 0);

  // ข้อมูลปลอมของเดโมต้องไม่มี: เมนู ลูกค้า เลขผู้เสียภาษี และกะที่เปิดค้าง
  assert.equal(db.prepare('SELECT COUNT(*) AS c FROM menu_items').get().c, 0);
  assert.equal(db.prepare('SELECT COUNT(*) AS c FROM customers').get().c, 0);
  assert.equal(db.prepare('SELECT COUNT(*) AS c FROM shifts').get().c, 0);
  assert.equal(db.prepare("SELECT 1 FROM settings WHERE key = 'store_tax_id'").get(), undefined);

  // พนักงานที่ไม่ใช่ admin อยู่ในสาขาเดียว จึงไม่เจอหน้าเลือกสาขาตอนล็อกอิน
  const memberships = db.prepare('SELECT COUNT(DISTINCT user_id) AS c FROM user_branches').get().c;
  assert.equal(memberships, 5);
});

test('shop profile รันซ้ำได้ ไม่สร้างข้อมูลซ้ำ', async () => {
  const { seed } = await import('../src/db/seed.js');
  const db = seed();
  assert.equal(db.prepare('SELECT COUNT(*) AS c FROM users').get().c, 6);
  assert.equal(db.prepare('SELECT COUNT(*) AS c FROM dining_tables').get().c, 10);
});
