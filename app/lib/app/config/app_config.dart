// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: product name; counter QR link.

import 'package:flutter/foundation.dart';

/// ค่าคอนฟิกระดับแอป — เปลี่ยนได้ตอน build ด้วย
/// `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000`
class AppConfig {
  const AppConfig._();

  static const String appName = 'POS MaxIT';
  static const String apiVersion = '/api/v1';

  static const String _baseUrlFromEnv = String.fromEnvironment('API_BASE_URL');

  /// โหมดสาธิต — ใช้ข้อมูลจำลองในเครื่องแทนการเรียก backend
  ///
  /// เปิดด้วย `flutter build web --dart-define=DEMO_MODE=true`
  /// ทำให้ deploy ขึ้น static hosting (เช่น GitHub Pages) แล้วกดเล่นได้ทันที
  /// โดยไม่ต้องมีเซิร์ฟเวอร์ — สลับได้เพราะชั้นบนรู้จักแค่ abstract ของ data source
  static const bool demoMode = bool.fromEnvironment('DEMO_MODE');

  /// ค่าพิเศษของ API_BASE_URL: เว็บเรียก API ที่ origin เดียวกับหน้าเว็บ (nginx.shop.conf ส่งต่อให้)
  /// ใช้กับชุดติดตั้งร้าน deploy/shop/ — image เดียวใช้ได้ทุกร้าน ไม่ต้อง build ใหม่ตาม IP เครื่อง
  static const String sameOrigin = 'same-origin';

  /// URL ของ backend
  /// - Web / iOS simulator / desktop : localhost
  /// - Android emulator              : 10.0.2.2 (loopback ของเครื่อง host)
  static String get baseUrl =>
      resolveBaseUrl(_baseUrlFromEnv, isWeb: kIsWeb, webOrigin: Uri.base);

  /// แยกจาก [baseUrl] เพื่อให้เทสต์ได้โดยไม่ต้อง build ด้วย --dart-define
  @visibleForTesting
  static String resolveBaseUrl(
    String fromEnv, {
    required bool isWeb,
    required Uri webOrigin,
  }) {
    if (fromEnv == sameOrigin) {
      if (isWeb) return webOrigin.origin;
      return 'http://localhost:3000';
    }
    if (fromEnv.isNotEmpty) return fromEnv;
    return _platformDefault;
  }

  static String get _platformDefault {
    if (kIsWeb) return 'http://localhost:3000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  static String get apiBaseUrl => '$baseUrl$apiVersion';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// ปิดกะและ "สำรองข้อมูลตอนนี้" รอให้สำรองฐานข้อมูลเสร็จก่อนตอบ (ticket 33) ร้านที่ข้อมูลหลายปี
  /// ใช้เวลานานกว่า [receiveTimeout] ได้ — ถ้ารอไม่ไหวจริง กะยังปิดแล้วและการสำรองยังทำต่อบนเซิร์ฟเวอร์
  static const Duration backupTimeout = Duration(minutes: 2);

  /// เปิด log ของ HTTP request เฉพาะตอน debug
  static bool get enableApiLog => kDebugMode;

  /// โดเมนสาธารณะที่ลูกค้าจะเปิดหน้าสั่งเองผ่าน QR (ดู docs/tickets/17-qr-self-order.md) — เว็บ
  /// ปล่อยว่างได้เพราะอ่านจาก Uri.base เอง (origin+path ของแอปที่รันอยู่จริง รวม base href
  /// ตอน deploy ขึ้น subpath เช่น GitHub Pages) ต้องตั้งค่านี้เฉพาะตอน build แอป native
  /// (Android/iOS/desktop) ที่ไม่มี Uri.base ให้อ้างอิงโดเมนเว็บที่ลูกค้าจะเปิดจริง เช่น
  /// `flutter build apk --dart-define=SELF_ORDER_BASE_URL=https://paynea.example.com/app/`
  static const String _selfOrderBaseUrlFromEnv = String.fromEnvironment(
    'SELF_ORDER_BASE_URL',
  );

  /// ลิงก์เต็มของหน้าสั่งเองผ่าน QR สำหรับโต๊ะหนึ่ง ๆ — เอาไปเข้ารหัสเป็นภาพ QR ให้ลูกค้าสแกน
  /// (route จริงคือ AppRoutes.selfOrder = '/order/:qrToken' ใช้ hash routing ค่าเริ่มต้นของแอป)
  static String selfOrderLink(String qrToken) {
    final base = _selfOrderBaseUrlFromEnv.isNotEmpty
        ? _selfOrderBaseUrlFromEnv
        : (kIsWeb ? '${Uri.base.origin}${Uri.base.path}' : baseUrl);
    final normalized = base.endsWith('/') ? base : '$base/';
    return '$normalized#/order/$qrToken';
  }

  /// POS MaxIT: ลิงก์ของ QR หน้าร้าน — หน้า `counter.html` อยู่ข้าง `index.html` ของแอปเว็บ
  /// token อยู่หลัง `#` จึงไม่ไปอยู่ใน log ของเว็บเซิร์ฟเวอร์
  static String counterOrderLink(String token) {
    final base = _selfOrderBaseUrlFromEnv.isNotEmpty
        ? _selfOrderBaseUrlFromEnv
        : (kIsWeb ? '${Uri.base.origin}${Uri.base.path}' : baseUrl);
    final normalized = base.endsWith('/') ? base : '$base/';
    return '${normalized}counter.html#t=$token';
  }
}
