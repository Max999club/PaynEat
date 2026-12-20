// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';

/// ระดับคอนทราสต์ของแอป
///
/// [high] ไม่ใช่ "ธีมที่สอง" แต่เป็นพาเลตต์เดิมที่เข้มขึ้น — โครงสีและความหมายของทุกสี
/// เหมือนเดิมเป๊ะ (ส้ม = แบรนด์, เหลือง = มีลูกค้า, แดง = อันตราย) เปลี่ยนแค่ความเข้ม
/// ของตัวหนังสือ/ขอบ/หมึก ให้ยังอ่านออกกลางแดดจ้าและบนจอครัวที่มีไอน้ำกับรอยนิ้วมือ
enum AppContrast { standard, high }

/// พาเลตต์สีของแอป — คุมโทน "ร้านอาหาร" ให้อบอุ่นแต่ยังอ่านง่ายบนจอสว่างจ้าในร้าน
class AppColors {
  const AppColors._();

  /// ระดับคอนทราสต์ที่ใช้อยู่ — ตั้งผ่าน [ContrastService] เท่านั้น
  ///
  /// เป็น static เพราะทั้งแอปเรียก `AppColors.x` ตรง ๆ 396 จุดใน 43 ไฟล์
  /// การส่งผ่าน BuildContext ทุกจุดจะเป็นการรื้อที่ไม่คุ้มกับสิ่งที่ได้
  static AppContrast contrast = AppContrast.standard;

  static bool get isHighContrast => contrast == AppContrast.high;

  /// โหมดมืด — ตั้งผ่าน [ThemeModeService] เท่านั้น (static ด้วยเหตุผลเดียวกับ [contrast])
  ///
  /// สีความหมาย (ส้ม/เขียว/เหลือง/แดง) เหมือนเดิม เปลี่ยนแค่พื้น ตัวหนังสือ ขอบ และชุด *Ink
  /// ให้เป็นเฉดสว่างที่อ่านออกบนพื้นมืด โหมดมืดชนะคอนทราสต์สูงเมื่อเปิดทั้งคู่ (ตัวหนังสือหลักเป็นขาวล้วน)
  static bool dark = false;

  static const Color primary = Color(0xFFFF6B2C);
  static const Color primaryDark = Color(0xFFE2551A);
  static Color get primarySoft => dark
      ? const Color(0xFF3A2317)
      : isHighContrast
      ? const Color(0xFFFFF4EE)
      : const Color(0xFFFFF1EA);

  static const Color secondary = Color(0xFF12B886);
  static Color get secondarySoft => dark
      ? const Color(0xFF12332A)
      : isHighContrast
      ? const Color(0xFFEAF8F3)
      : const Color(0xFFE6F7F1);

  /// โหมดคอนทราสต์สูงใช้พื้นขาวล้วน แล้วให้ "ขอบเข้ม" เป็นตัวแยกการ์ดแทนพื้นเทา
  /// พื้นเทาอ่อนกินคอนทราสต์ของตัวหนังสือที่วางบนมันไปราว 0.5 จุด
  static Color get background => dark
      ? const Color(0xFF121417)
      : isHighContrast
      ? const Color(0xFFFFFFFF)
      : const Color(0xFFF6F7F9);
  static Color get surface =>
      dark ? const Color(0xFF1C1F24) : const Color(0xFFFFFFFF);
  static Color get surfaceAlt => dark
      ? const Color(0xFF282C33)
      : isHighContrast
      ? const Color(0xFFEFF1F4)
      : const Color(0xFFF0F2F5);

  static Color get textPrimary => dark
      ? (isHighContrast ? const Color(0xFFFFFFFF) : const Color(0xFFECEFF3))
      : textPrimaryFor(contrast);

  /// ค่าของโหมดที่ระบุ — มีไว้ให้เทสต์เทียบสองโหมดได้โดยไม่ต้องสลับ state ไปมา
  static Color textPrimaryFor(AppContrast mode) => mode == AppContrast.high
      ? const Color(0xFF000000)
      : const Color(0xFF1A1D21);
  static Color get textSecondary => dark
      ? const Color(0xFFB4BCC7)
      : isHighContrast
      ? const Color(0xFF2B3238)
      : const Color(0xFF646D79);

