// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:payneat_pos/app/routes/app_pages.dart';
import 'package:payneat_pos/app/routes/app_routes.dart';
import 'package:payneat_pos/app/routes/session_middleware.dart';
import 'package:payneat_pos/core/network/socket_client.dart';
import 'package:payneat_pos/core/services/session_service.dart';
import 'package:payneat_pos/core/services/storage_service.dart';
import 'package:payneat_pos/features/auth/domain/entities/user.dart';

void main() {
  late SessionService session;

  setUp(() {
    session = SessionService(
      storage: StorageService.memory(),
      socket: SocketClient(),
    );
    Get.put<SessionService>(session);
  });

  tearDown(Get.reset);

  test('รีเฟรชที่หน้าหลักขณะเซสชันยังไม่เริ่ม ต้องกลับไปเริ่มที่ splash', () {
    expect(
      SessionMiddleware().redirect(AppRoutes.home)?.name,
      AppRoutes.splash,
    );
  });

  test('เซสชันเริ่มแล้ว เปิดหน้าได้ตามปกติ', () {
    session.updateUser(
      const User(
        id: 1,
        username: 'admin',
        name: 'Admin',
        role: 'admin',
        isActive: true,
      ),
    );
    expect(SessionMiddleware().redirect(AppRoutes.home), isNull);
  });

  test('ทุกหน้าหลังล็อกอินต้องมีตัวกัน หน้าสาธารณะต้องไม่มี', () {
    const public = {
      AppRoutes.splash,
      AppRoutes.login,
      AppRoutes.branchSelection,
      AppRoutes.selfOrder,
    };
    for (final page in AppPages.pages) {
      final guarded =
          page.middlewares?.any((m) => m is SessionMiddleware) ?? false;
      expect(guarded, !public.contains(page.name), reason: page.name);
    }
  });
}
