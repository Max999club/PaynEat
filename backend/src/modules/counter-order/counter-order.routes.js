// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR ordering.

import { Router } from 'express';
import { authenticate, authorize } from '../../middlewares/auth.js';
import { validate } from '../../middlewares/validate.js';
import { ApiError } from '../../core/ApiError.js';
import { createRateLimiter, rateLimit } from '../../core/rateLimit.js';
import { counterOrderController } from './counter-order.controller.js';
import {
  counterTicketParamSchema,
  counterTokenParamSchema,
  createCounterOrderSchema,
} from './counter-order.schema.js';

/**
 * QR หน้าร้าน (app/web/counter.html) — ลูกค้าเปิดได้โดยไม่ต้อง login เหมือน QR ที่โต๊ะ
 * ความปลอดภัยอยู่ที่ token สุ่มของร้าน, บิลที่ลูกค้าสั่งไม่เข้าครัวจนแคชเชียร์รับเงิน และตัวจำกัดจำนวนครั้ง
 */
export const counterPublicRouter = Router();

// สั่งได้ 5 บิลต่อเครื่องใน 10 นาที และรวมทั้งร้าน 60 บิลใน 10 นาที
const orderPerClient = rateLimit({
  windowMs: 10 * 60 * 1000,
  max: 5,
  keyFn: (req) => req.ip ?? 'unknown',
});
const storeLimiter = createRateLimiter({ windowMs: 10 * 60 * 1000, max: 60, maxKeys: 10 });
const orderPerStore = (_req, _res, next) =>
  storeLimiter.hit('counter') ? next(ApiError.tooManyRequests()) : next();
// หน้าบัตรคิวถามสถานะทุก 4 วินาที
const ticketPerClient = rateLimit({
  windowMs: 60 * 1000,
  max: 120,
  keyFn: (req) => req.ip ?? 'unknown',
});

counterPublicRouter.get(
  '/orders/:ticket',
  ticketPerClient,
  validate({ params: counterTicketParamSchema }),
  counterOrderController.getTicket,
);
counterPublicRouter.get(
  '/:token',
  validate({ params: counterTokenParamSchema }),
  counterOrderController.getInfo,
);
counterPublicRouter.get(
  '/:token/menu',
  validate({ params: counterTokenParamSchema }),
  counterOrderController.getMenu,
);
counterPublicRouter.post(
  '/:token/orders',
  validate({ params: counterTokenParamSchema, body: createCounterOrderSchema }),
  orderPerClient,
  orderPerStore,
  counterOrderController.createOrder,
);

/** ผู้ดูแลและผู้จัดการดูหรือเปลี่ยน QR หน้าร้าน ที่หน้าตั้งค่า */
export const counterAdminRouter = Router();
counterAdminRouter.use(authenticate, authorize('admin', 'manager'));
counterAdminRouter.get('/', counterOrderController.getToken);
counterAdminRouter.post('/regenerate', counterOrderController.regenerateToken);