  /// สงวนไว้ให้ "ปุ่ม/ช่องกรอกที่ถูกปิดใช้งาน" และ placeholder เท่านั้น
  /// โหมดปกติคอนทราสต์แค่ 2.54:1 จึงห้ามใช้กับข้อความที่ผู้ใช้ต้องอ่านจริง
  /// (ใช้ textSecondary แทน) — โหมดคอนทราสต์สูงดันขึ้นเป็น 6.70:1 เพื่อให้ placeholder
  /// ยังอ่านออกกลางแดด แต่ยังดูจางกว่าข้อความปกติอย่างชัดเจน
  static Color get textDisabled => dark
      ? const Color(0xFF79828E)
      : isHighContrast
      ? const Color(0xFF4A535C)
      : const Color(0xFF9CA3AF);

  /// โหมดปกติขอบจางมาก (1.24:1) ตั้งใจให้การ์ดดูลอย ๆ ไม่รก
  /// โหมดคอนทราสต์สูงดันเป็น 4.10:1 ให้ผ่านเกณฑ์องค์ประกอบที่ไม่ใช่ตัวหนังสือ (3:1)
  /// เพราะกลางแดดจ้าขอบจาง ๆ หายไปเลย จนแยกไม่ออกว่าการ์ดไหนจบตรงไหน
  static Color get border => dark
      ? (isHighContrast ? const Color(0xFF8A929C) : const Color(0xFF3A3F47))
      : isHighContrast
      ? const Color(0xFF767E89)
      : const Color(0xFFE5E7EB);

  static const Color success = Color(0xFF2F9E44);
  static const Color warning = Color(0xFFF59F00);
  static const Color danger = Color(0xFFE03131);
  static const Color info = Color(0xFF1971C2);
  static const Color purple = Color(0xFF7048E8);

  // ---------------------------------------------------------------- ink ----
  // สีชุดด้านบนถูกออกแบบมาเพื่อเป็น "พื้น/จุด/ขอบ" ซึ่งสว่างเกินกว่าจะเอามาเป็นตัวหนังสือ
  // บนพื้นขาวได้ (ส้มแบรนด์ได้แค่ 2.8:1 เหลืองอำพัน 2.1:1 — เกณฑ์ WCAG AA ต้อง 4.5:1)
  // ชุด *Ink ด้านล่างคือเฉดเข้มของสีเดียวกัน ใช้เฉพาะตอนเป็นตัวหนังสือ/ไอคอนบนพื้นสว่าง
  //
  // ทุกค่าตรวจด้วยเทสต์ (`app_colors_contrast_test.dart`) ว่าผ่าน 4.5:1 เมื่อเทียบกับ
  // "พื้นที่เข้มที่สุดที่ถูกใช้จริง" ไม่ใช่แค่พื้นขาว — รอบแรกวัดบนพื้นขาวอย่างเดียว
  // แล้วสรุปว่าผ่านหมด ทั้งที่ warningInk (4.48) infoInk (4.48) และ textSecondary (4.31)
  // ตกเกณฑ์เมื่อไปวางบน surfaceAlt จริง ๆ เทสต์ตอนนี้จึงไล่เทียบทุกพื้นให้อัตโนมัติ
  //
  // สำคัญกับแอปนี้เป็นพิเศษ เพราะถูกใช้ในครัวที่มีไอน้ำ กลางแดดริมหน้าต่าง
  // และบนจอที่มีรอยนิ้วมือ — สภาพพวกนี้กินคอนทราสต์ไปอีกชั้นหนึ่ง
  // ตัวเลขท้ายบรรทัด = คอนทราสต์ต่ำสุดเมื่อเทียบกับ "ทุกพื้นที่ถูกใช้จริง" ในแอป
  // (surface, background, surfaceAlt, primarySoft, secondarySoft) ไม่ใช่แค่พื้นขาว
  // — วัดแค่บนพื้นขาวจะได้เลขสวยเกินจริงราว 0.5-1.5 จุด เพราะของจริงหลายที่
  // วางบนพื้นเทาอ่อนหรือพื้น soft ของสีตัวเอง
  // โหมดคอนทราสต์สูงดันทุกตัวให้ถึง AAA (7:1) ไม่ใช่แค่ AA (4.5:1)
  static Color get brandInk => dark
      ? const Color(0xFFFF9C70)
      : isHighContrast
      ? const Color(0xFF8A2F0B) // 7.45:1 (ต่ำสุดเมื่อเทียบทุกพื้น)
      : const Color(0xFFC2410C); // 5.18:1 — ราคา / ยอดเงิน

