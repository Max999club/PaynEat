// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import { Router } from 'express';
import { z } from 'zod';
import { authenticate, authorize } from '../../middlewares/auth.js';
import { validate } from '../../middlewares/validate.js';
import { settingsController } from './settings.controller.js';
import { dailySummaryController } from '../daily-summary/daily-summary.controller.js';

const updateSettingsSchema = z
  .object({
    storeName: z.string().min(1).max(80).optional(),
    currency: z.string().min(1).max(8).optional(),
    vatRate: z.number().min(0).max(1).optional(),
    serviceChargeRate: z.number().min(0).max(1).optional(),
    vatIncluded: z.boolean().optional(),
    storeTaxId: z.string().trim().max(20).optional(),
    storeAddress: z.string().trim().max(500).optional(),
    storeBranch: z.string().trim().max(80).optional(),
    promptPayId: z.string().trim().max(20).optional(),
    // ขั้นต่ำ 0.01 บาทตรวจใน settings.service.js ให้ได้ข้อความที่บอกขั้นต่ำ (T15 #84)
    pointsEarnRateBaht: z.number().optional(),
    pointsRedeemValueBaht: z.number().optional(),
    // รูปแบบฉลากตาชั่ง (EAN-13 ขึ้นต้นด้วย 2 — ดู docs/tickets/19-barcode-scale.md): prefix 1–3 หลัก
    // + PLU 4–6 หลัก + น้ำหนักกรัม (หลักที่เหลือ ต้องได้ 4–6 หลัก) + check digit — ตรวจความยาวรวมที่นี่
    scaleLabelPrefix: z
      .string()
      .trim()
      .regex(/^2\d{0,2}$/, 'prefix ของฉลากตาชั่งต้องขึ้นต้นด้วย 2 และยาว 1–3 หลัก')
      .optional(),
    scaleLabelPluDigits: z.number().int().min(4).max(6).optional(),
    // ดอกเบี้ยผิดนัดชำระ (docs/tickets/21-late-fees-credit-notes.md) — เพดาน 15% ต่อปีเท่ากับเพดาน
    // ดอกเบี้ยทั่วไปใน ป.พ.พ. ม.654 ร้านใส่เกินนี้ไม่ได้แม้จะตกลงกับลูกค้าไว้ 0 = ไม่คิด
    lateFeeAnnualRatePercent: z.number().min(0).max(15).optional(),
    lateFeeGraceDays: z.number().int().min(0).max(365).optional(),
    // ชื่อเขตเวลา IANA (T03 #94) — ตรวจว่าเครื่องรู้จักใน settings.service.js ให้ได้ 400 พร้อมชื่อที่ส่งมา
    timeZone: z.string().trim().min(1).max(64).optional(),
    // สรุปยอดประจำวัน: อีเมลผู้รับคั่นด้วย , (ว่าง = ปิด) และเวลาส่ง HH:MM ตามเวลาร้าน
    dailySummaryEmail: z
      .string()
      .trim()
      .max(300)
      .refine(
        (value) =>
          value === '' ||
          value
            .split(',')
            .map((item) => item.trim())
            .every((item) => z.string().email().safeParse(item).success),
        'อีเมลผู้รับสรุปยอดไม่ถูกต้อง',
      )
      .optional(),
    dailySummaryTime: z
      .string()
      .regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'เวลาส่งสรุปยอดต้องเป็น HH:MM')
      .optional(),
  })
  .refine(
    (data) => {
      if (data.scaleLabelPrefix === undefined || data.scaleLabelPluDigits === undefined)
        return true;
      const weightDigits = 12 - data.scaleLabelPrefix.length - data.scaleLabelPluDigits;
      return weightDigits >= 4 && weightDigits <= 6;
    },
    { message: 'prefix + PLU ต้องเหลือหลักน้ำหนัก 4–6 หลัก', path: ['scaleLabelPluDigits'] },
  );

const router = Router();

router.get('/', authenticate, settingsController.get);
router.patch(
  '/',
  authenticate,
  authorize('admin', 'manager'),
  validate({ body: updateSettingsSchema }),
  settingsController.update,
);

// ส่งสรุปยอดของวันนี้ทันที (ปุ่ม "ส่งทดสอบ" ในหน้าตั้งค่า) — ไปที่อีเมลที่บันทึกไว้เท่านั้น
router.post(
  '/daily-summary/send',
  authenticate,
  authorize('admin', 'manager'),
  dailySummaryController.sendNow,
);

export default router;
