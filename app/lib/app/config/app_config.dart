// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: product name; counter QR link; QR links use the shop LAN address.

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
  /// [base] มาจาก [qrBase] (POS MaxIT) ไม่ส่ง = ใช้ที่อยู่ของหน้าที่เปิดอยู่
  static String selfOrderLink(String qrToken, {String? base}) {
    final normalized = _withSlash(base ?? qrBase());
    return '$normalized#/order/$qrToken';
  }

  /// POS MaxIT: ลิงก์ของ QR หน้าร้าน — หน้า `counter.html` อยู่ข้าง `index.html` ของแอปเว็บ
  /// token อยู่หลัง `#` จึงไม่ไปอยู่ใน log ของเว็บเซิร์ฟเวอร์
  static String counterOrderLink(String token, {String? base}) {
    final normalized = _withSlash(base ?? qrBase());
    return '${normalized}counter.html#t=$token';
  }

  /// POS MaxIT: ที่อยู่ที่มือถือลูกค้าใช้เปิดหน้า QR
  ///
  /// 1. SELF_ORDER_BASE_URL ตอน build 2. ที่อยู่ที่ร้านตั้งไว้ ([saved])
  /// 3. เปิดหน้าจอด้วย localhost บนเครื่องแม่ข่าย → เลข IP ในวง LAN ที่ตัวติดตั้งหาได้ ([lanAddresses])
  ///    เพราะ localhost บนมือถือคือตัวมือถือเอง สแกนแล้วเปิดไม่ได้
  /// 4. ที่อยู่ของหน้าที่เปิดอยู่
  static String qrBase({
    String? saved,
    List<String> lanAddresses = const [],
    Uri? page,
    bool? isWeb,
  }) {
    if (_selfOrderBaseUrlFromEnv.isNotEmpty) return _selfOrderBaseUrlFromEnv;
    if (saved != null && saved.isNotEmpty) return saved;
    if (!(isWeb ?? kIsWeb)) return baseUrl;
    final current = page ?? Uri.base;
    final lan = preferredLanAddress(lanAddresses);
    if (isLoopbackHost(current.host) && lan != null) {
      return lanBase(lan, page: current);
    }
    return '${current.origin}${current.path}';
  }

  /// `http://<ip>:<พอร์ตเดียวกับหน้าที่เปิดอยู่>/<path เดียวกัน>`
  static String lanBase(String address, {Uri? page}) {
    final current = page ?? Uri.base;
    final port = current.hasPort ? ':${current.port}' : '';
    final path = current.path.isEmpty ? '/' : current.path;
    return 'http://$address$port$path';
  }

  static bool isLoopbackHost(String host) =>
      host == 'localhost' ||
      host.startsWith('127.') ||
      host == '::1' ||
      host == '[::1]';

  /// เครื่องแม่ข่ายอาจมีหลายเลข (Wi-Fi ร้าน, สาย LAN, มือถือปล่อยเน็ต) — วง 192.168.x.x มักเป็นเราเตอร์ร้าน
  static String? preferredLanAddress(List<String> addresses) {
    if (addresses.isEmpty) return null;
    for (final prefix in ['192.168.', '10.', '172.']) {
      for (final address in addresses) {
        if (address.startsWith(prefix)) return address;
      }
    }
    return addresses.first;
  }

  static String _withSlash(String base) => base.endsWith('/') ? base : '$base/';
}
