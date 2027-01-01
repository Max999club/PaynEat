// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR for walk-in customers; QR links use the shop LAN address.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../app/config/app_config.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_dialogs.dart';
import '../controllers/counter_qr_controller.dart';
import '../controllers/qr_address_controller.dart';
import 'qr_address_picker.dart';

/// การ์ด QR หน้าร้านบนหน้าตั้งค่า — ถ่ายภาพหน้าจอหรือคัดลอกลิงก์ไปทำป้ายติดหน้าร้าน
class CounterQrCard extends GetView<CounterQrController> {
  const CounterQrCard({super.key});

  @override
  Widget build(BuildContext context) {
    final address = Get.isRegistered<QrAddressController>()
        ? Get.find<QrAddressController>()
        : null;
    return AppCard(
      child: Obx(() {
        final token = controller.token.value;
        final error = controller.errorMessage.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: 'settings_counter_qr_section'.tr,
              subtitle: 'settings_counter_qr_help'.tr,
            ),
            const SizedBox(height: 14),
            if (controller.isLoading.value)
              const Center(child: CircularProgressIndicator())
            else if (error != null)
              Column(
                children: [
                  Text(error, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: controller.load,
                    child: Text('common_retry'.tr),
                  ),
                ],
              )
            else if (token != null)
              _CounterQrContent(
                link:
                    address?.counterLink(token) ??
                    AppConfig.counterOrderLink(token),
                address: address,
              ),
          ],
        );
      }),
    );
  }
}

class _CounterQrContent extends GetView<CounterQrController> {
  const _CounterQrContent({required this.link, this.address});

  final String link;
  final QrAddressController? address;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ColoredBox(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: QrImageView(
                data: link,
                size: 220,
                backgroundColor: Colors.white,
                semanticsLabel: 'settings_counter_qr_section'.tr,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SelectableText(
          link,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        if (address != null && !AppConfig.demoMode) ...[
          const SizedBox(height: 4),
          QrAddressRow(controller: address!),
        ],
        if (AppConfig.demoMode) ...[
          const SizedBox(height: 6),
          Text(
            'settings_counter_qr_demo_note'.tr,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: link));
            AppDialogs.success('table_qr_link_copied'.tr);
          },
          icon: const Icon(Icons.link_rounded, size: 18),
          label: Text('table_qr_copy_link_button'.tr),
        ),
        const SizedBox(height: 8),
        Obx(
          () => TextButton.icon(
            onPressed: controller.isRegenerating.value
                ? null
                : controller.regenerate,
            icon: Icon(
              Icons.refresh_rounded,
              size: 18,
              color: AppColors.dangerInk,
            ),
            label: Text(
              'table_qr_regenerate_button'.tr,
              style: TextStyle(color: AppColors.dangerInk),
            ),
          ),
        ),
      ],
    );
  }
}
