// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: store phone/logo/footer settings.

import 'package:flutter_test/flutter_test.dart';
import 'package:payneat_pos/core/constants/app_constants.dart';
import 'package:payneat_pos/core/errors/failures.dart';
import 'package:payneat_pos/core/services/offline_order_queue_service.dart';
import 'package:payneat_pos/core/services/storage_service.dart';
import 'package:payneat_pos/core/usecases/result.dart';
import 'package:payneat_pos/features/menu/domain/entities/menu_item.dart';
import 'package:payneat_pos/features/menu/domain/entities/menu_option.dart';
import 'package:payneat_pos/features/order/domain/entities/order_item_payload.dart';
import 'package:payneat_pos/features/order/domain/entities/order.dart';
import 'package:payneat_pos/features/order/domain/repositories/order_repository.dart';
import 'package:payneat_pos/features/order/domain/services/barcode_resolver.dart';
import 'package:payneat_pos/features/order/domain/usecases/order_usecases.dart';
import 'package:payneat_pos/features/order/presentation/controllers/cart_controller.dart';
import 'package:payneat_pos/features/settings/domain/entities/store_settings.dart';
import 'package:payneat_pos/features/settings/domain/repositories/settings_repository.dart';
import 'package:payneat_pos/features/settings/domain/usecases/settings_usecases.dart';

