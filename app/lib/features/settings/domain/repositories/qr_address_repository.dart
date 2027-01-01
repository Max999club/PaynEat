// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: QR links use the shop LAN address.

import '../../../../core/usecases/result.dart';
import '../entities/qr_address.dart';

abstract class QrAddressRepository {
  Future<Result<QrAddress>> get();

  /// ส่ง "" เพื่อให้แอปเลือกเอง
  Future<Result<QrAddress>> save(String baseUrl);
}
