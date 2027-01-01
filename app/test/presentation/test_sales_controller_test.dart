// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales controller.

import 'package:flutter_test/flutter_test.dart';
import 'package:payneat_pos/core/usecases/result.dart';
import 'package:payneat_pos/features/settings/domain/entities/test_sales_summary.dart';
import 'package:payneat_pos/features/settings/domain/repositories/test_sales_repository.dart';
import 'package:payneat_pos/features/settings/domain/usecases/test_sales_usecases.dart';
import 'package:payneat_pos/features/settings/presentation/controllers/test_sales_controller.dart';

class _FakeTestSalesRepository implements TestSalesRepository {
  final List<String> clearCalls = [];

  @override
  Future<Result<TestSalesSummary>> summary() async =>
      const Result.success(TestSalesSummary(orders: 3, payments: 3, shifts: 1));

  @override
  Future<Result<TestSalesSummary>> clear(String confirmText) async {
    clearCalls.add(confirmText);
    return const Result.success(
      TestSalesSummary(orders: 3, payments: 3, shifts: 1),
    );
  }
}

void main() {
  late _FakeTestSalesRepository repository;
  late TestSalesController controller;

  setUp(() {
    repository = _FakeTestSalesRepository();
    controller = TestSalesController(
      getSummary: GetTestSalesSummaryUseCase(repository),
      clearSales: ClearTestSalesUseCase(repository),
    );
  });

  test('load ได้จำนวนออเดอร์ การชำระเงิน และกะ', () async {
    await controller.load();
    expect(controller.summary.value?.orders, 3);
    expect(controller.summary.value?.isEmpty, isFalse);
  });

  test('พิมพ์คำยืนยันไม่ตรง → ไม่เรียกเซิร์ฟเวอร์เลย', () async {
    final done = await controller.clear('ล้าง');
    expect(done, isFalse);
    expect(repository.clearCalls, isEmpty);
  });
}
