// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR for walk-in customers.

import '../../../../core/usecases/result.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/counter_qr_repository.dart';

class GetCounterQrTokenUseCase implements NoParamsUseCase<String> {
  const GetCounterQrTokenUseCase(this._repository);

  final CounterQrRepository _repository;

  @override
  Future<Result<String>> call() => _repository.getToken();
}

class RegenerateCounterQrTokenUseCase implements NoParamsUseCase<String> {
  const RegenerateCounterQrTokenUseCase(this._repository);

  final CounterQrRepository _repository;

  @override
  Future<Result<String>> call() => _repository.regenerate();
}
