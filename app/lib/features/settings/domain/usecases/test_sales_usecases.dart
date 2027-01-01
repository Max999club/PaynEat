// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales before a shop goes live.

import '../../../../core/usecases/result.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/test_sales_summary.dart';
import '../repositories/test_sales_repository.dart';

class GetTestSalesSummaryUseCase implements NoParamsUseCase<TestSalesSummary> {
  const GetTestSalesSummaryUseCase(this._repository);

  final TestSalesRepository _repository;

  @override
  Future<Result<TestSalesSummary>> call() => _repository.summary();
}

class ClearTestSalesUseCase implements UseCase<TestSalesSummary, String> {
  const ClearTestSalesUseCase(this._repository);

  final TestSalesRepository _repository;

  @override
  Future<Result<TestSalesSummary>> call(String confirmText) =>
      _repository.clear(confirmText);
}
