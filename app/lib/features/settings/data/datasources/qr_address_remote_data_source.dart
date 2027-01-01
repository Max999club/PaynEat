// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: QR links use the shop LAN address.

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/qr_address.dart';

abstract class QrAddressRemoteDataSource {
  Future<QrAddress> get();
  Future<QrAddress> save(String baseUrl);
}

class QrAddressRemoteDataSourceImpl implements QrAddressRemoteDataSource {
  const QrAddressRemoteDataSourceImpl(this._client);

  final ApiClient _client;

  static QrAddress fromJson(Map<String, dynamic> json) {
    final base = json['baseUrl'];
    final lan = json['lanAddresses'];
    return QrAddress(
      baseUrl: base is String && base.isNotEmpty ? base : null,
      lanAddresses: lan is List ? lan.whereType<String>().toList() : const [],
    );
  }

  @override
  Future<QrAddress> get() async {
    final result = await _client.get(ApiEndpoints.counterQrAddress);
    return fromJson(result.asMap);
  }

  @override
  Future<QrAddress> save(String baseUrl) async {
    final result = await _client.put(
      ApiEndpoints.counterQrAddress,
      body: {'baseUrl': baseUrl},
    );
    return fromJson(result.asMap);
  }
}
