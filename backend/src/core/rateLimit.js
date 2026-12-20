// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import { ApiError } from './ApiError.js';

/**
 * ตัวนับแบบ fixed-window เก็บในหน่วยความจำ (เขียนเองแทนพึ่ง express-rate-limit เพราะโจทย์เล็ก —
 * หลักเดียวกับ `Result<T>`/PromptPay TLV ดู docs/DECISIONS.md #3) ใช้ได้กับเซิร์ฟเวอร์ instance เดียว
 * (ตามที่โปรเจกต์นี้ deploy จริง) ถ้าขยายเป็นหลาย instance ต้องย้าย state ไป Redis หรือเทียบเท่า
 *
 * แต่ละตัวมี Map ของตัวเอง ล้างคีย์ที่หมดหน้าต่างเวลาแล้วเป็นระยะ และจำกัดจำนวนคีย์สูงสุด ([maxKeys])
 * หน่วยความจำจึงมีเพดานเสมอไม่ว่าคีย์จะมาจากอะไร
 */
export const createRateLimiter = ({ windowMs, max, maxKeys = 10_000, now = Date.now }) => {
  const buckets = new Map();
  let lastSweep = now();

  const sweep = (time) => {
    for (const [key, bucket] of buckets) {
      if (time - bucket.start > windowMs) buckets.delete(key);
    }
    lastSweep = time;
  };

  const current = (key, time) => {
    const bucket = buckets.get(key);
    if (!bucket || time - bucket.start > windowMs) return null;
    return bucket;
  };

  return {
    /** นับ 1 ครั้ง คืน true ถ้าเกินเพดานแล้ว */
    hit(key) {
      const time = now();
      if (time - lastSweep > windowMs) sweep(time);
      const bucket = current(key, time);
      if (bucket) {
        bucket.count += 1;
        return bucket.count > max;
      }
      if (buckets.size >= maxKeys) {
        sweep(time);
        // ยังเต็ม = มีคีย์ใหม่เข้ามาถี่ผิดปกติ ทิ้งคีย์ที่เก่าที่สุด (Map เรียงตามลำดับที่ใส่)
        if (buckets.size >= maxKeys) buckets.delete(buckets.keys().next().value);
      }
      buckets.set(key, { start: time, count: 1 });
      return max < 1;
    },
    /** เกินเพดานอยู่หรือไม่ โดยไม่นับเพิ่ม */
    isLimited(key) {
      const bucket = current(key, now());
      return Boolean(bucket && bucket.count >= max);
    },
    reset(key) {
      buckets.delete(key);
    },
    get size() {
      return buckets.size;
    },
  };
};

export const rateLimit = ({ windowMs, max, keyFn, maxKeys }) => {
  const limiter = createRateLimiter({ windowMs, max, maxKeys });
  return (req, _res, next) => {
    if (limiter.hit(keyFn(req))) return next(ApiError.tooManyRequests());
    return next();
  };
};

export default rateLimit;
