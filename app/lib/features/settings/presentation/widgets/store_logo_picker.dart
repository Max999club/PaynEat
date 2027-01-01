// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: pick the shop logo for receipts and the sign-in screen.

import 'dart:convert';

import 'package:image_picker/image_picker.dart';

/// โลโก้ไม่ต้องใหญ่ — หัวใบเสร็จและหน้าเข้าสู่ระบบแสดงไม่เกินราว 100 px
const int _maxSide = 400;
const int _quality = 85;

/// ขนาดไฟล์สูงสุดก่อน base64 (ต้องตรงกับ backend ที่รับ data URL ไม่เกิน ~400 KB)
const int storeLogoMaxBytes = 280 * 1024;

typedef PickedStoreLogo = ({String dataUrl, int sizeBytes});

/// เปิดคลังภาพ/กล้องให้เลือกโลโก้ร้าน แล้วคืนเป็น data URL — คืน null ถ้าผู้ใช้ยกเลิก
Future<PickedStoreLogo?> pickStoreLogo(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: _maxSide.toDouble(),
    maxHeight: _maxSide.toDouble(),
    imageQuality: _quality,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  final lower = file.name.toLowerCase();
  final mime = switch (file.mimeType) {
    'image/png' || 'image/jpeg' || 'image/webp' => file.mimeType!,
    _ when lower.endsWith('.png') => 'image/png',
    _ when lower.endsWith('.webp') => 'image/webp',
    _ => 'image/jpeg',
  };
  return (
    dataUrl: 'data:$mime;base64,${base64Encode(bytes)}',
    sizeBytes: bytes.length,
  );
}