  static Color get warningInk => dark
      ? const Color(0xFFFFC94D)
      : isHighContrast
      ? const Color(0xFF7A3806) // 7.75:1
      : const Color(0xFFA94E08); // 4.95:1

  static Color get successInk => dark
      ? const Color(0xFF6BD97E)
      : isHighContrast
      ? const Color(0xFF17501F) // 8.42:1
      : const Color(0xFF247532); // 5.73:1

  static Color get secondaryInk => dark
      ? const Color(0xFF3DD9AB)
      : isHighContrast
      ? const Color(0xFF065440) // 7.90:1
      : const Color(0xFF0B7A5A); // 5.32:1 — เงินทอน

  static Color get dangerInk => dark
      ? const Color(0xFFFF8A8A)
      : isHighContrast
      ? const Color(0xFF941A1A) // 7.66:1
      : const Color(0xFFC92A2A); // 5.46:1

  static Color get purpleInk => dark
      ? const Color(0xFFB79CFF)
      : isHighContrast
      ? const Color(0xFF3E2196) // 9.96:1
      : const Color(0xFF5B34D1); // 7.35:1

  static Color get infoInk => dark
      ? const Color(0xFF7CC4FF)
      : isHighContrast
      ? const Color(0xFF104A80) // 8.02:1
      : const Color(0xFF1764AC); // 5.42:1

  /// สีพื้นของ "ปุ่ม/ชิปที่ถูกเลือก" ตามโหมดที่ใช้อยู่
  ///
  /// โหมดปกติใช้สีสดเต็มที่ เพราะจอครัวกับผังโต๊ะอาศัยความสดของสีในการกวาดสายตา
  /// หาของที่ต้องทำจากระยะไกล ส่วนโหมดคอนทราสต์สูงเปลี่ยนเป็นเฉดเข้มเพื่อดัน
  /// คอนทราสต์กับป้ายให้ถึง AAA ซึ่งสีสดทำไม่ได้ทุกตัว (เขียวได้แค่ 4.91:1)
  static Color fillOf(Color base) =>
      isHighContrast && !dark ? inkOf(base) : base;

  /// สีตัวหนังสือ/ไอคอนที่อ่านออกบนพื้นสีที่ให้มา
  ///
  /// เลือก "เข้ม" หรือ "ขาว" ตามตัวที่คอนทราสต์ดีกว่า แทนที่จะฮาร์ดโค้ดสีขาวไว้
  /// ทุกที่ — สีขาวบนเหลืองอำพันได้แค่ 2.13:1 แต่ตัวหนังสือสีเข้มบนสีเดียวกัน
  /// ได้ถึง 7.93:1 ขณะที่สีน้ำเงินกับม่วงกลับกลายเป็นสีขาวที่อ่านง่ายกว่า
  /// เกณฑ์จึงต้องคำนวณจากสีจริง ไม่ใช่จำว่าสีไหนใช้อะไร
  static Color onColor(Color background) =>
      _contrastWith(textPrimary, background) >=
          _contrastWith(surface, background)
      ? textPrimary
      : surface;

  /// อัตราส่วนคอนทราสต์ตามสูตร WCAG 2.1
  static double _contrastWith(Color a, Color b) {
    final la = _relativeLuminance(a);
    final lb = _relativeLuminance(b);
    return ((la > lb ? la : lb) + 0.05) / ((la < lb ? la : lb) + 0.05);
  }

