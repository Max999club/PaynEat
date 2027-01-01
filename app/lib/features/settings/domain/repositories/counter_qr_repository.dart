// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR for walk-in customers.

import '../../../../core/usecases/result.dart';

/// QR หน้าร้านที่ลูกค้าสแกนสั่งเองแล้วได้เลขคิว (POS MaxIT) — ร้านมี QR เดียว
abstract class CounterQrRepository {
  /// token ของ QR หน้าร้าน ระบบสร้างให้ครั้งแรกที่เปิดดู
  Future<Result<String>> getToken();

  /// เปลี่ยน QR ใหม่ QR เดิมที่พิมพ์ไว้สั่งไม่ได้ทันที
  Future<Result<String>> regenerate();
}
