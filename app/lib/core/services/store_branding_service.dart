// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: show the shop's own name and logo in the app.

import 'package:get/get.dart';

import '../../app/config/app_config.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';

/// ชื่อร้านกับโลโก้ที่ตั้งไว้ในหน้าตั้งค่า ใช้แทนชื่อโปรแกรมที่หน้าเข้าสู่ระบบ เมนูข้าง และหัวเว็บ
///
/// โหลดจาก `GET /settings/public-profile` ซึ่งเปิดได้ก่อน login — ร้านที่ยังไม่ตั้งชื่อ หรือเครื่องที่
/// ต่อเซิร์ฟเวอร์ไม่ได้ จะเห็นชื่อ [AppConfig.appName] ตามเดิม
class StoreBrandingService extends GetxService {
  StoreBrandingService({ApiClient? client}) : _client = client;

  final ApiClient? _client;

  final RxString storeName = ''.obs;
  final RxnString storeLogo = RxnString();

  /// คืน service ถ้าผูกไว้แล้ว — widget test หลายตัวไม่ได้ผูก จึงต้องมีทางเลือกเป็นชื่อเดิม
  static StoreBrandingService? get maybe =>
      Get.isRegistered<StoreBrandingService>()
      ? Get.find<StoreBrandingService>()
      : null;

  String get displayName =>
      storeName.value.trim().isEmpty ? AppConfig.appName : storeName.value;

  Future<void> refreshProfile() async {
    final client = _client;
    if (client == null) return;
    try {
      final result = await client.get(ApiEndpoints.settingsPublicProfile);
      apply(
        name: result.asMap['storeName'] as String?,
        logo: result.asMap['storeLogo'] as String?,
      );
    } catch (_) {
      // หน้าเข้าสู่ระบบยังใช้ได้ด้วยชื่อเดิม ถ้าเซิร์ฟเวอร์ยังไม่พร้อม (เช่นเพิ่งเปิดเครื่อง)
    }
  }

  void apply({String? name, String? logo}) {
    if (name != null) storeName.value = name;
    storeLogo.value = (logo == null || logo.isEmpty) ? null : logo;
  }
}
