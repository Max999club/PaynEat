// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: store phone, logo and receipt footer settings.

/// ค่าตั้งค่าของร้าน (ใช้คิดบิลและแสดงบนใบเสร็จ)
class StoreSettings {
  const StoreSettings({
    required this.storeName,
    required this.currency,
    required this.vatRate,
    required this.serviceChargeRate,
    required this.vatIncluded,
    this.storeTaxId,
    this.storeAddress,
    this.storeBranch,
    this.storePhone,
    this.storeLogo,
    this.receiptFooter,
    this.pointsEarnRateBaht = 25,
    this.pointsRedeemValueBaht = 1,
    this.promptPayId,
    this.scaleLabelPrefix = '20',
    this.scaleLabelPluDigits = 5,
    this.lateFeeAnnualRatePercent = 0,
    this.lateFeeGraceDays = 0,
    this.timeZone = defaultTimeZone,
    this.emailEnabled = false,
    this.dailySummaryEmail = '',
    this.dailySummaryTime = '23:00',
  });

  /// เขตเวลาเริ่มต้นของร้าน — ตรงกับ backend (`core/storeTime.js`)
  static const String defaultTimeZone = 'Asia/Bangkok';

  /// ชื่อที่หน้าตาเหมือนเขตเวลา IANA (`Area/Location` หรือ `UTC`) — กฎเดียวกับ backend ส่วนการตรวจว่ามีเขตเวลานี้จริงเป็นของ backend
  static final RegExp ianaTimeZoneShape = RegExp(
    r'^(?:UTC|[A-Za-z][A-Za-z0-9_+-]*(?:/[A-Za-z0-9_+-]+)+)$',
  );

  final String storeName;
  final String currency;
  final double vatRate;
  final double serviceChargeRate;
  final bool vatIncluded;

  /// ข้อมูลร้านสำหรับออกใบกำกับภาษี (ดู docs/tickets/07-tax-invoice.md) — เป็น null ได้
  /// จนกว่าร้านจะตั้งค่าเอง (ร้านที่ไม่ได้จด VAT ไม่จำเป็นต้องมี)
  final String? storeTaxId;
  final String? storeAddress;
  final String? storeBranch;

  /// หัว/ท้ายใบเสร็จ (POS MaxIT) — เบอร์โทรร้าน, โลโก้เป็น data URL และข้อความท้ายใบเสร็จ
  /// เป็น null/ว่างได้จนกว่าร้านจะตั้งเอง
  final String? storePhone;
  final String? storeLogo;
  final String? receiptFooter;

  /// แต้มสะสม (ดู docs/tickets/09-customer-loyalty.md) — จ่ายครบกี่บาทได้ 1 แต้ม /
  /// มูลค่า 1 แต้มตอนใช้แลกส่วนลด เป็นบาท
  final double pointsEarnRateBaht;
  final double pointsRedeemValueBaht;

  /// เลขพร้อมเพย์ของร้าน (เบอร์โทร/เลขบัตรประชาชน/เลขผู้เสียภาษี) — ต้องตั้งก่อนช่องทางจ่าย
  /// "qr" จะแสดง QR จริงได้ (ดู docs/tickets/16-promptpay-qr.md) เป็น null ได้จนกว่าจะตั้งค่าเอง
  final String? promptPayId;

  /// รูปแบบฉลากตาชั่ง EAN-13 (ดู docs/tickets/19-barcode-scale.md): prefix + PLU [scaleLabelPluDigits]
  /// หลัก + น้ำหนักกรัม (หลักที่เหลือ) + check digit — ค่าเริ่มต้น "20" + 5 + 5 ตรงกับค่าโรงงาน
  /// ของตาชั่งพิมพ์ฉลากส่วนใหญ่
  final String scaleLabelPrefix;
  final int scaleLabelPluDigits;

  /// ดอกเบี้ยผิดนัดของลูกหนี้ขายเชื่อ (ดู docs/tickets/21-late-fees-credit-notes.md) — % ต่อปี
  /// 0 = ไม่คิด (เพดาน 15%) และจำนวนวันผ่อนผันหลังครบกำหนดก่อนเริ่มคิด
  final double lateFeeAnnualRatePercent;
  final int lateFeeGraceDays;

  /// เขตเวลา IANA ของร้าน (T03 #94, docs/DECISIONS.md #101) — ใช้ตอบว่า "วันนี้ของร้าน" คือวันไหน
  /// ไม่ขึ้นกับเขตเวลาของเครื่องเซิร์ฟเวอร์หรือแท็บเล็ต
  final String timeZone;

  /// เซิร์ฟเวอร์ตั้งค่า SMTP ไว้แล้ว ส่งเอกสารทางอีเมลได้ (อ่านอย่างเดียว — ตั้งที่ .env ของเซิร์ฟเวอร์)
  /// ดู docs/tickets/23-document-pdf-email.md
  final bool emailEnabled;

  /// สรุปยอดประจำวันทางอีเมล (docs/DECISIONS.md #105) — อีเมลผู้รับคั่นด้วย , (ว่าง = ไม่ส่ง)
  /// และเวลาส่ง HH:MM ตามเวลาร้าน
  final String dailySummaryEmail;
  final String dailySummaryTime;

  double get vatPercent => vatRate * 100;
  double get serviceChargePercent => serviceChargeRate * 100;

  static const StoreSettings fallback = StoreSettings(
    storeName: 'PaynEat Restaurant',
    currency: 'THB',
    vatRate: 0.07,
    serviceChargeRate: 0.1,
    vatIncluded: false,
  );
}
