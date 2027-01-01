// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales before a shop goes live.

import { Router } from 'express';
import { z } from 'zod';
import { authenticate, authorize } from '../../middlewares/auth.js';
import { validate } from '../../middlewares/validate.js';
import { asyncHandler } from '../../core/asyncHandler.js';
import { ok } from '../../core/response.js';
import { CLEAR_SALES_CONFIRMATION, testSalesService } from './test-sales.service.js';

const clearSchema = z.object({
  confirm: z.literal(CLEAR_SALES_CONFIRMATION, 'พิมพ์คำยืนยันไม่ตรง'),
});

/** ล้างยอดทดสอบ — admin เท่านั้น ตรงกับปุ่มสำรองข้อมูล */
const router = Router();
router.use(authenticate, authorize('admin'));
router.get(
  '/summary',
  asyncHandler(async (_req, res) => ok(res, testSalesService.summary())),
);
router.post(
  '/clear',
  validate({ body: clearSchema }),
  asyncHandler(async (req, res) => ok(res, await testSalesService.clear(req.user))),
);

export default router;