  static double _relativeLuminance(Color color) {
    double channel(double value) => value <= 0.03928
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4) as double;
    return 0.2126 * channel(color.r) +
        0.7152 * channel(color.g) +
        0.0722 * channel(color.b);
  }

  /// แปลงสีพื้นให้เป็นเฉด "หมึก" ที่อ่านออกบนพื้นสว่าง
  ///
  /// มีไว้ให้ widget กลางอย่าง [StatusChip] ที่รับสีมาจากผู้เรียกแล้วเอาไปวาดเป็นตัวหนังสือ
  /// บนพื้นสีอ่อนของสีเดียวกัน — เรียกครั้งเดียวในนั้น ทุกจุดที่ใช้ chip จึงถูกต้องตามไปหมด
  /// สีที่ไม่รู้จัก (เช่นสีที่ผ่านมาจาก data) จะคืนค่าเดิมไป ไม่เดาให้
  static Color inkOf(Color color) => switch (color) {
    primary => brandInk,
    warning => warningInk,
    success => successInk,
    secondary => secondaryInk,
    danger => dangerInk,
    purple => purpleInk,
    // เดิมไม่มีบรรทัดนี้เพราะ infoInk เคยเท่ากับ info เป๊ะ ๆ (เขียนไปก็ไม่มีผล)
    // พอ infoInk แยกเป็นเฉดของตัวเองแล้ว การลืมบรรทัดนี้ทำให้ inkOf(info)
    // คืนสีเดิมกลับไปเงียบ ๆ — ชิป/ปุ่มสีน้ำเงินจึงไม่เข้มขึ้นตามโหมดคอนทราสต์สูงเลย
    info => infoInk,
    _ => color,
  };

  /// สีประจำสถานะโต๊ะ ใช้ทั้งในผังโต๊ะและ chip
  ///
  /// ตั้งใจไม่ใช้ [primary] กับสถานะไหนเลย — ส้มแบรนด์ถูกใช้เป็นสี CTA/แท็บที่เลือกอยู่
  /// ทั่วแอปอยู่แล้ว ถ้าเอามาใช้ซ้ำเป็นสีสถานะโต๊ะด้วย จะแยกไม่ออกว่าส้มหมายถึงอะไรกันแน่
  static Color tableStatus(String status) => switch (status) {
    TableStatus.available => success,
    TableStatus.occupied => warning,
    TableStatus.reserved => info,
    TableStatus.billing => purple,
    _ => textSecondary,
  };

  /// คู่แฝดเฉดเข้มของ [tableStatus] สำหรับตัวหนังสือบนการ์ดโต๊ะ (ยอดค้าง/ชื่อสถานะ)
  /// พื้นการ์ด จุดสถานะ และเส้นขอบยังใช้ [tableStatus] ตัวสว่างเหมือนเดิม
  static Color tableStatusInk(String status) => switch (status) {
    TableStatus.available => successInk,
    TableStatus.occupied => warningInk,
    TableStatus.reserved => infoInk,
    TableStatus.billing => purpleInk,
    _ => textSecondary,
  };

  /// คู่แฝดเฉดเข้มของ [itemStatus] สำหรับตัวหนังสือบนตั๋วครัว
  static Color itemStatusInk(String status) => switch (status) {
    OrderItemStatus.pending => warningInk,
    OrderItemStatus.cooking => brandInk,
    OrderItemStatus.ready => successInk,
    OrderItemStatus.served => infoInk,
    OrderItemStatus.cancelled => dangerInk,
    _ => textSecondary,
  };

  /// สีประจำช่องทางชำระเงิน
  ///
  /// ผูกกับตัวช่องทางเอง ไม่ใช่ลำดับที่ปรากฏในรายการ — ถ้าไล่สีตามลำดับ
  /// สีเดียวกันจะหมายถึงคนละช่องทางในแต่ละวัน ขึ้นกับว่าวันนั้นมีช่องทางไหนขายได้บ้าง
  static Color paymentMethod(String method) => switch (method) {
    PaymentMethod.cash => success,
    PaymentMethod.qr => info,
    PaymentMethod.card => warning,
    PaymentMethod.transfer => purple,
    // ขายเชื่อ — สีแดงอมส้มสื่อว่า "ยังไม่ได้เงิน" แยกจากช่องทางที่ได้เงินทันทีชัด ๆ
    PaymentMethod.credit => danger,
    _ => textSecondary,
  };

  /// สีประจำสถานะรายการอาหารบนจอครัว
  static Color itemStatus(String status) => switch (status) {
    OrderItemStatus.pending => warning,
    OrderItemStatus.cooking => primary,
    OrderItemStatus.ready => success,
    OrderItemStatus.served => info,
    OrderItemStatus.cancelled => danger,
    _ => textSecondary,
  };

  static Color orderStatus(String status) => switch (status) {
    OrderStatus.open => info,
    OrderStatus.inKitchen => primary,
    OrderStatus.served => success,
    OrderStatus.paid => textSecondary,
    OrderStatus.cancelled => danger,
    _ => textSecondary,
  };
}
