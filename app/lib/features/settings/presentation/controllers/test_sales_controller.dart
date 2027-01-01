// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales before a shop goes live.

import 'package:get/get.dart';

import '../../../../core/widgets/app_dialogs.dart';
import '../../domain/entities/test_sales_summary.dart';
import '../../domain/usecases/test_sales_usecases.dart';

/// ปุ่มล้างยอดทดสอบบนหน้าตั้งค่า (admin) — ลบบิล การชำระเงิน และกะ ก่อนร้านเปิดขายจริง
class TestSalesController extends GetxController {
  TestSalesController({
    required GetTestSalesSummaryUseCase getSummary,
    required ClearTestSalesUseCase clearSales,
  }) : _getSummary = getSummary,
       _clearSales = clearSales;

  final GetTestSalesSummaryUseCase _getSummary;
  final ClearTestSalesUseCase _clearSales;

  /// คำที่ต้องพิมพ์ยืนยัน ต้องตรงกับฝั่งเซิร์ฟเวอร์ (test-sales.service.js)
  static const confirmationText = 'ล้างยอดทดสอบ';

  final Rxn<TestSalesSummary> summary = Rxn<TestSalesSummary>();
  final RxBool isLoading = false.obs;
  final RxBool isClearing = false.obs;
  final RxnString errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;
    final result = await _getSummary();
    isLoading.value = false;
    result.fold(
      onSuccess: (value) => summary.value = value,
      onFailure: (failure) => errorMessage.value = failure.message,
    );
  }

  /// คืน true เมื่อล้างสำเร็จ
  Future<bool> clear(String typed) async {
    if (typed.trim() != confirmationText || isClearing.value) return false;
    isClearing.value = true;
    final result = await _clearSales(typed.trim());
    isClearing.value = false;
    return result.fold(
      onSuccess: (cleared) {
        summary.value = const TestSalesSummary(
          orders: 0,
          payments: 0,
          shifts: 0,
        );
        AppDialogs.success(
          'settings_test_sales_success'.trParams({
            'orders': '${cleared.orders}',
          }),
        );
        return true;
      },
      onFailure: (failure) {
        AppDialogs.error(failure.message);
        return false;
      },
    );
  }
}
