// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: QR links use the shop LAN address.

/// ที่อยู่ที่ QR หน้าร้านและ QR โต๊ะชี้ไป
class QrAddress {
  const QrAddress({this.baseUrl, this.lanAddresses = const []});

  /// ที่อยู่ที่ร้านตั้งเอง เช่น http://192.168.1.27:8080/ — null = ให้แอปเลือก
  final String? baseUrl;

  /// เลข IP ของเครื่องแม่ข่ายในวง LAN ร้าน ตัวติดตั้งหาให้ทุกครั้งที่ติดตั้งหรืออัปเดต
  final List<String> lanAddresses;
}
