// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import test from 'node:test';
import assert from 'node:assert/strict';
import { createRateLimiter } from '../src/core/rateLimit.js';

test('เกินเพดานในหน้าต่างเวลาเดียวกันถูกจำกัด และพ้นหน้าต่างแล้วเริ่มนับใหม่', () => {
  let clock = 0;
  const limiter = createRateLimiter({ windowMs: 1000, max: 2, now: () => clock });
  assert.equal(limiter.hit('a'), false);
  assert.equal(limiter.hit('a'), false);
  assert.equal(limiter.hit('a'), true);
  assert.equal(limiter.isLimited('a'), true);
  clock = 1001;
  assert.equal(limiter.isLimited('a'), false);
  assert.equal(limiter.hit('a'), false);
});

test('คีย์ที่หมดหน้าต่างเวลาถูกล้างออก หน่วยความจำไม่โตตามจำนวนคีย์ที่เคยเห็น', () => {
  let clock = 0;
  const limiter = createRateLimiter({ windowMs: 1000, max: 5, now: () => clock });
  for (let i = 0; i < 500; i += 1) limiter.hit(`key-${i}`);
  assert.equal(limiter.size, 500);
  clock = 5000;
  limiter.hit('fresh');
  assert.equal(limiter.size, 1);
});

test('จำนวนคีย์ไม่เกิน maxKeys แม้คีย์ใหม่มาถี่ในหน้าต่างเดียว', () => {
  const limiter = createRateLimiter({ windowMs: 60_000, max: 5, maxKeys: 100, now: () => 0 });
  for (let i = 0; i < 10_000; i += 1) limiter.hit(`key-${i}`);
  assert.ok(limiter.size <= 100);
});
