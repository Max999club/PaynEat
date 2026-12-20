// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:payneat_pos/core/localization/app_translations.dart';
import 'package:payneat_pos/core/localization/locale_service.dart';
import 'package:payneat_pos/core/usecases/result.dart';
import 'package:payneat_pos/features/settings/domain/entities/store_settings.dart';
import 'package:payneat_pos/features/settings/domain/repositories/settings_repository.dart';
import 'package:payneat_pos/features/settings/domain/usecases/settings_usecases.dart';
import 'package:payneat_pos/features/settings/presentation/controllers/settings_controller.dart';

/// สรุปยอดประจำวันทางอีเมลในหน้าตั้งค่า (docs/DECISIONS.md #105): โหลดค่าที่บันทึกไว้ ส่งอีเมล/เวลาไปบันทึก
/// อีเมลผิดรูปแบบแจ้งเตือนก่อนส่ง และปุ่ม "ส่งทดสอบ" เรียก backend แล้วบอกว่าส่งไปที่ไหน
class _RecordingSettingsRepository implements SettingsRepository {
  StoreSettings stored = const StoreSettings(
    storeName: 'ร้านทดสอบ',
    currency: 'THB',
    vatRate: 0.07,
    serviceChargeRate: 0,
    vatIncluded: false,
    dailySummaryEmail: 'owner@example.com',
    dailySummaryTime: '22:30',
  );
  final saved = <(String?, String?)>[];
  int sends = 0;

  @override
  Future<Result<StoreSettings>> get() async => Result.success(stored);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #update) {
      saved.add((
        invocation.namedArguments[#dailySummaryEmail] as String?,
        invocation.namedArguments[#dailySummaryTime] as String?,
      ));
      return Future.value(Result<StoreSettings>.success(stored));
    }
    return super.noSuchMethod(invocation);
  }

  @override
  Future<Result<String>> sendDailySummary() async {
    sends++;
    return Result.success(stored.dailySummaryEmail);
  }
}

void main() {
  late _RecordingSettingsRepository repository;
  late SettingsController controller;

  Future<void> pumpApp(WidgetTester tester) async {
    repository = _RecordingSettingsRepository();
    controller = SettingsController(
      getSettings: GetSettingsUseCase(repository),
      updateSettings: UpdateSettingsUseCase(repository),
      sendDailySummary: SendDailySummaryUseCase(repository),
    );
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: LocaleService.thai,
        home: const Scaffold(),
      ),
    );
    await controller.load();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    controller.onClose();
  }

  testWidgets('โหลดอีเมลและเวลาที่บันทึกไว้ แล้วส่งค่าที่แก้ไปบันทึก', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(controller.dailySummaryEmailController.text, 'owner@example.com');
    expect(controller.dailySummaryTime.value, '22:30');

    controller.dailySummaryEmailController.text =
        ' owner@example.com, partner@example.com ';
    controller.dailySummaryTime.value = '23:15';
    await controller.save();
    await tester.pump();
    expect(repository.saved, [
      ('owner@example.com, partner@example.com', '23:15'),
    ]);
    await settle(tester);
  });

  testWidgets('อีเมลผิดรูปแบบแจ้งเตือนและไม่ส่งไปบันทึก — ว่างได้ (ปิด)', (
    tester,
  ) async {
    await pumpApp(tester);
    for (final value in ['owner', 'a@b.com; c@d.com', 'a@b.com,']) {
      controller.dailySummaryEmailController.text = value;
      await controller.save();
      await tester.pump();
      expect(
        find.text('settings_daily_summary_invalid'.tr),
        findsOneWidget,
        reason: value,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
    expect(repository.saved, isEmpty);

    controller.dailySummaryEmailController.text = '';
    await controller.save();
    await tester.pump();
    expect(repository.saved, [('', '22:30')]);
    await settle(tester);
  });

  testWidgets('ปุ่มส่งทดสอบเรียก backend แล้วแจ้งอีเมลผู้รับ', (tester) async {
    await pumpApp(tester);
    await controller.sendDailySummaryNow();
    await tester.pump();
    expect(repository.sends, 1);
    expect(
      find.text(
        'settings_daily_summary_sent'.trParams({'to': 'owner@example.com'}),
      ),
      findsOneWidget,
    );
    await settle(tester);
  });
}
