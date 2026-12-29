// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/services/session_service.dart';
import 'app_routes.dart';

/// กันไม่ให้เปิดหน้าหลังล็อกอินทั้งที่ [SessionService] ยังไม่เริ่ม
///
/// บนเว็บ การรีเฟรช (F5) หรือเปิดบุ๊กมาร์กที่ `#/home` ทำให้แอปเริ่มที่หน้านั้นตรง ๆ ข้าม splash ซึ่งเป็น
/// จุดเดียวที่กู้เซสชันเดิมและต่อเรียลไทม์ จึงส่งกลับไป splash ก่อน — ล็อกอินค้างอยู่จะเข้าหน้าหลักต่อเอง
/// ไม่ได้ล็อกอินอยู่จะไปหน้าเข้าสู่ระบบ
class SessionMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final started =
        Get.isRegistered<SessionService>() &&
        Get.find<SessionService>().currentUser != null;
    return started ? null : const RouteSettings(name: AppRoutes.splash);
  }
}
