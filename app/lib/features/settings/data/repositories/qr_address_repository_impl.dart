// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: QR links use the shop LAN address.

import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/usecases/result.dart';
import '../../domain/entities/qr_address.dart';
import '../../domain/repositories/qr_address_repository.dart';
import '../datasources/qr_address_remote_data_source.dart';

class QrAddressRepositoryImpl implements QrAddressRepository {
  const QrAddressRepositoryImpl(this._remote);

  final QrAddressRemoteDataSource _remote;

  @override
  Future<Result<QrAddress>> get() => guard(() => _remote.get());

  @override
  Future<Result<QrAddress>> save(String baseUrl) =>
      guard(() => _remote.save(baseUrl));
}
