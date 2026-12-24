// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:payneat_pos/core/constants/app_constants.dart';
import 'package:payneat_pos/core/errors/failures.dart';
import 'package:payneat_pos/core/localization/app_translations.dart';
import 'package:payneat_pos/core/localization/locale_service.dart';
import 'package:payneat_pos/core/network/socket_client.dart';
import 'package:payneat_pos/core/services/session_service.dart';
import 'package:payneat_pos/core/services/storage_service.dart';
import 'package:payneat_pos/core/usecases/result.dart';
import 'package:payneat_pos/features/auth/domain/entities/user.dart';
import 'package:payneat_pos/features/auth/domain/repositories/auth_repository.dart';
import 'package:payneat_pos/features/auth/domain/usecases/change_password_usecase.dart';
import 'package:payneat_pos/features/auth/domain/usecases/get_my_branches_usecase.dart';
import 'package:payneat_pos/features/auth/domain/usecases/get_profile_usecase.dart';
import 'package:payneat_pos/features/auth/domain/usecases/login_usecase.dart';
import 'package:payneat_pos/features/auth/domain/usecases/logout_usecase.dart';
import 'package:payneat_pos/features/auth/domain/usecases/select_branch_usecase.dart';
import 'package:payneat_pos/features/auth/presentation/controllers/auth_controller.dart';
import 'package:payneat_pos/features/auth/presentation/pages/profile_page.dart';
import 'package:payneat_pos/features/staff/domain/repositories/staff_repository.dart';
import 'package:payneat_pos/features/staff/domain/usecases/staff_usecases.dart';
import 'package:payneat_pos/features/staff/presentation/controllers/staff_controller.dart';
import 'package:payneat_pos/features/staff/presentation/pages/staff_page.dart';

/// เปลี่ยนรหัสผ่านของตัวเอง และตั้งรหัสผ่านใหม่ให้พนักงาน (docs/DECISIONS.md #107)
class _FakeAuthRepository implements AuthRepository {
  final calls = <(String, String)>[];

  @override
  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    calls.add((currentPassword, newPassword));
    return currentPassword == 'oldpass1'
        ? const Result.success(null)
        : Result.failure(ServerFailure('รหัสผ่านปัจจุบันไม่ถูกต้อง'));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStaffRepository implements StaffRepository {
  final resets = <(int, String)>[];

  @override
  Future<Result<List<User>>> getStaff({String? role}) async =>
      Result.success([_user(1, UserRole.admin), _user(3, UserRole.waiter)]);

  @override
  Future<Result<User>> resetPassword(int id, String password) async {
    resets.add((id, password));
    return Result.success(_user(id, UserRole.waiter));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

User _user(int id, String role) => User(
  id: id,
  name: 'บัญชี $id',
  username: 'u$id',
  role: role,
  isActive: true,
);

void main() {
  late _FakeAuthRepository auth;
  late _FakeStaffRepository staff;

  setUp(() {
    auth = _FakeAuthRepository();
    staff = _FakeStaffRepository();
    final session = SessionService(
      storage: StorageService.memory(),
      socket: SocketClient(),
    )..updateUser(_user(1, UserRole.admin)); // ไม่ start() — ไม่ต่อ socket
    Get
      ..put(session)
      ..put(
        AuthController(
          loginUseCase: LoginUseCase(auth),
          selectBranchUseCase: SelectBranchUseCase(auth),
          getMyBranchesUseCase: GetMyBranchesUseCase(auth),
          getProfileUseCase: GetProfileUseCase(auth),
          logoutUseCase: LogoutUseCase(auth),
          changePasswordUseCase: ChangePasswordUseCase(auth),
          repository: auth,
          session: session,
        ),
      )
      ..put(
        StaffController(
          getStaff: GetStaffUseCase(staff),
          createStaff: CreateStaffUseCase(staff),
          updateStaff: UpdateStaffUseCase(staff),
          deleteStaff: DeleteStaffUseCase(staff),
          resetPassword: ResetStaffPasswordUseCase(staff),
          session: session,
        ),
      );
  });
  tearDown(Get.reset);

  Future<void> pump(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: LocaleService.thai,
        home: Scaffold(body: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String name) => find.byKey(ValueKey('password-$name'));

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('auth_save_password'.tr));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  }

  testWidgets(
    'หน้าบัญชี: รหัสปัจจุบันผิด กล่องยังอยู่ ใส่ถูกแล้วบันทึกและปิด',
    (tester) async {
      await pump(tester, const ProfilePage());
      await tester.tap(find.text('auth_change_password'.tr));
      await tester.pumpAndSettle();

      await tester.enterText(field('current'), 'wrong');
      await tester.enterText(field('new'), 'myshop99');
      await tester.enterText(field('confirm'), 'myshop99');
      await save(tester);
      expect(find.text('รหัสผ่านปัจจุบันไม่ถูกต้อง'), findsOneWidget);

      await tester.enterText(field('current'), 'oldpass1');
      await tester.tap(find.text('auth_save_password'.tr));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(field('new'), findsNothing);
      expect(find.text('auth_change_password_success'.tr), findsOneWidget);
      expect(auth.calls.last, ('oldpass1', 'myshop99'));
      await tester.pumpAndSettle(const Duration(seconds: 3));
    },
  );

  testWidgets('ไม่ส่งรหัสที่สั้นไป มีตัวไทย/ช่องว่าง หรือสองช่องไม่ตรงกัน', (
    tester,
  ) async {
    await pump(tester, const ProfilePage());
    await tester.tap(find.text('auth_change_password'.tr));
    await tester.pumpAndSettle();
    await tester.enterText(field('current'), 'oldpass1');

    for (final (password, confirm, message) in [
      ('abc12', 'abc12', 'auth_new_password_min_length'),
      ('ฟหกดเ้', 'ฟหกดเ้', 'auth_new_password_charset'),
      ('my shop 9', 'my shop 9', 'auth_new_password_charset'),
      ('myshop99', 'myshop98', 'auth_confirm_password_mismatch'),
    ]) {
      await tester.enterText(field('new'), password);
      await tester.enterText(field('confirm'), confirm);
      await save(tester);
      expect(find.text(message.tr), findsOneWidget, reason: password);
    }
    expect(auth.calls, isEmpty);
  });

  testWidgets('หน้าพนักงาน: เมนูแถวพนักงานตั้งรหัสใหม่ให้บัญชีนั้น', (
    tester,
  ) async {
    await pump(tester, const StaffPage());
    await tester.tap(find.byTooltip('staff_actions_tooltip'.tr));
    await tester.pumpAndSettle();
    await tester.tap(find.text('staff_reset_password'.tr));
    await tester.pumpAndSettle();

    expect(
      field('current'),
      findsNothing,
    ); // ผู้ดูแลไม่ต้องรู้รหัสเดิมของพนักงาน
    await tester.enterText(field('new'), 'waiter77');
    await tester.enterText(field('confirm'), 'waiter77');
    await tester.tap(find.text('auth_save_password'.tr));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(field('new'), findsNothing);
    expect(staff.resets, [(3, 'waiter77')]);
    expect(auth.calls, isEmpty);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('หน้าพนักงาน: แถวของตัวเองมีปุ่มเปลี่ยนรหัสที่ถามรหัสปัจจุบัน', (
    tester,
  ) async {
    await pump(tester, const StaffPage());
    await tester.tap(find.byTooltip('auth_change_password'.tr));
    await tester.pumpAndSettle();
    expect(field('current'), findsOneWidget);
  });
}
