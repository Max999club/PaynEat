// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR controller.

import 'package:flutter_test/flutter_test.dart';
import 'package:payneat_pos/app/config/app_config.dart';
import 'package:payneat_pos/core/errors/failures.dart';
import 'package:payneat_pos/core/usecases/result.dart';
import 'package:payneat_pos/features/settings/domain/repositories/counter_qr_repository.dart';
import 'package:payneat_pos/features/settings/domain/usecases/counter_qr_usecases.dart';
import 'package:payneat_pos/features/settings/presentation/controllers/counter_qr_controller.dart';

class _FakeCounterQrRepository implements CounterQrRepository {
  Result<String> nextGet = const Result.success(
    '11111111-1111-4111-8111-111111111111',
  );

  @override
  Future<Result<String>> getToken() async => nextGet;

  @override
  Future<Result<String>> regenerate() async =>
      const Result.success('22222222-2222-4222-8222-222222222222');
}

void main() {
  late _FakeCounterQrRepository repository;
  late CounterQrController controller;

  setUp(() {
    repository = _FakeCounterQrRepository();
    controller = CounterQrController(
      getToken: GetCounterQrTokenUseCase(repository),
      regenerateToken: RegenerateCounterQrTokenUseCase(repository),
    );
  });

  test('load สำเร็จ → ได้ token ของ QR หน้าร้าน', () async {
    await controller.load();
    expect(controller.token.value, '11111111-1111-4111-8111-111111111111');
    expect(controller.errorMessage.value, isNull);
    expect(controller.isLoading.value, isFalse);
  });

  test('load ล้มเหลว → ตั้ง errorMessage ไม่มี token', () async {
    repository.nextGet = Result.failure(NetworkFailure('ต่อเซิร์ฟเวอร์ไม่ได้'));
    await controller.load();
    expect(controller.token.value, isNull);
    expect(controller.errorMessage.value, 'ต่อเซิร์ฟเวอร์ไม่ได้');
  });

  test('ลิงก์ QR หน้าร้านชี้ไปหน้า counter.html และเก็บ token ไว้หลัง #', () {
    final link = AppConfig.counterOrderLink('abc');
    expect(link, endsWith('counter.html#t=abc'));
  });
}
