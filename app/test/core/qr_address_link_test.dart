// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: QR links use the shop LAN address.

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:payneat_pos/app/config/app_config.dart';
import 'package:payneat_pos/core/usecases/result.dart';
import 'package:payneat_pos/features/settings/domain/entities/qr_address.dart';
import 'package:payneat_pos/features/settings/domain/repositories/qr_address_repository.dart';
import 'package:payneat_pos/features/settings/domain/usecases/qr_address_usecases.dart';
import 'package:payneat_pos/features/settings/presentation/controllers/qr_address_controller.dart';

class _FakeQrAddressRepository implements QrAddressRepository {
  _FakeQrAddressRepository(this.address);

  QrAddress address;

  @override
  Future<Result<QrAddress>> get() async => Result.success(address);

  @override
  Future<Result<QrAddress>> save(String baseUrl) async {
    address = QrAddress(
      baseUrl: baseUrl.isEmpty ? null : baseUrl,
      lanAddresses: address.lanAddresses,
    );
    return Result.success(address);
  }
}

void main() {
  final localhost = Uri.parse('http://localhost:8080/');
  final lanPage = Uri.parse('http://192.168.1.27:8080/');
  const lan = ['10.52.236.229', '192.168.1.27'];

  group('AppConfig.qrBase', () {
    test('เปิดด้วย localhost → ใช้เลข 192.168 ของเครื่องแทน พอร์ตเดิม', () {
      expect(
        AppConfig.qrBase(lanAddresses: lan, page: localhost, isWeb: true),
        'http://192.168.1.27:8080/',
      );
      expect(
        AppConfig.counterOrderLink(
          'abc',
          base: AppConfig.qrBase(
            lanAddresses: lan,
            page: localhost,
            isWeb: true,
          ),
        ),
        'http://192.168.1.27:8080/counter.html#t=abc',
      );
    });

    test('เปิดด้วยเลขในร้านอยู่แล้ว → ใช้ที่อยู่ของหน้านั้นเหมือนเดิม', () {
      expect(
        AppConfig.qrBase(
          lanAddresses: lan,
          page: Uri.parse('http://10.52.236.229:8080/'),
          isWeb: true,
        ),
        'http://10.52.236.229:8080/',
      );
    });

    test('ที่อยู่ที่ร้านตั้งเองชนะเสมอ', () {
      expect(
        AppConfig.qrBase(
          saved: 'http://10.52.236.229:8080/',
          lanAddresses: lan,
          page: localhost,
          isWeb: true,
        ),
        'http://10.52.236.229:8080/',
      );
    });

    test('ไม่มีเลขในวง LAN → ยังเป็น localhost (การ์ดจะเตือน)', () {
      expect(
        AppConfig.qrBase(page: localhost, isWeb: true),
        'http://localhost:8080/',
      );
    });
  });

  group('QrAddressController', () {
    setUp(() => Get.testMode = true);

    test(
      'localhost ไม่มีเลข LAN = เตือน, มีเลขแล้วใช้เลขนั้น, เลือกเลขอื่นแล้วจำไว้',
      () async {
        final repository = _FakeQrAddressRepository(const QrAddress());
        final controller = QrAddressController(
          getAddress: GetQrAddressUseCase(repository),
          saveAddress: SaveQrAddressUseCase(repository),
          page: localhost,
          isWeb: true,
        );
        await controller.load();
        expect(controller.isUnreachable, isTrue);

        repository.address = const QrAddress(lanAddresses: lan);
        await controller.load();
        expect(controller.isUnreachable, isFalse);
        expect(
          controller.tableLink('t1'),
          'http://192.168.1.27:8080/#/order/t1',
        );
        expect(controller.choices, [
          'http://10.52.236.229:8080/',
          'http://192.168.1.27:8080/',
        ]);
      },
    );

    test(
      'หน้าที่เปิดด้วยเลขในร้านมีตัวเลือกเป็นที่อยู่ของหน้านั้นด้วย',
      () async {
        final repository = _FakeQrAddressRepository(const QrAddress());
        final controller = QrAddressController(
          getAddress: GetQrAddressUseCase(repository),
          saveAddress: SaveQrAddressUseCase(repository),
          page: lanPage,
          isWeb: true,
        );
        await controller.load();
        expect(controller.choices, ['http://192.168.1.27:8080/']);
        expect(
          controller.counterLink('x'),
          'http://192.168.1.27:8080/counter.html#t=x',
        );
      },
    );
  });
}
