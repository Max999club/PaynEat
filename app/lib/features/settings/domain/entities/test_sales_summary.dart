// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: clear test sales before a shop goes live.

/// จำนวนข้อมูลขายในเครื่อง (ออเดอร์ การชำระเงิน กะ) ที่ปุ่มล้างยอดทดสอบจะลบ
class TestSalesSummary {
  const TestSalesSummary({
    required this.orders,
    required this.payments,
    required this.shifts,
  });

  final int orders;
  final int payments;
  final int shifts;

  bool get isEmpty => orders == 0 && payments == 0 && shifts == 0;
}
