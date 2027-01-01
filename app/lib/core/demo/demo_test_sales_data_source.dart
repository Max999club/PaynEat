// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales before a shop goes live.

import '../../features/settings/data/datasources/test_sales_remote_data_source.dart';
import '../../features/settings/domain/entities/test_sales_summary.dart';

/// โหมดสาธิตไม่ลบข้อมูลตัวอย่างจริง แสดงว่าไม่มียอดให้ล้าง
class DemoTestSalesDataSource implements TestSalesRemoteDataSource {
  const DemoTestSalesDataSource();

  static const _empty = TestSalesSummary(orders: 0, payments: 0, shifts: 0);

  @override
  Future<TestSalesSummary> summary() async => _empty;

  @override
  Future<TestSalesSummary> clear(String confirmText) async => _empty;
}
