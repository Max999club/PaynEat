// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: store phone, logo and receipt footer settings.

import '../../../../core/usecases/result.dart';
import '../entities/store_settings.dart';

abstract class SettingsRepository {
  Future<Result<StoreSettings>> get();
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
  });

  /// ส่งสรุปยอดของวันนี้ไปที่อีเมลที่ตั้งไว้ทันที (ปุ่ม "ส่งทดสอบ") — คืนอีเมลผู้รับ
  Future<Result<String>> sendDailySummary();
}
