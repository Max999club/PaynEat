// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales before a shop goes live.

import { ApiError } from '../../core/ApiError.js';
import { getDb } from '../../db/index.js';
import { backupService } from '../backups/backup.service.js';
import { auditLogService } from '../audit-logs/audit-log.service.js';

/** ข้อความที่ผู้ดูแลต้องพิมพ์ยืนยัน กันกดพลาด */
export const CLEAR_SALES_CONFIRMATION = 'ล้างยอดทดสอบ';

/**
 * ตารางที่เป็นยอดขาย ลบเรียงจากตารางที่อ้างถึงตารางอื่นก่อน เพราะหลายตารางตั้ง foreign key เป็น RESTRICT
 * เมนู พนักงาน ลูกค้า โต๊ะ QR โปรโมชัน วัตถุดิบ ตั้งค่าร้าน และประวัติการทำรายการ (audit log) ไม่อยู่ในนี้
 */
const SALES_TABLES = [
  'document_emails',
  'credit_notes',
  'ar_charge_items',
  'ar_charges',
  'billing_note_items',
  'billing_notes',
  'ar_allocations',
  'ar_receipts',
  'tax_invoices',
  'refunds',
  'order_items',
  'payments',
  'orders',
  'shifts',
];

const countSales = (db) =>
  Object.fromEntries(
    ['orders', 'payments', 'shifts'].map((table) => [
      table,
      db.prepare(`SELECT COUNT(*) AS c FROM ${table}`).get().c,
    ]),
  );

export const testSalesService = {
  /** จำนวนข้อมูลขายที่จะถูกลบ ให้หน้าตั้งค่าแสดงก่อนยืนยัน */
  summary() {
    return countSales(getDb());
  },

  /**
   * ลบยอดขายทั้งหมด (ใช้ตอนทดสอบเสร็จก่อนร้านเปิดใช้จริง หรือก่อนส่งมอบเครื่องเช่าให้ร้านใหม่)
   * สำรองฐานข้อมูลทั้งไฟล์ก่อนเสมอ ถ้าสำรองไม่สำเร็จจะไม่ลบ กู้คืนจากไฟล์สำรองได้ตามคู่มือขั้นที่ 5
   */
  async clear(actorUser) {
    const backup = await backupService.createBackup('before-clear-test-sales');
    // DISABLED = ฐานข้อมูลในหน่วยความจำ (เทสต์) ไม่มีไฟล์ให้สำรอง
    if (!backup.ok && backup.code !== 'DISABLED') {
      throw ApiError.conflict('สำรองข้อมูลไม่สำเร็จ จึงยังไม่ได้ล้างยอด กรุณาลองใหม่อีกครั้ง');
    }

    const db = getDb();
    const before = countSales(db);
    db.transaction(() => {
      for (const table of SALES_TABLES) db.prepare(`DELETE FROM ${table}`).run();
      // เลขที่เอกสารเริ่มนับใหม่ และแต้มลูกค้าที่ได้จากบิลทดสอบหายไปพร้อมบิล
      const placeholders = SALES_TABLES.map(() => '?').join(',');
      db.prepare(`DELETE FROM sqlite_sequence WHERE name IN (${placeholders})`).run(
        ...SALES_TABLES,
      );
      db.prepare('UPDATE customers SET points_balance = 0').run();
      db.prepare("UPDATE dining_tables SET status = 'available'").run();
      auditLogService.log({
        actorUser,
        action: 'sales.clear_test',
        entityType: 'sales',
        entityId: null,
        summary: `ล้างยอดทดสอบ ${before.orders} ออเดอร์ ${before.payments} รายการชำระเงิน`,
        summaryArgs: { orders: before.orders, payments: before.payments },
        metadata: { ...before, backupFile: backup.ok ? backup.file : null },
      });
    })();

    return { cleared: before, backupFile: backup.ok ? backup.file : null };
  },
};

export default testSalesService;
