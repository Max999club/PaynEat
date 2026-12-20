// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import { ApiError } from '../../core/ApiError.js';
import { mailer } from '../../core/mailer.js';
import { logger } from '../../core/telemetry/logger.js';
import { reportService } from '../reports/report.service.js';
import { settingsRepository } from '../settings/settings.repository.js';
import { settingsService } from '../settings/settings.service.js';
import { storeClock } from '../settings/storeClock.js';

/**
 * สรุปยอดประจำวันทางอีเมล (fork Max999club, docs/DECISIONS.md #105)
 *
 * ทุกนาทีเช็คว่าเลยเวลาส่งของวันนี้ (เวลาร้าน) แล้วหรือยัง ถ้าเลยและยังไม่ได้ส่งของวันนี้ ส่งยอดของ "วันนี้"
 * แล้วจดวันที่ไว้ใน settings (`daily_summary_last_sent`) — เครื่องปิดอยู่ตอนถึงเวลา เปิดมาก่อนเที่ยงคืนก็ยังส่ง
 * ส่งไม่สำเร็จ (SMTP ล่ม/เน็ตหลุด) ลองใหม่ทุก 15 นาทีจนกว่าจะขึ้นวันใหม่ ไม่กระทบการขาย
 * เนื้อหาเป็นข้อความธรรมดาอ่านง่าย (ผู้ช่วย AI หรือคนอ่านต่อได้ทันที) ยอดเดียวกับหน้ารายงาน/Z-report ของวันนั้น
 */
const TICK_MS = 60 * 1000;
const RETRY_MS = 15 * 60 * 1000;

let timer = null;
let lastFailureAt = 0;

const baht = (value) =>
  Number(value ?? 0).toLocaleString('th-TH', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });

const METHOD_LABELS = {
  cash: 'เงินสด',
  qr: 'พร้อมเพย์ / QR',
  card: 'บัตร',
  transfer: 'โอนเงิน',
  credit: 'ขายเชื่อ (ค้างจ่าย)',
};

export const dailySummaryService = {
  /** หัวเรื่องและเนื้อหาอีเมลของวัน `date` (YYYY-MM-DD ตามเวลาร้าน) */
  compose(date) {
    const settings = settingsService.get();
    const summary = reportService.summary({ from: date, to: date });
    const top = reportService.topItems({ from: date, to: date, limit: 5 });

    const lines = [
      `สรุปยอดขายประจำวัน ${settings.storeName}`,
      `วันที่ ${date}`,
      '',
      `ยอดขายสุทธิ: ${baht(summary.netSales)} บาท`,
      `จำนวนบิล: ${summary.orderCount} บิล`,
      `จำนวนลูกค้า: ${summary.guestCount} คน`,
      `เฉลี่ยต่อบิล: ${baht(summary.averagePerOrder)} บาท`,
      `ส่วนลดรวม: ${baht(summary.totalDiscount)} บาท`,
      `ค่าบริการ: ${baht(summary.serviceCharge)} บาท`,
      `VAT: ${baht(summary.vat)} บาท`,
      `คืนเงิน: ${baht(summary.refundTotal)} บาท`,
      '',
      'แยกตามช่องทางชำระเงิน:',
      ...(summary.paymentMethods.length
        ? summary.paymentMethods.map(
            (row) =>
              `- ${METHOD_LABELS[row.method] ?? row.method}: ${baht(row.amount)} บาท (${row.count} รายการ)`,
          )
        : ['- ยังไม่มีการชำระเงิน']),
      '',
      'เมนูขายดี 5 อันดับ:',
      ...(top.length
        ? top.map((item, index) => `${index + 1}. ${item.name} — ${item.quantity} ที่`)
        : ['- ยังไม่มีรายการขาย']),
      '',
      'ส่งอัตโนมัติจาก PaynEat — ยอดเดียวกับหน้ารายงานของวันนั้น',
    ];
    return {
      subject: `[PaynEat] สรุปยอด ${settings.storeName} ${date}: ${baht(summary.netSales)} บาท`,
      text: lines.join('\n'),
    };
  },

  /** ส่งสรุปของวัน `date` ไปที่อีเมลที่ตั้งไว้ — โยน 400 ถ้ายังไม่ได้ตั้งอีเมล, 503/502 จาก mailer */
  async send(date) {
    const to = settingsService.get().dailySummaryEmail;
    if (!to) throw ApiError.badRequest('ยังไม่ได้ตั้งอีเมลผู้รับสรุปยอดประจำวัน');
    const { subject, text } = this.compose(date);
    await mailer.send({ to, subject, text });
    return { date, to };
  },

  /** ปุ่ม "ส่งทดสอบ" — ส่งยอดของวันนี้ทันทีโดยไม่เปลี่ยนวันที่ส่งล่าสุดของรอบอัตโนมัติ */
  async sendNow() {
    return this.send(storeClock.today());
  },

  /** หนึ่งรอบของตัวตั้งเวลา คืนวันที่ที่ส่งไป หรือ null ถ้าไม่ได้ส่ง */
  async tick(now = new Date()) {
    const settings = settingsService.get();
    if (!settings.dailySummaryEmail || !mailer.isConfigured()) return null;
    const local = storeClock.now(now);
    if (local.time.slice(0, 5) < settings.dailySummaryTime) return null;
    if (settings.dailySummaryLastSent === local.date) return null;
    if (now.getTime() - lastFailureAt < RETRY_MS) return null;
    try {
      await this.send(local.date);
      settingsRepository.set('daily_summary_last_sent', local.date);
      lastFailureAt = 0;
      return local.date;
    } catch (error) {
      lastFailureAt = now.getTime();
      logger.warning('Daily summary e-mail was not sent; retrying in 15 minutes', {
        reason: error.message,
      });
      return null;
    }
  },

  start(intervalMs = TICK_MS) {
    if (timer) return;
    timer = setInterval(() => {
      this.tick().catch(() => {});
    }, intervalMs);
    timer.unref?.();
  },

  stop() {
    if (timer) clearInterval(timer);
    timer = null;
  },

  /** เทสต์เท่านั้น — ล้างสถานะการลองใหม่ */
  resetForTests() {
    lastFailureAt = 0;
  },
};

export default dailySummaryService;
