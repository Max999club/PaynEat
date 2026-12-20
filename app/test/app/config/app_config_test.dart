// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:payneat_pos/app/config/app_config.dart';

/// API_BASE_URL=same-origin (ชุดติดตั้งร้าน deploy/shop/) — เว็บต้องเรียก API ที่ host:port เดียวกับหน้าเว็บ
/// แท็บเล็ตที่เปิด http://192.168.1.10:8080 จึงคุยกับเซิร์ฟเวอร์ร้านได้โดยไม่ต้อง build ใหม่ตาม IP
void main() {
  final page = Uri.parse('http://192.168.1.10:8080/#/login');

  test('same-origin บนเว็บใช้ origin ของหน้าเว็บ', () {
    expect(
      AppConfig.resolveBaseUrl(
        AppConfig.sameOrigin,
        isWeb: true,
        webOrigin: page,
      ),
      'http://192.168.1.10:8080',
    );
  });

  test('ค่า URL ที่ตั้งเองยังชนะเหมือนเดิม', () {
    expect(
      AppConfig.resolveBaseUrl(
        'http://10.0.0.5:3000',
        isWeb: true,
        webOrigin: page,
      ),
      'http://10.0.0.5:3000',
    );
  });

  test('same-origin นอกเว็บ (ไม่มี origin ให้อ้างอิง) ถอยไป localhost', () {
    expect(
      AppConfig.resolveBaseUrl(
        AppConfig.sameOrigin,
        isWeb: false,
        webOrigin: page,
      ),
      'http://localhost:3000',
    );
  });
}
