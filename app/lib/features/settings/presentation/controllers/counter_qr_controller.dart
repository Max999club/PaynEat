// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR for walk-in customers.

import 'package:get/get.dart';

import '../../../../core/widgets/app_dialogs.dart';
import '../../domain/usecases/counter_qr_usecases.dart';

/// QR หน้าร้านบนหน้าตั้งค่า — ลูกค้าที่ยืนรอสแกนสั่งเองแล้วได้เลขคิว
class CounterQrController extends GetxController {
  CounterQrController({
    required GetCounterQrTokenUseCase getToken,
    required RegenerateCounterQrTokenUseCase regenerateToken,
  }) : _getToken = getToken,
       _regenerateToken = regenerateToken;

  final GetCounterQrTokenUseCase _getToken;
  final RegenerateCounterQrTokenUseCase _regenerateToken;

  final RxnString token = RxnString();
  final RxBool isLoading = false.obs;
  final RxBool isRegenerating = false.obs;
  final RxnString errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;
    final result = await _getToken();
    isLoading.value = false;
    result.fold(
      onSuccess: (value) => token.value = value.isEmpty ? null : value,
      onFailure: (failure) => errorMessage.value = failure.message,
    );
  }

  /// ต้องยืนยันก่อน เพราะ QR ที่พิมพ์ติดหน้าร้านไว้จะใช้ไม่ได้ทันที
  Future<void> regenerate() async {
    final confirmed = await AppDialogs.confirm(
      title: 'settings_counter_qr_regenerate_confirm_title'.tr,
      message: 'settings_counter_qr_regenerate_confirm_message'.tr,
      confirmLabel: 'table_qr_regenerate_button'.tr,
      destructive: true,
    );
    if (!confirmed) return;

    isRegenerating.value = true;
    final result = await _regenerateToken();
    isRegenerating.value = false;
    result.fold(
      onSuccess: (value) {
        token.value = value;
        AppDialogs.success('settings_counter_qr_regenerate_success'.tr);
      },
      onFailure: (failure) => AppDialogs.error(failure.message),
    );
  }
}
