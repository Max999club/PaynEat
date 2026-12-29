// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../app/config/app_config.dart';

/// ชื่อ event ที่ backend ยิงมา (ต้องตรงกับ src/realtime/socket.js)
class SocketEvents {
  const SocketEvents._();

  static const String orderCreated = 'order:created';
  static const String orderUpdated = 'order:updated';
  static const String orderItemUpdated = 'order_item:updated';
  static const String orderPaid = 'order:paid';
  static const String kitchenTicket = 'kitchen:ticket';
  static const String tableUpdated = 'table:updated';
  static const String scaleReading = 'scale:reading';
}

/// ห่อ socket.io ให้ใช้ง่ายและ mock ได้
///
/// จุดสำคัญ: ทุกหน้าจอ subscribe ผ่าน [on] แล้วเก็บฟังก์ชันยกเลิกไว้เรียกตอน dispose
/// เพื่อไม่ให้ listener ค้างและกิน memory
class SocketClient {
  static const Duration _reconnectDelay = Duration(seconds: 2);

  io.Socket? _socket;
  Timer? _reconnectTimer;

  final Map<String, List<void Function(dynamic)>> _handlers = {};
  final ValueNotifier<bool> connected = ValueNotifier<bool>(false);

  bool get isConnected => _socket?.connected ?? false;

  /// [url] ใช้ในเทสต์ E2E ที่ backend สุ่มพอร์ตตอนรัน — แอปจริงใช้ [AppConfig.baseUrl] เสมอ
  void connect(String token, {String? url}) {
    if (_socket != null) disconnect();

    // enableForceNew: ไลบรารีเก็บการเชื่อมต่อไว้ใช้ซ้ำตาม URL พร้อม token ชุดแรก ถ้าไม่บังคับสร้างใหม่
    // การล็อกอินรอบถัดไปจะยังส่ง token เก่า (เช่นใบที่หมดอายุแล้ว) และป้ายค้าง "ออฟไลน์" จนกว่าจะรีเฟรชหน้า
    final socket = io.io(
      url ?? AppConfig.baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .enableForceNew()
          .enableReconnection()
          .setReconnectionDelay(_reconnectDelay.inMilliseconds)
          .build(),
    );

    _socket = socket;

    socket
      ..onConnect((_) => connected.value = true)
      ..onDisconnect((reason) {
        connected.value = false;
        // เซิร์ฟเวอร์สั่งตัดเอง (เช่นเปลี่ยนบทบาท) ไลบรารีจะไม่ต่อใหม่ให้ ถ้าบัญชีถูกปิดไปแล้ว
        // เซิร์ฟเวอร์จะปฏิเสธตอนต่อ และจบที่ onConnectError โดยไม่วนซ้ำ
        if (reason == 'io server disconnect') {
          _reconnectTimer?.cancel();
          _reconnectTimer = Timer(_reconnectDelay, socket.connect);
        }
      })
      ..onConnectError((_) => connected.value = false);

    // ผูก handler ที่ลงทะเบียนไว้ก่อนหน้ากลับเข้ากับ socket ตัวใหม่
    _handlers.forEach((event, handlers) {
      for (final handler in handlers) {
        socket.on(event, handler);
      }
    });
  }

  /// ลงทะเบียนรับ event — คืนฟังก์ชันสำหรับยกเลิกการรับ
  VoidCallback on(String event, void Function(dynamic data) handler) {
    _handlers.putIfAbsent(event, () => []).add(handler);
    _socket?.on(event, handler);

    return () {
      _handlers[event]?.remove(handler);
      _socket?.off(event, handler);
    };
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _socket?.dispose();
    _socket = null;
    connected.value = false;
  }
}
