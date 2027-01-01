// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: QR links use the shop LAN address.

import 'package:get/get.dart';

import '../../../../app/config/app_config.dart';
import '../../../../core/widgets/app_dialogs.dart';
import '../../domain/usecases/qr_address_usecases.dart';

/// ที่อยู่ที่ QR หน้าร้านและ QR โต๊ะชี้ไป — หน้าจอที่เปิดด้วย localhost บนเครื่องแม่ข่าย
/// จะได้ QR ที่ชี้ไปเลข IP ของเครื่องในวง LAN ร้านแทน มือถือลูกค้าจึงสแกนแล้วเปิดได้
class QrAddressController extends GetxController {
  QrAddressController({
    required GetQrAddressUseCase getAddress,
    required SaveQrAddressUseCase saveAddress,
    Uri? page,
    bool? isWeb,
  }) : _getAddress = getAddress,
       _saveAddress = saveAddress,
       _page = page,
       _isWeb = isWeb;

  final GetQrAddressUseCase _getAddress;
  final SaveQrAddressUseCase _saveAddress;
  final Uri? _page;
  final bool? _isWeb;

  final RxnString saved = RxnString();
  final RxList<String> lanAddresses = <String>[].obs;
  final RxBool isSaving = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final result = await _getAddress();
    result.fold(
      onSuccess: (value) {
        saved.value = value.baseUrl;
        lanAddresses.assignAll(value.lanAddresses);
      },
      // อ่านไม่ได้ก็ยังทำ QR จากที่อยู่ของหน้าที่เปิดอยู่ได้ตามเดิม
      onFailure: (_) {},
    );
  }

  /// ที่อยู่ที่ใช้ทำ QR ตอนนี้
  String get base => AppConfig.qrBase(
    saved: saved.value,
    lanAddresses: lanAddresses,
    page: _page,
    isWeb: _isWeb,
  );

  /// QR ที่ชี้ไป localhost มือถือเปิดไม่ได้ — การ์ดจะเตือนให้เลือกที่อยู่
  bool get isUnreachable =>
      AppConfig.isLoopbackHost(Uri.tryParse(base)?.host ?? '');

  /// ตัวเลือกให้ร้านกดเลือก: เลข IP ในวง LAN ทุกเลข และที่อยู่ของหน้าที่เปิดอยู่ถ้าไม่ใช่ localhost
  List<String> get choices {
    final page = _page ?? Uri.base;
    final options = <String>[
      for (final address in lanAddresses)
        AppConfig.lanBase(address, page: page),
      if ((_isWeb ?? true) && !AppConfig.isLoopbackHost(page.host))
        '${page.origin}${page.path.isEmpty ? '/' : page.path}',
    ];
    return options.toSet().toList();
  }

  String counterLink(String token) =>
      AppConfig.counterOrderLink(token, base: base);

  String tableLink(String qrToken) =>
      AppConfig.selfOrderLink(qrToken, base: base);

  /// ส่ง "" เพื่อกลับไปให้แอปเลือกเอง
  Future<bool> save(String baseUrl) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    final result = await _saveAddress(baseUrl.trim());
    isSaving.value = false;
    return result.fold(
      onSuccess: (value) {
        saved.value = value.baseUrl;
        lanAddresses.assignAll(value.lanAddresses);
        AppDialogs.success('settings_qr_address_saved'.tr);
        return true;
      },
      onFailure: (failure) {
        AppDialogs.error(failure.message);
        return false;
      },
    );
  }
}
