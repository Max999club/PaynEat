// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR for walk-in customers.

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';

abstract class CounterQrRemoteDataSource {
  Future<String> getToken();
  Future<String> regenerate();
}

class CounterQrRemoteDataSourceImpl implements CounterQrRemoteDataSource {
  const CounterQrRemoteDataSourceImpl(this._client);

  final ApiClient _client;

  @override
  Future<String> getToken() async {
    final result = await _client.get(ApiEndpoints.counterQr);
    return result.asMap['token'] as String? ?? '';
  }

  @override
  Future<String> regenerate() async {
    final result = await _client.post(ApiEndpoints.counterQrRegenerate);
    return result.asMap['token'] as String? ?? '';
  }
}
