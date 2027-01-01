// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales before a shop goes live.

import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/usecases/result.dart';
import '../../domain/entities/test_sales_summary.dart';
import '../../domain/repositories/test_sales_repository.dart';
import '../datasources/test_sales_remote_data_source.dart';

class TestSalesRepositoryImpl implements TestSalesRepository {
  const TestSalesRepositoryImpl(this._remote);

  final TestSalesRemoteDataSource _remote;

  @override
  Future<Result<TestSalesSummary>> summary() => guard(() => _remote.summary());

  @override
  Future<Result<TestSalesSummary>> clear(String confirmText) =>
      guard(() => _remote.clear(confirmText));
}
