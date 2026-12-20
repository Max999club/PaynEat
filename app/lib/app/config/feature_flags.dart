// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

/// ฟีเจอร์ที่ซ่อนได้ตอน build สำหรับร้านอาหารทั่วไป (ชุดติดตั้งร้าน deploy/shop/)
///
/// `flutter build web --dart-define=SIMPLE_SHOP=true` ซ่อนเมนูและหัวข้อตั้งค่าที่ร้านอาหารส่วนใหญ่
/// ไม่ใช้ ได้แก่ ตาชั่ง/ขายตามน้ำหนัก, หลายสาขา, การเชื่อม ERP, ผู้ช่วย AI และภาษาเกาหลี
/// (ลูกหนี้/ขายเชื่อและ QR สั่งเองไม่ซ่อน — ร้านอาหารให้ลูกค้าประจำค้างจ่ายได้)
/// โค้ดและ API ของฟีเจอร์เหล่านี้ยังอยู่ครบ build ใหม่โดยไม่ใส่ค่านี้ก็กลับมาเหมือนเดิม
/// (ซ่อนแค่หน้าจอ ไม่ใช่การปิดสิทธิ์ — สิทธิ์ยังตรวจที่ backend ตามบทบาทเหมือนเดิม)
class FeatureFlags {
  const FeatureFlags._();

  static const bool simpleShop = bool.fromEnvironment('SIMPLE_SHOP');

  /// ตาชั่ง ฉลากตาชั่ง เมนูขายตามน้ำหนัก และบาร์โค้ดสินค้า
  static const bool scale = !simpleShop;

  /// สลับสาขา
  static const bool multiBranch = !simpleShop;

  /// การ์ดเชื่อมต่อ PaynEat ERP
  static const bool erp = !simpleShop;

  /// ผู้ช่วย AI ถามตอบข้อมูลร้าน
  static const bool aiAssistant = !simpleShop;

  /// ตัวเลือกภาษาเกาหลี
  static const bool korean = !simpleShop;
}