/// repository ปลอมสำหรับเทสต์ — เป็นไปได้เพราะ controller พึ่งพา abstract ไม่ใช่ HTTP จริง
/// นี่คือประโยชน์ที่จับต้องได้ของการแยกชั้นแบบ Clean Architecture
class _FakeOrderRepository implements OrderRepository {
  @override
  Future<Result<Order>> createOrder({
    required String type,
    int? tableId,
    int? customerId,
    required int guestCount,
    String? note,
    required List<OrderItemPayload> items,
  }) async => Result.failure(UnexpectedFailureStub());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSettingsRepository implements SettingsRepository {
  @override
  Future<Result<String>> sendDailySummary() async => const Result.success('');

  @override
  Future<Result<StoreSettings>> get() async => const Result.success(
    StoreSettings(
      storeName: 'ร้านทดสอบ',
      currency: 'THB',
      vatRate: 0.07,
      serviceChargeRate: 0.1,
      vatIncluded: false,
    ),
  );

  @override
  Future<Result<StoreSettings>> update({
    String? storeName,
    double? vatRate,
    double? serviceChargeRate,
    bool? vatIncluded,
    String? storeTaxId,
    String? storeAddress,
    String? storeBranch,
    String? storePhone,
    String? storeLogo,
    String? receiptFooter,
    double? pointsEarnRateBaht,
    double? pointsRedeemValueBaht,
    String? promptPayId,
    String? scaleLabelPrefix,
    int? scaleLabelPluDigits,
    double? lateFeeAnnualRatePercent,
    int? lateFeeGraceDays,
    String? timeZone,
    String? dailySummaryEmail,
    String? dailySummaryTime,
  }) async => get();
}

void main() {
  late CartController controller;

  const padkrapao = MenuItem(
    id: 10,
    categoryId: 1,
    name: 'ผัดกะเพรา',
    price: 75,
  );
  const somtum = MenuItem(id: 11, categoryId: 2, name: 'ส้มตำไทย', price: 80);
  const egg = MenuOption(id: 1, name: 'ไข่ดาว', priceDelta: 15);

  setUp(() {
    final orderRepository = _FakeOrderRepository();
    controller = CartController(
      createOrder: CreateOrderUseCase(orderRepository),
      addItems: AddOrderItemsUseCase(orderRepository),
      sendToKitchen: SendToKitchenUseCase(orderRepository),
      getSettings: GetSettingsUseCase(_FakeSettingsRepository()),
      offlineQueue: OfflineOrderQueueService(
        storage: StorageService.memory(),
        orderRepository: orderRepository,
      ),
    );
  });

  group('CartController', () {
    test('เริ่มต้นตะกร้าว่าง', () {
      expect(controller.isEmpty, isTrue);
      expect(controller.totalQuantity, 0);
      expect(controller.subtotal, 0);
    });

    test(
      'เพิ่มเมนูซ้ำที่ตัวเลือกเหมือนกัน จะรวมเป็นบรรทัดเดียวและเพิ่มจำนวน',
      () {
        controller.addItem(padkrapao, options: [egg]);
        controller.addItem(padkrapao, quantity: 2, options: [egg]);

        expect(controller.lines.length, 1);
        expect(controller.lines.first.quantity, 3);
        expect(controller.subtotal, 270); // (75 + 15) x 3
      },
    );

    test('เพิ่มเมนูเดียวกันแต่โน้ตต่างกัน จะแยกเป็นคนละบรรทัด', () {
      controller.addItem(padkrapao);
      controller.addItem(padkrapao, note: 'ไม่ใส่ผัก');

      expect(controller.lines.length, 2);
      expect(controller.totalQuantity, 2);
    });

    test('ปรับจำนวนเป็น 0 เท่ากับลบรายการนั้นออก', () {
      controller.addItem(padkrapao);
      controller.addItem(somtum);

      controller.updateQuantity(0, 0);

      expect(controller.lines.length, 1);
      expect(controller.lines.first.menuItem.id, somtum.id);
    });

    test('ล้างตะกร้าแล้วต้องไม่เหลือรายการ', () {
      controller.addItem(padkrapao);
      controller.addItem(somtum);

      controller.clear();

      expect(controller.isEmpty, isTrue);
    });

    test('จำนวนลูกค้าถูกจำกัดไม่ให้ต่ำกว่า 1', () {
      controller.setGuestCount(0);
      expect(controller.guestCount.value, 1);

      controller.setGuestCount(8);
      expect(controller.guestCount.value, 8);
    });

    test('ยอดตัวอย่างคิด service charge และ VAT ตามค่าตั้งค่าเริ่มต้น', () {
      controller.addItem(padkrapao, quantity: 2); // 150

      final preview = controller.preview;

      expect(preview.subtotal, 150);
      expect(preview.serviceCharge, 15);
      expect(preview.total, 176.55);
    });

    test(
      'onInit ไม่มี Get.arguments เลย (มาจากปุ่ม "สั่งกลับบ้าน/เดลิเวอรี่" ตรงๆ ไม่ผ่านการแตะโต๊ะ) '
      '→ ต้องตกเป็นกลับบ้านเหมือนกัน ไม่ใช่ทานที่ร้าน (ดู docs/tickets/10-takeaway-delivery-flow.md)',
      () {
        controller.onInit();

        expect(controller.tableId, isNull);
        expect(controller.orderType.value, OrderType.takeaway);
      },
    );
  });

  // ขายตามน้ำหนัก + สแกนบาร์โค้ด/ฉลากตาชั่ง (ดู docs/tickets/18-sell-by-weight.md, 19-barcode-scale.md)
  group('CartController สินค้าชั่งน้ำหนักและการสแกน', () {
    const ribeye = MenuItem(
      id: 20,
      categoryId: 8,
      name: 'ริบอาย',
      price: 890,
      soldByWeight: true,
      scalePlu: '101',
    );
    const sauce = MenuItem(
      id: 21,
      categoryId: 2,
      name: 'ซอสจิ้มจุ่ม',
      price: 59,
      barcode: '8851234567898',
    );
    const menu = [ribeye, sauce, padkrapao];

    test(
      'สินค้าชั่งน้ำหนักเป็นบรรทัดใหม่ทุกถุง และส่ง weightGrams ไป backend',
      () {
        controller.addWeighedItem(ribeye, 485);
        controller.addWeighedItem(ribeye, 485);

        expect(controller.lines.length, 2);
        expect(controller.subtotal, 863.3); // 431.65 × 2
        final payload = cartToPayload(controller.lines);
        expect(payload.map((item) => item.weightGrams), [485, 485]);
        expect(payload.map((item) => item.quantity), [1, 1]);
      },
    );

    test('ปรับจำนวนสินค้าชั่งน้ำหนักไม่ได้ แต่ชั่งใหม่ได้', () {
      controller.addWeighedItem(ribeye, 485);

      controller.updateQuantity(0, 3);
      expect(controller.lines.first.quantity, 1);

      controller.updateWeight(0, 1000);
      expect(controller.lines.first.weightGrams, 1000);
      expect(controller.subtotal, 890);

      controller.updateQuantity(0, 0);
      expect(controller.isEmpty, isTrue, reason: 'ลดเป็น 0 ยังลบบรรทัดได้');
    });

    test('สแกนฉลากตาชั่งแล้วลงตะกร้าพร้อมน้ำหนักทันที', () {
      // 20 + 00101 + 00485 + check digit 1
      final result = controller.applyScan('2000101004851', menu);

      expect(result, isA<ScannedWeighedItem>());
      expect(controller.lines.single.weightGrams, 485);
    });

    test('สแกนบาร์โค้ดสินค้าชิ้นซ้ำ = เพิ่มจำนวนในบรรทัดเดิม', () {
      controller.applyScan('8851234567898', menu);
      controller.applyScan('8851234567898', menu);

      expect(controller.lines.single.quantity, 2);
    });

    test('สแกนแล้วไม่พบ/check digit ผิด → ตะกร้าไม่เปลี่ยน', () {
      expect(controller.applyScan('0000', menu), isA<ScanNotFound>());
      expect(
        controller.applyScan('2000101004850', menu),
        isA<ScanBadCheckDigit>(),
      );
      expect(controller.isEmpty, isTrue);
    });
  });
}

/// Failure ตัวอย่างสำหรับ repository ปลอม
class UnexpectedFailureStub extends UnexpectedFailure {
  UnexpectedFailureStub() : super('ไม่ได้ใช้งานในเทสต์นี้');
}
