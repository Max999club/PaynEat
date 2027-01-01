// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: alert for counter QR orders.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/socket_client.dart';
import '../../../../core/services/session_service.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_dialogs.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../../core/utils/app_clock.dart';

/// เมนูนำทาง 1 ช่อง
class HomeDestination {
  const HomeDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.page,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;
}

/// ตัวควบคุมโครงหน้าหลัก — เลือกเมนูที่แสดงตามบทบาทของผู้ใช้
///
/// พนักงานแต่ละคนเห็นเฉพาะสิ่งที่ตัวเองต้องใช้ ทำให้จอไม่รกและลดโอกาสกดผิด
class HomeController extends GetxController {
  HomeController({
    required SessionService session,
    required this.destinationsBuilder,
  }) : _session = session;

  final SessionService _session;

  /// ฟังก์ชันสร้างรายการเมนูจากบทบาท (ฉีดเข้ามาเพื่อให้เทสต์ง่ายและไม่ผูกกับ widget)
  final List<HomeDestination> Function(String role) destinationsBuilder;

  final RxInt currentIndex = 0.obs;
  late final List<HomeDestination> destinations;

  /// บทบาทที่รับเงินหน้าร้าน — ได้แจ้งเตือนเมื่อลูกค้าสั่งผ่าน QR หน้าร้าน (POS MaxIT)
  static const _counterOrderRoles = {
    UserRole.admin,
    UserRole.manager,
    UserRole.cashier,
  };

  VoidCallback? _unsubscribeCounterOrders;

  @override
  void onInit() {
    super.onInit();
    destinations = destinationsBuilder(user?.role ?? UserRole.waiter);
    if (_counterOrderRoles.contains(user?.role)) {
      _unsubscribeCounterOrders = _session.socket.on(
        SocketEvents.orderCreated,
        onOrderCreated,
      );
    }
  }

  @override
  void onClose() {
    _unsubscribeCounterOrders?.call();
    super.onClose();
  }

  /// บิลที่ลูกค้าสั่งเองผ่าน QR หน้าร้าน = บิลกลับบ้านที่ยังเป็นร่างและไม่มีพนักงานผูกอยู่
  ///
  /// บิลนี้ไม่ขึ้นผังโต๊ะ (หน้าแรกของแคชเชียร์) และยังไม่เข้าครัวจนกว่าจะรับเงิน แคชเชียร์จึงต้องได้
  /// แจ้งเตือนทันที พร้อมปุ่มเปิดบิลไปเก็บเงิน
  static bool isCounterOrder(Object? data) {
    if (data is! Map) return false;
    return data['type'] == OrderType.takeaway &&
        data['status'] == OrderStatus.open &&
        data['waiterId'] == null &&
        data['queueNumber'] != null &&
        data['id'] is num;
  }

  void onOrderCreated(dynamic data) {
    if (!isCounterOrder(data)) return;
    final map = data as Map;
    final orderId = (map['id'] as num).toInt();
    final total = (map['total'] as num?) ?? 0;
    AppDialogs.notice(
      'home_counter_order_title'.tr,
      'home_counter_order_message'.trParams({
        'number': '${map['queueNumber']}',
        'total': Formatters.baht(total),
      }),
      actionLabel: 'home_counter_order_open'.tr,
      onAction: () => Get.toNamed<void>(
        AppRoutes.orderDetail,
        arguments: {'orderId': orderId},
      ),
    );
  }

  User? get user => _session.currentUser;

  String get greeting {
    final hour = AppClock.now().hour;
    if (hour < 12) return 'home_greeting_morning'.tr;
    if (hour < 17) return 'home_greeting_afternoon'.tr;
    return 'home_greeting_evening'.tr;
  }

  String get currentTitle =>
      destinations.isEmpty ? '' : destinations[currentIndex.value].label.tr;

  void changeTab(int index) {
    if (index < 0 || index >= destinations.length) return;
    currentIndex.value = index;
  }

  /// ปุ่มบนแถบเตือนการสำรองข้อมูล (ticket 33) — ไปแท็บตั้งค่าที่มีส่วนสำรองข้อมูล
  void openSettings() =>
      changeTab(destinations.indexWhere((d) => d.label == 'home_nav_settings'));
}
