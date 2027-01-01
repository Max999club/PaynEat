// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: QR links use the shop LAN address.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_colors.dart';
import '../controllers/qr_address_controller.dart';

/// แถว "มือถือลูกค้าเปิดที่ ..." ใต้ QR พร้อมปุ่มเปลี่ยนที่อยู่ และคำเตือนถ้า QR ชี้ไป localhost
class QrAddressRow extends StatelessWidget {
  const QrAddressRow({required this.controller, super.key});

  final QrAddressController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final unreachable = controller.isUnreachable;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (unreachable)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                'settings_qr_address_localhost_warning'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: AppColors.dangerInk),
              ),
            ),
          TextButton.icon(
            onPressed: controller.isSaving.value
                ? null
                : () => showQrAddressDialog(controller),
            icon: const Icon(Icons.wifi_rounded, size: 18),
            label: Text('settings_qr_address_change_button'.tr),
          ),
        ],
      );
    });
  }
}

/// เลือกที่อยู่ที่ QR ชี้ไป: เลข IP ในวง LAN ที่ตัวติดตั้งหาได้ ที่อยู่ของหน้านี้ หรือพิมพ์เอง
Future<void> showQrAddressDialog(QrAddressController controller) async {
  final input = TextEditingController(text: controller.saved.value ?? '');
  final choices = controller.choices;
  final current = controller.base;
  await Get.dialog<void>(
    AlertDialog(
      title: Text('settings_qr_address_title'.tr),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('settings_qr_address_help'.tr),
              const SizedBox(height: 8),
              for (final choice in choices)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    choice == current
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: AppColors.brandInk,
                  ),
                  title: Text(choice),
                  onTap: () async {
                    if (await controller.save(choice)) Get.back<void>();
                  },
                ),
              if (choices.isEmpty)
                Text(
                  'settings_qr_address_no_lan'.tr,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              const SizedBox(height: 8),
              TextField(
                controller: input,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: 'settings_qr_address_custom_label'.tr,
                  hintText: 'http://192.168.1.27:8080',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            if (await controller.save('')) Get.back<void>();
          },
          child: Text('settings_qr_address_auto_button'.tr),
        ),
        FilledButton(
          onPressed: () async {
            if (input.text.trim().isEmpty) return;
            if (await controller.save(input.text)) Get.back<void>();
          },
          child: Text('common_save'.tr),
        ),
      ],
    ),
  );
  input.dispose();
}
