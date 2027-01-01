// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: print from the web app through the shop server.

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:get/get.dart';

import '../../features/order/domain/entities/order.dart';
import '../../features/payment/domain/entities/payment.dart';
import '../../features/settings/domain/entities/printer_profile.dart';
import '../errors/failures.dart';
import '../usecases/result.dart';
import 'printer_transport_stub.dart'
    if (dart.library.io) 'printer_transport_io.dart'
    as transport;
import 'receipt_ticket_builder.dart';

/// ส่งใบเสร็จไปพิมพ์จริงที่เครื่องพิมพ์ความร้อนผ่าน LAN/WiFi (ราว ESC/POS พอร์ต 9100)
///
/// แพลตฟอร์มที่มี `dart:io` (Android/iOS/desktop) ต่อเครื่องพิมพ์เอง — เว็บเปิด TCP socket ตรง ๆ
/// จาก browser ไม่ได้ จึงส่งผ่านเครื่องแม่ข่าย ([PrintRelay]) ถ้าไม่ได้ผูกไว้จะคืนข้อความอธิบายทันที ใบเสร็จบนจอยังใช้งานได้ตาม
/// ปกติเสมอไม่ว่าผลการพิมพ์จะเป็นอย่างไร (ไม่กระทบ demo mode)
/// ส่งคำสั่งพิมพ์ผ่านเครื่องแม่ข่ายแทนการเปิด TCP เอง (POS MaxIT) — ใช้บนเว็บ ซึ่งเปิด socket ไม่ได้
typedef PrintRelay =
    Future<void> Function(String ipAddress, int port, List<int> bytes);

class ReceiptPrinterService {
  ReceiptPrinterService({PrintRelay? webRelay}) : _webRelay = webRelay;

  /// ผูกไว้ใน core_bindings ให้ส่งไป `POST /printing/send` — เทสต์ที่ไม่ผูกจะได้พฤติกรรมเดิม
  final PrintRelay? _webRelay;

  Future<Result<void>> printReceipt({
    required PrinterProfile printer,
    required Order order,
    required Receipt receipt,
  }) => _send(
    () => ReceiptTicketBuilder.forReceipt(
      order: order,
      receipt: receipt,
      printer: printer,
    ),
    printer,
  );

  Future<Result<void>> printTestPage(PrinterProfile printer) =>
      _send(() => ReceiptTicketBuilder.testPage(printer), printer);

  Future<Result<void>> _send(
    Future<List<int>> Function() buildTicket,
    PrinterProfile printer,
  ) async {
    final relay = _webRelay;
    if (kIsWeb && relay == null) {
      return Result.failure(
        UnexpectedFailure('settings_printer_web_not_supported'.tr),
      );
    }
    if (!printer.isConfigured) {
      return Result.failure(
        ValidationFailure('settings_printer_not_configured'.tr),
      );
    }
    try {
      final bytes = await buildTicket();
      final send = kIsWeb ? relay! : transport.sendBytes;
      await send(
        printer.ipAddress,
        printer.port,
        bytes,
      ).timeout(const Duration(seconds: 12));
      return const Result.success(null);
    } catch (e) {
      // ข้อความ exception ดิบ (SocketException: OS Error ...) อ่านไม่รู้เรื่องสำหรับพนักงานหน้าร้าน
      // บอกแค่ที่อยู่เครื่องพิมพ์ที่ลองต่อ + วิธีเช็ค ส่วนรายละเอียดทิ้งไว้ใน log สำหรับช่าง
      debugPrint('ReceiptPrinterService: $e');
      return Result.failure(
        NetworkFailure(
          'settings_printer_print_failed'.trParams({
            'error': '${printer.ipAddress}:${printer.port}',
          }),
        ),
      );
    }
  }
}
