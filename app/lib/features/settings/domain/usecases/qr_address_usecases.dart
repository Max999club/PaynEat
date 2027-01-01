// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: QR links use the shop LAN address.

import '../../../../core/usecases/result.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/qr_address.dart';
import '../repositories/qr_address_repository.dart';

class GetQrAddressUseCase implements NoParamsUseCase<QrAddress> {
  const GetQrAddressUseCase(this._repository);

  final QrAddressRepository _repository;

  @override
  Future<Result<QrAddress>> call() => _repository.get();
}

class SaveQrAddressUseCase implements UseCase<QrAddress, String> {
  const SaveQrAddressUseCase(this._repository);

  final QrAddressRepository _repository;

  @override
  Future<Result<QrAddress>> call(String baseUrl) => _repository.save(baseUrl);
}
