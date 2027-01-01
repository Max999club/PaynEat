// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027.

import 'package:flutter_test/flutter_test.dart';
import 'package:payneat_pos/app/config/app_config.dart';
import 'package:payneat_pos/core/services/store_branding_service.dart';
import 'package:payneat_pos/core/widgets/store_logo.dart';

const _png1px =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

void main() {
  group('StoreBrandingService', () {
    test('ยังไม่ตั้งชื่อร้าน ใช้ชื่อโปรแกรม POS MaxIT', () {
      final branding = StoreBrandingService();
      expect(branding.displayName, AppConfig.appName);
      expect(AppConfig.appName, 'POS MaxIT');
    });

    test('ตั้งชื่อร้านและโลโก้แล้วแสดงของร้าน ลบโลโก้ด้วยค่าว่างได้', () {
      final branding = StoreBrandingService()
        ..apply(name: 'ร้านข้าวมันไก่ป้าแดง', logo: _png1px);
      expect(branding.displayName, 'ร้านข้าวมันไก่ป้าแดง');
      expect(branding.storeLogo.value, _png1px);

      branding.apply(logo: '');
      expect(branding.storeLogo.value, isNull);
      expect(branding.displayName, 'ร้านข้าวมันไก่ป้าแดง');
    });

    test('ไม่มี client ก็ refreshProfile ได้โดยไม่ error', () async {
      await StoreBrandingService().refreshProfile();
    });
  });

  group('storeLogoBytes', () {
    test('อ่าน data URL รูปได้', () {
      expect(storeLogoBytes(_png1px), isNotEmpty);
    });

    test('ค่าว่าง ไม่ใช่รูป หรือเสีย คืน null', () {
      expect(storeLogoBytes(null), isNull);
      expect(storeLogoBytes(''), isNull);
      expect(storeLogoBytes('https://example.com/logo.png'), isNull);
      expect(storeLogoBytes('data:image/png;base64,%%%'), isNull);
    });
  });
}
