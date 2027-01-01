// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales before a shop goes live.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../controllers/test_sales_controller.dart';

/// การ์ด "ล้างยอดทดสอบ" (admin) — ลบยอดขายที่ทดลองไว้ เมนู พนักงาน QR และตั้งค่าร้านอยู่ครบ
class TestSalesCard extends GetView<TestSalesController> {
  const TestSalesCard({super.key});

  Future<void> _confirmAndClear(BuildContext context) async {
    final input = TextEditingController();
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text('settings_test_sales_confirm_title'.tr),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('settings_test_sales_confirm_message'.tr),
            const SizedBox(height: 12),
            Text(
              'settings_test_sales_type_hint'.trParams({
                'text': TestSalesController.confirmationText,
              }),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: input,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: TestSalesController.confirmationText,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('common_cancel'.tr),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: input,
            builder: (context, value, _) => FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed:
                  value.text.trim() == TestSalesController.confirmationText
                  ? () => Get.back(result: true)
                  : null,
              child: Text('settings_test_sales_button'.tr),
            ),
          ),
        ],
      ),
    );
    final typed = input.text;
    input.dispose();
    if (confirmed == true) await controller.clear(typed);
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Obx(() {
        final summary = controller.summary.value;
        final error = controller.errorMessage.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: 'settings_test_sales_title'.tr,
              subtitle: 'settings_test_sales_subtitle'.tr,
            ),
            const SizedBox(height: 12),
            if (controller.isLoading.value)
              const Center(child: CircularProgressIndicator())
            else if (error != null)
              Text(error, style: TextStyle(color: AppColors.dangerInk))
            else if (summary != null)
              Text(
                'settings_test_sales_count'.trParams({
                  'orders': '${summary.orders}',
                  'payments': '${summary.payments}',
                  'shifts': '${summary.shifts}',
                }),
                style: TextStyle(color: AppColors.textSecondary),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed:
                  controller.isClearing.value || (summary?.isEmpty ?? true)
                  ? null
                  : () => _confirmAndClear(context),
              icon: controller.isClearing.value
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.delete_sweep_rounded,
                      color: AppColors.dangerInk,
                    ),
              label: Text(
                'settings_test_sales_button'.tr,
                style: TextStyle(color: AppColors.dangerInk),
              ),
            ),
          ],
        );
      }),
    );
  }
}
