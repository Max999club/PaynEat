// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales before a shop goes live.

import '../../../../core/usecases/result.dart';
import '../entities/test_sales_summary.dart';

abstract class TestSalesRepository {
  Future<Result<TestSalesSummary>> summary();

  /// ลบยอดขายทั้งหมด ระบบสำรองข้อมูลก่อนลบ — คืนจำนวนที่ลบไป
  Future<Result<TestSalesSummary>> clear(String confirmText);
}
