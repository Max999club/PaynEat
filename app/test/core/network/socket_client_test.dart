// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:payneat_pos/core/network/socket_client.dart';

/// เซิร์ฟเวอร์ socket.io จำลองแบบย่อ (engine.io v4 ผ่าน websocket) — จด token ที่ได้รับทุกครั้งที่มีการต่อ
/// และปฏิเสธ token ที่อยู่ใน [rejected] เหมือน io.use ใน backend/src/realtime/socket.js
class _FakeSocketServer {
  _FakeSocketServer._(this._http);

  final HttpServer _http;
  final List<String> tokens = [];
  final Set<String> rejected = {};
  WebSocket? _last;

  String get url => 'http://127.0.0.1:${_http.port}';

  static Future<_FakeSocketServer> start() async {
    final server = _FakeSocketServer._(
      await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    );
    server._http.listen(server._accept);
    return server;
  }

  Future<void> _accept(HttpRequest request) async {
    final ws = await WebSocketTransformer.upgrade(request);
    _last = ws;
    ws.add(
      '0{"sid":"e","upgrades":[],"pingInterval":25000,"pingTimeout":20000}',
    );
    ws.listen((message) {
      if (message is! String || !message.startsWith('40')) return;
      final auth = jsonDecode(message.substring(2)) as Map<String, dynamic>;
      final token = auth['token'] as String;
      tokens.add(token);
      ws.add(
        rejected.contains(token) ? '44{"message":"expired"}' : '40{"sid":"s"}',
      );
    });
  }

  /// เซิร์ฟเวอร์สั่งตัดผู้ใช้ (แพ็กเก็ต DISCONNECT) แบบเดียวกับ disconnectUser ของ backend
  void kick() => _last!.add('41');

  Future<void> close() => _http.close(force: true);
}

Future<void> _until(bool Function() done) async {
  final watch = Stopwatch()..start();
  while (!done()) {
    if (watch.elapsed > const Duration(seconds: 6)) {
      fail('รอเกิน 6 วินาที');
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  late _FakeSocketServer server;
  late SocketClient client;

  setUp(() async {
    server = await _FakeSocketServer.start();
    client = SocketClient();
  });

  tearDown(() async {
    client.disconnect();
    await server.close();
  });

  test(
    'token เดิมหมดอายุ แล้วล็อกอินใหม่ ต้องกลับมาออนไลน์โดยไม่ต้องรีเฟรชหน้า',
    () async {
      server.rejected.add('expired');
      client.connect('expired', url: server.url);
      await _until(() => server.tokens.length == 1);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(client.connected.value, isFalse);

      client.disconnect();
      client.connect('fresh', url: server.url);
      await _until(() => client.connected.value);
      expect(server.tokens, ['expired', 'fresh']);
    },
  );

  test('สลับบัญชี ต้องต่อด้วย token ของบัญชีใหม่ และยังได้รับ event', () async {
    client.connect('first', url: server.url);
    await _until(() => client.connected.value);
    client.connect('second', url: server.url);
    await _until(() => client.connected.value);
    expect(server.tokens, ['first', 'second']);

    Object? received;
    client.on(SocketEvents.tableUpdated, (data) => received = data);
    server._last!.add('42["table:updated",{"id":7}]');
    await _until(() => received != null);
    expect(received, {'id': 7});
  });

  test('เซิร์ฟเวอร์สั่งตัด ต้องต่อใหม่เอง', () async {
    client.connect('user', url: server.url);
    await _until(() => client.connected.value);
    server.kick();
    await _until(() => !client.connected.value);
    await _until(() => client.connected.value);
    expect(server.tokens, ['user', 'user']);
  });

  test('ออกจากระบบระหว่างรอต่อใหม่ ต้องไม่ต่อกลับไปอีก', () async {
    client.connect('user', url: server.url);
    await _until(() => client.connected.value);
    server.kick();
    await _until(() => !client.connected.value);
    client.disconnect();
    await Future<void>.delayed(const Duration(milliseconds: 2500));
    expect(client.connected.value, isFalse);
    expect(server.tokens, ['user']);
  });
}
