// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR for walk-in customers.

import '../../features/settings/data/datasources/counter_qr_remote_data_source.dart';

/// โหมดสาธิตไม่มีเครื่องแม่ข่าย ลูกค้าสั่งผ่าน QR หน้าร้านไม่ได้จริง แต่หน้าตั้งค่าแสดง QR ให้ดูหน้าตาได้
class DemoCounterQrDataSource implements CounterQrRemoteDataSource {
  DemoCounterQrDataSource();

  String _token = '00000000-0000-4000-8000-00000000c0de';
  int _version = 0;

  @override
  Future<String> getToken() async => _token;

  @override
  Future<String> regenerate() async {
    _version += 1;
    final suffix = _version.toRadixString(16).padLeft(4, '0');
    _token = '00000000-0000-4000-8000-00000000$suffix';
    return _token;
  }
}
