// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: store phone, logo and receipt footer settings.

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/store_settings.dart';

abstract class SettingsRemoteDataSource {
  Future<StoreSettings> get();
  Future<StoreSettings> update(Map<String, dynamic> changes);

  /// ส่งสรุปยอดของวันนี้ทันที คืนอีเมลผู้รับ
  Future<String> sendDailySummary();
}

class SettingsRemoteDataSourceImpl implements SettingsRemoteDataSource {
  const SettingsRemoteDataSourceImpl(this._client);

  final ApiClient _client;

  static StoreSettings _fromJson(Map<String, dynamic> json) => StoreSettings(
    storeName: json['storeName'] as String? ?? '',
    currency: json['currency'] as String? ?? 'THB',
    vatRate: (json['vatRate'] as num?)?.toDouble() ?? 0,
    serviceChargeRate: (json['serviceChargeRate'] as num?)?.toDouble() ?? 0,
    vatIncluded: json['vatIncluded'] as bool? ?? false,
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
  Future<StoreSettings> get() async {
    final result = await _client.get(ApiEndpoints.settings);
    return _fromJson(result.asMap);
  }

  @override
  Future<StoreSettings> update(Map<String, dynamic> changes) async {
    final result = await _client.patch(ApiEndpoints.settings, body: changes);
    return _fromJson(result.asMap);
  }

  @override
  Future<String> sendDailySummary() async {
    final result = await _client.post(ApiEndpoints.settingsDailySummarySend);
    return result.asMap['to'] as String? ?? '';
  }
}
