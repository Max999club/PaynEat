// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: store phone, logo and receipt footer settings.

part of 'demo_data_sources.dart';

class DemoSettingsDataSource implements SettingsRemoteDataSource {
  const DemoSettingsDataSource(this._store, this._auth);

  final DemoStore _store;
  final DemoAuthDataSource _auth;

  StoreSettings _map(Map<String, dynamic> json) => StoreSettings(
    storeName: json['storeName'] as String,
    currency: json['currency'] as String,
    vatRate: (json['vatRate'] as num).toDouble(),
    serviceChargeRate: (json['serviceChargeRate'] as num).toDouble(),
    vatIncluded: json['vatIncluded'] as bool,
    storeTaxId: json['storeTaxId'] as String?,
    storeAddress: json['storeAddress'] as String?,
    storeBranch: json['storeBranch'] as String?,
    storePhone: json['storePhone'] as String?,
    storeLogo: json['storeLogo'] as String?,
    receiptFooter: json['receiptFooter'] as String?,
    pointsEarnRateBaht: (json['pointsEarnRateBaht'] as num?)?.toDouble() ?? 25,
    pointsRedeemValueBaht:
        (json['pointsRedeemValueBaht'] as num?)?.toDouble() ?? 1,
    promptPayId: json['promptPayId'] as String?,
    scaleLabelPrefix: json['scaleLabelPrefix'] as String? ?? '20',
    scaleLabelPluDigits: (json['scaleLabelPluDigits'] as num?)?.toInt() ?? 5,
    lateFeeAnnualRatePercent:
        (json['lateFeeAnnualRatePercent'] as num?)?.toDouble() ?? 0,
    lateFeeGraceDays: (json['lateFeeGraceDays'] as num?)?.toInt() ?? 0,
    timeZone: json['timeZone'] as String? ?? StoreSettings.defaultTimeZone,
    emailEnabled: json['emailEnabled'] as bool? ?? false,
    dailySummaryEmail: json['dailySummaryEmail'] as String? ?? '',
    dailySummaryTime: json['dailySummaryTime'] as String? ?? '23:00',
  );

  @override
  Future<StoreSettings> get() => _delayed(() => _map(_store.settings));

  @override
  Future<StoreSettings> update(Map<String, dynamic> changes) => _delayed(
    () => _map(_store.updateSettings(changes, actorId: _auth.currentUserId)),
  );

  /// โหมดสาธิตจำลองการส่ง (เหมือนส่งเอกสารทางอีเมล ticket 23) — ไม่มีอีเมลออกไปจริง
  @override
  Future<String> sendDailySummary() => _delayed(() {
    final to = (_store.settings['dailySummaryEmail'] as String? ?? '').trim();
    if (to.isEmpty) {
      throw ApiException(
        message: 'settings_daily_summary_no_email'.tr,
        statusCode: 400,
      );
    }
    return to;
  });
}
