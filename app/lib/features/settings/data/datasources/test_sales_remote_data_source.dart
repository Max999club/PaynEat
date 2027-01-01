// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales before a shop goes live.

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/test_sales_summary.dart';

abstract class TestSalesRemoteDataSource {
  Future<TestSalesSummary> summary();
  Future<TestSalesSummary> clear(String confirmText);
}

class TestSalesRemoteDataSourceImpl implements TestSalesRemoteDataSource {
  const TestSalesRemoteDataSourceImpl(this._client);

  final ApiClient _client;

  static TestSalesSummary fromJson(Map<String, dynamic> json) =>
      TestSalesSummary(
        orders: (json['orders'] as num?)?.toInt() ?? 0,
        payments: (json['payments'] as num?)?.toInt() ?? 0,
        shifts: (json['shifts'] as num?)?.toInt() ?? 0,
      );

  @override
  Future<TestSalesSummary> summary() async {
    final result = await _client.get(ApiEndpoints.testSalesSummary);
    return fromJson(result.asMap);
  }

  @override
  Future<TestSalesSummary> clear(String confirmText) async {
    final result = await _client.post(
      ApiEndpoints.testSalesClear,
      body: {'confirm': confirmText},
    );
    final cleared = result.asMap['cleared'];
    return fromJson(cleared is Map<String, dynamic> ? cleared : const {});
  }
}
