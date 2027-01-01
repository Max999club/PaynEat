// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: print relay route.

import { Router } from 'express';
import { z } from 'zod';
import { authenticate, authorize } from '../../middlewares/auth.js';
import { validate } from '../../middlewares/validate.js';
import { rateLimit } from '../../core/rateLimit.js';
import { asyncHandler } from '../../core/asyncHandler.js';
import { ok } from '../../core/response.js';
import { printingService } from './printing.service.js';

// ใบเสร็จ 80 มม. ที่มีโลโก้เป็นภาพ raster ราว 20–60 KB — เผื่อไว้ 256 KB หลัง base64
const sendSchema = z.object({
  host: z.string().trim().min(7).max(15),
  port: z.number().int(),
  data: z
    .string()
    .min(1)
    .max(256_000)
    .regex(/^[A-Za-z0-9+/=]+$/),
});

// หน้าเว็บบนมือถือ/แท็บเล็ตเปิด TCP ไปเครื่องพิมพ์เองไม่ได้ จึงส่งคำสั่ง ESC/POS ที่แอปสร้างแล้ว
// มาให้เครื่องแม่ข่ายส่งต่อไปเครื่องพิมพ์ LAN ในร้านแทน (POS MaxIT)
const router = Router();

router.post(
  '/send',
  authenticate,
  authorize('admin', 'manager', 'cashier', 'waiter', 'kitchen'),
  rateLimit({ windowMs: 60 * 1000, max: 60, keyFn: (req) => String(req.user?.id ?? req.ip) }),
  validate({ body: sendSchema }),
  asyncHandler(async (req, res) => ok(res, await printingService.send(req.body))),
);

export default router;
