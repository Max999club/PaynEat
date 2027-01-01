// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR for walk-in customers.

import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/usecases/result.dart';
import '../../domain/repositories/counter_qr_repository.dart';
import '../datasources/counter_qr_remote_data_source.dart';

class CounterQrRepositoryImpl implements CounterQrRepository {
  const CounterQrRepositoryImpl(this._remote);

  final CounterQrRemoteDataSource _remote;

  @override
  Future<Result<String>> getToken() => guard(() => _remote.getToken());

  @override
  Future<Result<String>> regenerate() => guard(() => _remote.regenerate());
}
