// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: queue board route.

import { Router } from 'express';
import { validate } from '../../middlewares/validate.js';
import { ApiError } from '../../core/ApiError.js';
import { createRateLimiter, rateLimit } from '../../core/rateLimit.js';
import { tableRepository } from '../tables/table.repository.js';
import { publicOrderController } from './public-order.controller.js';
import { qrTokenParamSchema, addPublicItemsSchema } from './public-order.schema.js';

// ไม่มี authenticate เลยทั้งไฟล์นี้โดยตั้งใจ (ดู docs/tickets/17-qr-self-order.md) — ลูกค้าสแกน QR
// ที่โต๊ะแล้วสั่งเองได้โดยไม่ต้อง login เลย ความปลอดภัยอยู่ที่ qrToken (สุ่มไม่ซ้ำต่อโต๊ะ) แทน
const router = Router();

// จำกัดเฉพาะ endpoint ที่เขียนข้อมูล (เพิ่มรายการ) — endpoint อ่านอย่างเดียวไม่ต้องจำกัด เพราะ
// เมนู/หน้าโต๊ะรีเฟรชบ่อยได้ตามปกติ ไม่ได้เปลี่ยนสถานะอะไร
// ต่อโต๊ะ: นับเฉพาะ qrToken ที่มีอยู่จริง (ตรวจรูปแบบก่อนด้วย validate) ต่อเครื่อง: กันเครื่องเดียวยิงหลายโต๊ะ
const tableLimiter = createRateLimiter({ windowMs: 5 * 60 * 1000, max: 30, maxKeys: 2_000 });
const addItemsPerTable = (req, _res, next) => {
  const { qrToken } = req.params;
  if (!tableRepository.findByQrToken(qrToken)) return next();
  return tableLimiter.hit(qrToken) ? next(ApiError.tooManyRequests()) : next();
};
const addItemsPerClient = rateLimit({
  windowMs: 5 * 60 * 1000,
  max: 60,
  keyFn: (req) => req.ip ?? 'unknown',
});

router.get(
  '/tables/:qrToken',
  validate({ params: qrTokenParamSchema }),
  publicOrderController.getTable,
);
router.get(
  '/tables/:qrToken/menu',
  validate({ params: qrTokenParamSchema }),
  publicOrderController.getMenu,
);
// POS MaxIT: จอเรียกคิว (app/web/queue.html) ถามทุก 3 วินาที — ได้แค่เลขคิวของวันนี้กับชื่อร้าน
// จำกัดต่อเครื่องกว้าง ๆ กันเครื่องเดียวยิงถี่ผิดปกติ (จอเดียวถาม 20 ครั้ง/นาที)
const queueBoardPerClient = rateLimit({
  windowMs: 60 * 1000,
  max: 120,
  keyFn: (req) => req.ip ?? 'unknown',
});
router.get('/queue-board', queueBoardPerClient, publicOrderController.queueBoard);

router.post(
  '/tables/:qrToken/items',
  validate({ params: qrTokenParamSchema, body: addPublicItemsSchema }),
  addItemsPerClient,
  addItemsPerTable,
  publicOrderController.addItems,
);

export default router;
