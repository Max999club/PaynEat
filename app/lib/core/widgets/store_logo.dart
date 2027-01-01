// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: shop logo from the store settings.

import 'dart:typed_data';

import 'package:flutter/material.dart';

/// แปลงโลโก้ร้านที่เก็บเป็น data URL (`data:image/png;base64,...`) เป็นไบต์รูป
/// คืน null ถ้าว่างหรืออ่านไม่ได้ — ผู้เรียกแสดงไอคอนเดิมแทน
Uint8List? storeLogoBytes(String? dataUrl) {
  if (dataUrl == null || !dataUrl.startsWith('data:image/')) return null;
  try {
    final bytes = UriData.parse(dataUrl).contentAsBytes();
    return bytes.isEmpty ? null : bytes;
  } on FormatException {
    return null;
  }
}

/// โลโก้ร้าน (ตั้งที่ ตั้งค่า > ข้อมูลร้าน) — ไม่มีโลโก้หรือรูปเสียจะแสดง [fallback]
class StoreLogo extends StatelessWidget {
  const StoreLogo({
    super.key,
    required this.dataUrl,
    required this.size,
    required this.fallback,
  });

  final String? dataUrl;
  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final bytes = storeLogoBytes(dataUrl);
    if (bytes == null) return fallback;
    return SizedBox(
      width: size,
      height: size,
      child: Image.memory(
        bytes,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
