// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: QR links use the shop LAN address.

import '../../features/settings/data/datasources/qr_address_remote_data_source.dart';
import '../../features/settings/domain/entities/qr_address.dart';

/// โหมดสาธิตเปิดจากเว็บสาธารณะ ใช้ที่อยู่ของหน้าที่เปิดอยู่ จำค่าที่ตั้งไว้เฉพาะในหน้านี้
class DemoQrAddressDataSource implements QrAddressRemoteDataSource {
  DemoQrAddressDataSource();

  String? _baseUrl;

  @override
  Future<QrAddress> get() async => QrAddress(baseUrl: _baseUrl);

  @override
  Future<QrAddress> save(String baseUrl) async {
    _baseUrl = baseUrl.isEmpty ? null : baseUrl;
    return QrAddress(baseUrl: _baseUrl);
  }
}
