// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: print relay and store branding.

import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:get/get.dart';

import '../../config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/socket_client.dart';
import '../../../core/printing/receipt_printer_service.dart';
import '../../../core/scanning/camera_barcode_scanner.dart';
import '../../../core/services/printer_settings_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/services/store_branding_service.dart';
import '../../../features/auth/presentation/controllers/auth_controller.dart';

/// service พื้นฐานที่ใช้ร่วมกันทุกโดเมน (network client, session, printer) — ผูกก่อน data
/// source/repository/use case ของทุกโดเมนเสมอ เพราะหลายจุดพึ่ง `ApiClient`/`SessionService`
void bindCoreServices(StorageService storage) {
  Get.put<SocketClient>(SocketClient(), permanent: true);
  Get.put<ApiClient>(
    ApiClient(
      tokenProvider: () => storage.token,
      onUnauthorized: () {
        if (Get.isRegistered<AuthController>()) {
          Get.find<AuthController>().handleSessionExpired();
        }
      },
    ),
    permanent: true,
  );
  Get.put<SessionService>(
    SessionService(storage: storage, socket: Get.find<SocketClient>()),
    permanent: true,
  );
  Get.put<PrinterSettingsService>(
    PrinterSettingsService(storage: storage),
    permanent: true,
  );
  // POS MaxIT: หน้าเว็บบนมือถือ/แท็บเล็ตส่งคำสั่งพิมพ์ให้เครื่องแม่ข่ายส่งต่อไปเครื่องพิมพ์ LAN
  Get.lazyPut<ReceiptPrinterService>(
    () => ReceiptPrinterService(
      webRelay: (ipAddress, port, bytes) async {
        await Get.find<ApiClient>().post(
          ApiEndpoints.printingSend,
          body: {'host': ipAddress, 'port': port, 'data': base64Encode(bytes)},
        );
      },
    ),
    fenix: true,
  );
  // POS MaxIT: ชื่อร้านกับโลโก้ของร้านที่หน้าเข้าสู่ระบบและเมนูข้าง — โหลดก่อน login เฉพาะเว็บ
  // (ชุดร้านใช้หน้าเว็บทุกเครื่อง) แอป Android/เทสต์จึงไม่ยิงคำขอตอนเปิดแอป และได้ชื่อร้านตอนบันทึกตั้งค่า
  final branding = Get.put<StoreBrandingService>(
    StoreBrandingService(client: Get.find<ApiClient>()),
    permanent: true,
  );
  if (kIsWeb && !AppConfig.demoMode) branding.refreshProfile();
  Get.lazyPut<CameraBarcodeScanner>(
    () => const MobileCameraBarcodeScanner(),
    fenix: true,
  );
}
