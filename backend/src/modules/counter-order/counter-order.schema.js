// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR ordering; QR address setting.

import { z } from 'zod';
import { orderItemInputSchema } from '../orders/order.schema.js';

export const counterTokenParamSchema = z.object({
  token: z.string().uuid('รูปแบบ QR ไม่ถูกต้อง'),
});

export const counterTicketParamSchema = z.object({
  // "<เลขบิล>.<ลายเซ็น>" ที่ระบบออกให้ตอนสั่ง
  ticket: z.string().regex(/^\d{1,12}\.[A-Za-z0-9_-]{24}$/, 'บัตรคิวไม่ถูกต้อง'),
});

// ลูกค้าสั่งเองได้บรรทัดละไม่เกิน 20 ชิ้น และสั่งของชั่งน้ำหนักไม่ได้ (ต้องให้พนักงานชั่ง)
const counterItemSchema = orderItemInputSchema.omit({ weightGrams: true }).extend({
  quantity: z
    .number()
    .int()
    .min(1, 'จำนวนต้องมากกว่า 0')
    .max(20, 'สั่งได้ไม่เกิน 20 ชิ้นต่อรายการ'),
});

export const createCounterOrderSchema = z.object({
  items: z.array(counterItemSchema).min(1, 'ต้องมีอย่างน้อย 1 รายการ').max(20),
});

// ที่อยู่ที่มือถือลูกค้าเปิดหน้า QR เช่น http://192.168.1.27:8080/ — ส่ง "" เพื่อให้แอปเลือกเอง
export const qrAddressSchema = z.object({
  baseUrl: z
    .string()
    .trim()
    .max(200)
    .regex(
      /^(https?:\/\/[A-Za-z0-9.-]+(:\d{1,5})?(\/[A-Za-z0-9._~\/-]*)?)?$/,
      'ที่อยู่ต้องขึ้นต้นด้วย http:// เช่น http://192.168.1.27:8080',
    ),
});
