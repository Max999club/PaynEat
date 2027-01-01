// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: store phone, logo and receipt footer settings.

import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/usecases/result.dart';
import '../../domain/entities/store_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_remote_data_source.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._remote);

  final SettingsRemoteDataSource _remote;

  @override
  Future<Result<StoreSettings>> get() => guard(() => _remote.get());

  @override
  Future<Result<StoreSettings>> update({
    String? storeName,
    double? vatRate,
    double? serviceChargeRate,
    bool? vatIncluded,
    String? storeTaxId,
    String? storeAddress,
    String? storeBranch,
    String? storePhone,
    String? storeLogo,
    String? receiptFooter,
    double? pointsEarnRateBaht,
    double? pointsRedeemValueBaht,
    String? promptPayId,
    String? scaleLabelPrefix,
    int? scaleLabelPluDigits,
    double? lateFeeAnnualRatePercent,
    int? lateFeeGraceDays,
    String? timeZone,
    String? dailySummaryEmail,
    String? dailySummaryTime,
  }) => guard(
    () => _remote.update({
      'storeName': ?storeName,
      'vatRate': ?vatRate,
      'serviceChargeRate': ?serviceChargeRate,
      'vatIncluded': ?vatIncluded,
      'storeTaxId': ?storeTaxId,
      'storeAddress': ?storeAddress,
      'storeBranch': ?storeBranch,
      'storePhone': ?storePhone,
      'storeLogo': ?storeLogo,
      'receiptFooter': ?receiptFooter,
      'pointsEarnRateBaht': ?pointsEarnRateBaht,
      'pointsRedeemValueBaht': ?pointsRedeemValueBaht,
      'promptPayId': ?promptPayId,
      'scaleLabelPrefix': ?scaleLabelPrefix,
      'scaleLabelPluDigits': ?scaleLabelPluDigits,
      'lateFeeAnnualRatePercent': ?lateFeeAnnualRatePercent,
      'lateFeeGraceDays': ?lateFeeGraceDays,
      'timeZone': ?timeZone,
      'dailySummaryEmail': ?dailySummaryEmail,
      'dailySummaryTime': ?dailySummaryTime,
    }),
  );

  @override
  Future<Result<String>> sendDailySummary() =>
      guard(() => _remote.sendDailySummary());
}
