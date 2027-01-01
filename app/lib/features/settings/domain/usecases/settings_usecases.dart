// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: store phone, logo and receipt footer settings.

import '../../../../core/usecases/result.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/store_settings.dart';
import '../repositories/settings_repository.dart';

class GetSettingsUseCase implements NoParamsUseCase<StoreSettings> {
  const GetSettingsUseCase(this._repository);

  final SettingsRepository _repository;

  @override
  Future<Result<StoreSettings>> call() => _repository.get();
}

/// ส่งสรุปยอดของวันนี้ไปที่อีเมลที่ตั้งไว้ทันที (DECISIONS #105) — คืนอีเมลผู้รับ
class SendDailySummaryUseCase implements NoParamsUseCase<String> {
  const SendDailySummaryUseCase(this._repository);

  final SettingsRepository _repository;

  @override
  Future<Result<String>> call() => _repository.sendDailySummary();
}

class UpdateSettingsParams {
  const UpdateSettingsParams({
    this.storeName,
    this.vatRate,
    this.serviceChargeRate,
    this.vatIncluded,
    this.storeTaxId,
    this.storeAddress,
    this.storeBranch,
    this.storePhone,
    this.storeLogo,
    this.receiptFooter,
    this.pointsEarnRateBaht,
    this.pointsRedeemValueBaht,
    this.promptPayId,
    this.scaleLabelPrefix,
    this.scaleLabelPluDigits,
    this.lateFeeAnnualRatePercent,
    this.lateFeeGraceDays,
    this.timeZone,
    this.dailySummaryEmail,
    this.dailySummaryTime,
  });

  final String? storeName;
  final double? vatRate;
  final double? serviceChargeRate;
  final bool? vatIncluded;
  final String? storeTaxId;
  final String? storeAddress;
  final String? storeBranch;
  final String? storePhone;
  final String? storeLogo;
  final String? receiptFooter;
  final double? pointsEarnRateBaht;
  final double? pointsRedeemValueBaht;
  final String? promptPayId;
  final String? scaleLabelPrefix;
  final int? scaleLabelPluDigits;
  final double? lateFeeAnnualRatePercent;
  final int? lateFeeGraceDays;
  final String? timeZone;
  final String? dailySummaryEmail;
  final String? dailySummaryTime;
}

class UpdateSettingsUseCase
    implements UseCase<StoreSettings, UpdateSettingsParams> {
  const UpdateSettingsUseCase(this._repository);

  final SettingsRepository _repository;

  @override
  Future<Result<StoreSettings>> call(UpdateSettingsParams params) =>
      _repository.update(
        storeName: params.storeName,
        vatRate: params.vatRate,
        serviceChargeRate: params.serviceChargeRate,
        vatIncluded: params.vatIncluded,
        storeTaxId: params.storeTaxId,
        storeAddress: params.storeAddress,
        storeBranch: params.storeBranch,
        storePhone: params.storePhone,
        storeLogo: params.storeLogo,
        receiptFooter: params.receiptFooter,
        pointsEarnRateBaht: params.pointsEarnRateBaht,
        pointsRedeemValueBaht: params.pointsRedeemValueBaht,
        promptPayId: params.promptPayId,
        scaleLabelPrefix: params.scaleLabelPrefix,
        scaleLabelPluDigits: params.scaleLabelPluDigits,
        lateFeeAnnualRatePercent: params.lateFeeAnnualRatePercent,
        lateFeeGraceDays: params.lateFeeGraceDays,
        timeZone: params.timeZone,
        dailySummaryEmail: params.dailySummaryEmail,
        dailySummaryTime: params.dailySummaryTime,
      );
}
