// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: receipt header/footer settings and credits; counter QR; QR address; clear test sales.

/// ข้อความในหน้าตั้งค่าร้าน (SettingsPage) และตัวสลับภาษา
const Map<String, String> settingsTranslationsTh = {
  'settings_store_info_title': 'ข้อมูลร้าน',
  'settings_store_info_subtitle': 'ชื่อร้านจะแสดงบนใบเสร็จ',
  'settings_store_name_label': 'ชื่อร้าน',
  'settings_time_zone_label': 'เขตเวลาของร้าน',
  'settings_time_zone_helper':
      'ใช้ตัดวันของรายงานและเลขเอกสาร เลือกจากรายการหรือพิมพ์ชื่อแบบ Asia/Bangkok',
  'settings_time_zone_invalid':
      'เขตเวลาต้องเป็นชื่อแบบ IANA เช่น Asia/Bangkok หรือ UTC',
  'settings_bill_calc_title': 'การคำนวณบิล',
  'settings_bill_calc_subtitle': 'มีผลกับทุกออเดอร์ที่เปิดใหม่หลังจากนี้',
  'settings_vat_label': 'VAT',
  'settings_service_charge_label': 'Service Charge',
  'settings_vat_included_title': 'ราคาเมนูรวม VAT แล้ว',
  'settings_vat_included_subtitle':
      'ถ้าเปิด ระบบจะถอด VAT ออกมาแสดงแทนการบวกเพิ่ม',
  'settings_save_button': 'บันทึกการตั้งค่า',
  'settings_vat_range_error': 'VAT ต้องอยู่ระหว่าง 0-100',
  'settings_service_charge_range_error': 'Service Charge ต้องอยู่ระหว่าง 0-100',
  'settings_saved_success': 'บันทึกการตั้งค่าแล้ว',

  'settings_tax_invoice_title': 'ข้อมูลสำหรับออกใบกำกับภาษี',
  'settings_tax_invoice_subtitle':
      'ต้องตั้งค่าเลขผู้เสียภาษีและที่อยู่ร้านก่อน จึงจะออกใบกำกับภาษีได้',
  'settings_store_tax_id_label': 'เลขประจำตัวผู้เสียภาษี',
  'settings_store_tax_id_hint': '13 หลัก',
  'settings_store_address_label': 'ที่อยู่ร้าน',
  'settings_store_branch_label': 'สาขา',
  'settings_receipt_header_title': 'หัวและท้ายใบเสร็จ',
  'settings_receipt_header_subtitle':
      'โลโก้และเบอร์โทรขึ้นหัวใบเสร็จ ชื่อร้านกับโลโก้ขึ้นหน้าเข้าสู่ระบบด้วย',
  'settings_store_phone_label': 'เบอร์โทรร้าน',
  'settings_store_phone_hint': 'เช่น 089-600-8999',
  'settings_receipt_footer_label': 'ข้อความท้ายใบเสร็จ',
  'settings_receipt_footer_hint': 'เว้นว่าง = ขอบคุณที่ใช้บริการ',
  'settings_store_logo_pick': 'เลือกโลโก้',
  'settings_store_logo_remove': 'ลบโลโก้',
  'settings_store_logo_too_large':
      'รูปโลโก้ใหญ่เกินไป ลองใช้รูปที่เล็กลงหรือเป็นไฟล์ PNG/JPG ธรรมดา',
  'settings_about_based_on_label': 'พัฒนาต่อจาก',
  'settings_about_based_on_value':
      'PaynEat โดย Suruch Chakrapeesirisuk (Apache-2.0)',
  'settings_store_branch_hint': 'เช่น สำนักงานใหญ่, สาขาที่ 001',

  'settings_promptpay_title': 'พร้อมเพย์',
  'settings_promptpay_subtitle':
      'ต้องตั้งค่าก่อน ช่องทางจ่าย "QR" จึงจะแสดง QR พร้อมเพย์จริงให้ลูกค้าสแกนได้',
  'settings_promptpay_id_label': 'เลขพร้อมเพย์',
  'settings_promptpay_id_hint': 'เบอร์โทร/เลขบัตรประชาชน/เลขผู้เสียภาษี',
  'settings_promptpay_not_configured_error':
      'ร้านยังไม่ได้ตั้งค่าเลขพร้อมเพย์ (ตั้งได้ที่หน้าตั้งค่าระบบ)',

  'settings_printer_title': 'เครื่องพิมพ์ใบเสร็จ',
  'settings_printer_subtitle':
      'พิมพ์ผ่านเครื่องพิมพ์ความร้อนบนวง LAN/WiFi เดียวกัน (ยังไม่รองรับบนเว็บ)',
  'settings_printer_enable_title': 'เปิดใช้เครื่องพิมพ์นี้',
  'settings_printer_enable_subtitle': 'ปิดไว้ = ใช้ใบเสร็จบนจอเหมือนเดิม',
  'settings_printer_ip_label': 'IP เครื่องพิมพ์',
  'settings_printer_ip_hint': 'เช่น 192.168.1.50',
  'settings_printer_port_label': 'พอร์ต',
  'settings_printer_paper_58mm': '58 มม.',
  'settings_printer_paper_80mm': '80 มม.',
  'settings_printer_test_button': 'ทดสอบพิมพ์',
  'settings_printer_ip_required': 'กรุณากรอก IP เครื่องพิมพ์',
  'settings_printer_port_invalid': 'พอร์ตไม่ถูกต้อง',
  'settings_printer_saved_success': 'บันทึกการตั้งค่าเครื่องพิมพ์แล้ว',
  'settings_printer_test_success': 'พิมพ์ทดสอบสำเร็จ',
  'settings_printer_web_not_supported':
      'พิมพ์ผ่านเครื่องพิมพ์ความร้อนยังไม่รองรับบนเว็บ ใช้ใบเสร็จบนจอแทนได้',
  'settings_printer_not_configured':
      'ยังไม่ได้ตั้งค่าเครื่องพิมพ์ ไปที่ตั้งค่า > เครื่องพิมพ์ใบเสร็จ',
  'settings_printer_print_failed':
      'พิมพ์ใบเสร็จไม่สำเร็จ: เชื่อมต่อเครื่องพิมพ์ @error ไม่ได้ — ตรวจว่าเปิดเครื่องและอยู่ Wi-Fi เดียวกัน',
  'settings_printer_platform_not_supported':
      'ไม่รองรับการเชื่อมต่อเครื่องพิมพ์บนแพลตฟอร์มนี้',

  'settings_about_title': 'เกี่ยวกับระบบ',
  'settings_about_app_label': 'แอปพลิเคชัน',
  'settings_about_version_label': 'เวอร์ชัน',
  'settings_about_server_label': 'เซิร์ฟเวอร์',

  'settings_language_title': 'ภาษา',
  'settings_language_subtitle': 'เปลี่ยนภาษาที่แสดงในแอปทันที',
  'settings_language_th': 'ไทย',
  'settings_language_en': 'English',
  'settings_language_ko': '한국어',
  'settings_contrast_title': 'ความคมชัดของหน้าจอ',
  'settings_contrast_subtitle':
      'เลือก "สูง" ถ้าจอโดนแดด อยู่ในครัว หรือมองเห็นตัวหนังสือไม่ชัด',
  'settings_contrast_standard': 'ปกติ',
  'settings_contrast_high': 'สูง',
  'settings_dark_title': 'โหมดมืด',
  'settings_dark_subtitle': 'พื้นสีเข้ม ถนอมสายตาตอนกลางคืนหรือในร้านที่ไฟสลัว',
  'settings_dark_off': 'สว่าง',
  'settings_dark_on': 'มืด',
  'settings_daily_summary_title': 'สรุปยอดประจำวันทางอีเมล',
  'settings_daily_summary_subtitle':
      'ส่งยอดขาย ช่องทางชำระ และเมนูขายดีของวันนั้นเป็นข้อความอ่านง่ายทุกวันตามเวลาที่ตั้ง',
  'settings_daily_summary_email_label': 'อีเมลผู้รับ',
  'settings_daily_summary_email_helper':
      'หลายคนคั่นด้วยเครื่องหมาย , — เว้นว่างไว้ = ไม่ส่ง',
  'settings_daily_summary_time_label': 'ส่งทุกวันเวลา @time น.',
  'settings_daily_summary_send_button': 'ส่งทดสอบตอนนี้',
  'settings_daily_summary_sent': 'ส่งสรุปยอดวันนี้ไปที่ @to แล้ว',
  'settings_daily_summary_invalid':
      'อีเมลผู้รับสรุปยอดไม่ถูกต้อง (หลายคนคั่นด้วย ,) หรือเวลาไม่ใช่ HH:MM',
  'settings_daily_summary_no_email':
      'ยังไม่ได้ตั้งอีเมลผู้รับสรุปยอดประจำวัน — กรอกอีเมลแล้วกดบันทึกก่อน',

  'settings_loyalty_title': 'แต้มสะสม',
  'settings_loyalty_subtitle': 'อัตราแลกแต้ม มีผลกับทุกออเดอร์หลังจากนี้',
  'settings_points_earn_rate_label': 'จ่ายกี่บาทได้ 1 แต้ม',
  'settings_points_redeem_value_label': 'มูลค่า 1 แต้มตอนใช้แลกส่วนลด',
  'settings_points_baht_per_point': 'บาท',
  'settings_points_earn_rate_error': 'ยอดซื้อต่อ 1 แต้มต้องอย่างน้อย 0.01 บาท',
  'settings_points_redeem_value_error': 'มูลค่า 1 แต้มต้องอย่างน้อย 0.01 บาท',

  // ขายตามน้ำหนัก/บาร์โค้ด/ขายเชื่อ (tickets 18–20)
  'settings_scale_title': 'ฉลากตาชั่ง (บาร์โค้ดน้ำหนัก)',
  'settings_scale_subtitle':
      'ให้ตรงกับที่ตั้งไว้ในตาชั่งพิมพ์ฉลาก — สแกนฉลากแล้วได้ทั้งสินค้าและน้ำหนัก',
  'settings_scale_prefix_label': 'รหัสนำหน้า (prefix)',
  'settings_scale_plu_digits_label': 'จำนวนหลักของ PLU',
  'settings_scale_example':
      'EAN-13 = prefix + PLU @plu หลัก + น้ำหนัก (กรัม) + check digit',
  'settings_scale_label_invalid':
      'รูปแบบฉลากตาชั่ง: prefix ขึ้นต้นด้วย 2 (1–3 หลัก) และต้องเหลือหลักน้ำหนัก 4–6 หลัก',
  'settings_receivable_title': 'ลูกหนี้ขายเชื่อ',
  'settings_receivable_subtitle': 'ดอกเบี้ยผิดนัดชำระ และการส่งเอกสารทางอีเมล',
  'settings_late_fee_rate_label': 'ดอกเบี้ยผิดนัด',
  'settings_late_fee_rate_suffix': '% ต่อปี',
  'settings_late_fee_rate_helper': 'ใส่ 0 = ไม่คิดดอกเบี้ย',
  'settings_late_fee_grace_label': 'ผ่อนผันหลังครบกำหนด',
  'settings_late_fee_grace_suffix': 'วัน',
  'settings_late_fee_invalid':
      'ดอกเบี้ยผิดนัดต้องอยู่ระหว่าง 0–15% ต่อปี และวันผ่อนผัน 0–365 วัน',
  'settings_email_enabled':
      'ส่งใบวางบิล/เอกสารลูกหนี้เป็น PDF ทางอีเมลได้ (เซิร์ฟเวอร์ตั้งค่า SMTP แล้ว)',
  'settings_email_disabled':
      'ยังส่งอีเมลไม่ได้ — ผู้ดูแลเซิร์ฟเวอร์ต้องตั้ง SMTP_HOST ใน .env (ดาวน์โหลด PDF ยังใช้ได้)',
  // POS MaxIT: QR หน้าร้านให้ลูกค้าสั่งเองแล้วได้เลขคิว
  'settings_counter_qr_section': 'QR สั่งเองหน้าร้าน',
  'settings_counter_qr_help':
      'ลูกค้าที่ยืนรอสแกน QR นี้เพื่อสั่งเองแล้วได้เลขคิวบนมือถือ บิลขึ้นที่หน้าออเดอร์ว่ายังไม่ส่งครัว ครัวเริ่มทำหลังแคชเชียร์รับเงิน',
  'settings_counter_qr_regenerate_confirm_title': 'เปลี่ยน QR หน้าร้าน?',
  'settings_counter_qr_regenerate_confirm_message':
      'QR เดิมที่พิมพ์ไว้จะสั่งไม่ได้ทันที ต้องพิมพ์ QR ใหม่ไปติดแทน บัตรคิวที่ลูกค้าได้ไปแล้วยังใช้ได้',
  'settings_counter_qr_regenerate_success': 'เปลี่ยน QR หน้าร้านแล้ว',
  'settings_counter_qr_demo_note':
      'โหมดสาธิตแสดงหน้าตา QR เท่านั้น ลูกค้าสั่งจริงได้เมื่อต่อเครื่องแม่ข่าย',
  // POS MaxIT: ล้างยอดทดสอบ
  'settings_test_sales_title': 'ล้างยอดทดสอบ',
  'settings_test_sales_subtitle':
      'ลบบิล การชำระเงิน และกะที่ทดลองขาย ก่อนร้านเปิดขายจริงหรือก่อนส่งมอบเครื่อง เมนู พนักงาน รหัสผ่าน QR และตั้งค่าร้านอยู่ครบ',
  'settings_test_sales_count':
      'ตอนนี้มี @orders ออเดอร์ @payments รายการชำระเงิน @shifts กะ',
  'settings_test_sales_button': 'ล้างยอดทดสอบ',
  'settings_test_sales_confirm_title': 'ล้างยอดขายทั้งหมด?',
  'settings_test_sales_confirm_message':
      'ระบบจะสำรองข้อมูลก่อน แล้วลบบิล การชำระเงิน ใบกำกับภาษี กะ และแต้มลูกค้า ยอดในรายงานจะกลับเป็นศูนย์ สต๊อกวัตถุดิบไม่ถูกคืน',
  'settings_test_sales_type_hint': 'พิมพ์คำว่า "@text" เพื่อยืนยัน',
  'settings_test_sales_success': 'ล้างยอดทดสอบแล้ว @orders ออเดอร์',
  // POS MaxIT: ที่อยู่ของ QR
  'settings_qr_address_title': 'ที่อยู่ที่ QR ชี้ไป',
  'settings_qr_address_help':
      'เลือกที่อยู่ที่มือถือลูกค้าในร้านเปิดได้ ใช้กับ QR หน้าร้านและ QR โต๊ะ ถ้าเครื่องมีหลายเลข ให้เลือกเลขของ Wi-Fi ที่ลูกค้าต่อ',
  'settings_qr_address_change_button': 'เปลี่ยนที่อยู่ของ QR',
  'settings_qr_address_localhost_warning':
      'QR นี้ชี้ไป localhost มือถือลูกค้าจะเปิดไม่ได้ กดเปลี่ยนที่อยู่ของ QR แล้วเลือกเลขเครื่องในร้าน',
  'settings_qr_address_no_lan':
      'ยังไม่พบเลขเครื่องในวง LAN ร้าน กด Update PaynEat.cmd ที่เครื่องแม่ข่ายหนึ่งครั้ง หรือพิมพ์ที่อยู่เองด้านล่าง',
  'settings_qr_address_custom_label': 'หรือพิมพ์ที่อยู่เอง',
  'settings_qr_address_auto_button': 'ให้ระบบเลือกเอง',
  'settings_qr_address_saved': 'บันทึกที่อยู่ของ QR แล้ว',
};

const Map<String, String> settingsTranslationsEn = {
  'settings_store_info_title': 'Store Info',
  'settings_store_info_subtitle': 'The store name appears on receipts',
  'settings_store_name_label': 'Store name',
  'settings_time_zone_label': 'Store time zone',
  'settings_time_zone_helper':
      'Decides where the store\'s day starts for reports and document numbers. Pick one or type a name like Asia/Bangkok',
  'settings_time_zone_invalid':
      'The time zone must be an IANA name such as Asia/Bangkok or UTC',
  'settings_bill_calc_title': 'Bill Calculation',
  'settings_bill_calc_subtitle': 'Applies to every order opened after this',
  'settings_vat_label': 'VAT',
  'settings_service_charge_label': 'Service Charge',
  'settings_vat_included_title': 'Menu prices already include VAT',
  'settings_vat_included_subtitle':
      'When on, VAT is extracted from the price instead of added on top',
  'settings_save_button': 'Save settings',
  'settings_vat_range_error': 'VAT must be between 0-100',
  'settings_service_charge_range_error': 'Service Charge must be between 0-100',
  'settings_saved_success': 'Settings saved',

  'settings_tax_invoice_title': 'Tax Invoice Info',
  'settings_tax_invoice_subtitle':
      'Set the store tax ID and address first — required before issuing a tax invoice',
  'settings_store_tax_id_label': 'Tax ID',
  'settings_store_tax_id_hint': '13 digits',
  'settings_store_address_label': 'Store address',
  'settings_store_branch_label': 'Branch',
  'settings_receipt_header_title': 'Receipt header and footer',
  'settings_receipt_header_subtitle':
      'The logo and phone go on top of the receipt; the store name and logo also show on the sign-in screen',
  'settings_store_phone_label': 'Store phone',
  'settings_store_phone_hint': 'e.g. 089-600-8999',
  'settings_receipt_footer_label': 'Receipt footer text',
  'settings_receipt_footer_hint': 'Leave empty for "Thank you"',
  'settings_store_logo_pick': 'Choose logo',
  'settings_store_logo_remove': 'Remove logo',
  'settings_store_logo_too_large':
      'The logo image is too large — try a smaller picture or a plain PNG/JPG file',
  'settings_about_based_on_label': 'Based on',
  'settings_about_based_on_value':
      'PaynEat by Suruch Chakrapeesirisuk (Apache-2.0)',
  'settings_store_branch_hint': 'e.g. Head Office, Branch 001',

  'settings_promptpay_title': 'PromptPay',
  'settings_promptpay_subtitle':
      'Set this before the "QR" payment method can show a real scannable PromptPay QR code',
  'settings_promptpay_id_label': 'PromptPay ID',
  'settings_promptpay_id_hint': 'Phone number / National ID / Tax ID',
  'settings_promptpay_not_configured_error':
      'The store has not set a PromptPay ID yet (set it under Settings)',

  'settings_printer_title': 'Receipt Printer',
  'settings_printer_subtitle':
      'Prints via a thermal printer on the same LAN/WiFi network (not supported on web yet)',
  'settings_printer_enable_title': 'Enable this printer',
  'settings_printer_enable_subtitle':
      'Off = show the receipt on screen as before',
  'settings_printer_ip_label': 'Printer IP',
  'settings_printer_ip_hint': 'e.g. 192.168.1.50',
  'settings_printer_port_label': 'Port',
  'settings_printer_paper_58mm': '58 mm',
  'settings_printer_paper_80mm': '80 mm',
  'settings_printer_test_button': 'Test print',
  'settings_printer_ip_required': 'Please enter the printer IP',
  'settings_printer_port_invalid': 'Invalid port',
  'settings_printer_saved_success': 'Printer settings saved',
  'settings_printer_test_success': 'Test print sent successfully',
  'settings_printer_web_not_supported':
      'Thermal printing is not supported on web yet. Use the on-screen receipt instead.',
  'settings_printer_not_configured':
      'The printer is not set up yet. Go to Settings > Receipt Printer.',
  'settings_printer_print_failed':
      'Print failed: could not reach the printer at @error — check it is on and on the same Wi-Fi',
  'settings_printer_platform_not_supported':
      'Printer connection is not supported on this platform',

  'settings_about_title': 'About',
  'settings_about_app_label': 'Application',
  'settings_about_version_label': 'Version',
  'settings_about_server_label': 'Server',

  'settings_language_title': 'Language',
  'settings_language_subtitle': 'Changes the app language immediately',
  'settings_language_th': 'ไทย',
  'settings_language_en': 'English',
  'settings_language_ko': '한국어',
  'settings_contrast_title': 'Screen contrast',
  'settings_contrast_subtitle':
      'Pick "High" for screens in sunlight or in the kitchen, or if text is hard to read',
  'settings_contrast_standard': 'Standard',
  'settings_contrast_high': 'High',
  'settings_dark_title': 'Dark mode',
  'settings_dark_subtitle':
      'A dark background that is easier on the eyes at night or in a dim room',
  'settings_dark_off': 'Light',
  'settings_dark_on': 'Dark',
  'settings_daily_summary_title': 'Daily summary e-mail',
  'settings_daily_summary_subtitle':
      'Sends the day\'s sales, payment methods and best sellers as plain text every day at the set time',
  'settings_daily_summary_email_label': 'Recipient e-mail',
  'settings_daily_summary_email_helper':
      'Separate several addresses with , — leave empty to turn off',
  'settings_daily_summary_time_label': 'Send daily at @time',
  'settings_daily_summary_send_button': 'Send a test now',
  'settings_daily_summary_sent': 'Today\'s summary was sent to @to',
  'settings_daily_summary_invalid':
      'Daily summary e-mail is invalid (separate with ,) or the time is not HH:MM',
  'settings_daily_summary_no_email':
      'No daily summary recipient yet — enter an e-mail and save first',

  'settings_loyalty_title': 'Loyalty points',
  'settings_loyalty_subtitle':
      'Exchange rate — applies to every order after this',
  'settings_points_earn_rate_label': 'Baht spent per 1 point earned',
  'settings_points_redeem_value_label': 'Value of 1 point when redeemed',
  'settings_points_baht_per_point': 'baht',
  'settings_points_earn_rate_error':
      'Baht spent per point must be at least 0.01',
  'settings_points_redeem_value_error':
      'The value of 1 point must be at least 0.01 baht',

  'settings_scale_title': 'Scale labels (weight barcodes)',
  'settings_scale_subtitle':
      'Match your label-printing scale — scanning a label gives both the item and its weight',
  'settings_scale_prefix_label': 'Prefix',
  'settings_scale_plu_digits_label': 'PLU digits',
  'settings_scale_example':
      'EAN-13 = prefix + @plu-digit PLU + weight (grams) + check digit',
  'settings_scale_label_invalid':
      'Scale label: prefix must start with 2 (1–3 digits) and leave 4–6 weight digits',
  'settings_receivable_title': 'Credit customers',
  'settings_receivable_subtitle':
      'Late-payment interest and e-mailing documents',
  'settings_late_fee_rate_label': 'Late-payment interest',
  'settings_late_fee_rate_suffix': '% per year',
  'settings_late_fee_rate_helper': 'Enter 0 to turn interest off',
  'settings_late_fee_grace_label': 'Grace after due date',
  'settings_late_fee_grace_suffix': 'days',
  'settings_late_fee_invalid':
      'Interest must be 0–15% per year and grace 0–365 days',
  'settings_email_enabled':
      'Billing notes and other documents can be e-mailed as PDF (SMTP configured)',
  'settings_email_disabled':
      'E-mail is off — the server admin must set SMTP_HOST in .env (PDF download still works)',
  // POS MaxIT: counter QR for walk-in customers
  'settings_counter_qr_section': 'Counter self-order QR',
  'settings_counter_qr_help':
      'Walk-in customers scan this QR to order and get a queue number on their phone. The bill shows on the orders page as not sent to the kitchen, and the kitchen starts after the cashier takes payment.',
  'settings_counter_qr_regenerate_confirm_title': 'Regenerate the counter QR?',
  'settings_counter_qr_regenerate_confirm_message':
      'The printed QR stops working right away, so print the new one. Queue tickets customers already have keep working.',
  'settings_counter_qr_regenerate_success': 'Counter QR regenerated',
  'settings_counter_qr_demo_note':
      'Demo mode only shows the QR. Customers can order once the app runs with the shop server.',
  // POS MaxIT: clear test sales
  'settings_test_sales_title': 'Clear test sales',
  'settings_test_sales_subtitle':
      'Delete the bills, payments and shifts from trial runs before the shop goes live or before handing the kit over. Menu, staff, passwords, QR codes and shop settings stay.',
  'settings_test_sales_count':
      '@orders orders, @payments payments, @shifts shifts right now',
  'settings_test_sales_button': 'Clear test sales',
  'settings_test_sales_confirm_title': 'Clear all sales?',
  'settings_test_sales_confirm_message':
      'A backup is made first. Then bills, payments, tax invoices, shifts and customer points are deleted and reports go back to zero. Ingredient stock is not restored.',
  'settings_test_sales_type_hint': 'Type "@text" to confirm',
  'settings_test_sales_success': 'Cleared @orders test orders',
  // POS MaxIT: QR address
  'settings_qr_address_title': 'Where the QR codes point',
  'settings_qr_address_help':
      'Pick an address that customers\' phones in the shop can open. It is used for the counter QR and the table QR codes. If this PC has several addresses, pick the one on the Wi-Fi customers join.',
  'settings_qr_address_change_button': 'Change the QR address',
  'settings_qr_address_localhost_warning':
      'This QR points to localhost, so customers\' phones cannot open it. Tap Change the QR address and pick this PC\'s shop address.',
  'settings_qr_address_no_lan':
      'No shop network address found yet. Run Update PaynEat.cmd once on the main PC, or type the address below.',
  'settings_qr_address_custom_label': 'Or type the address',
  'settings_qr_address_auto_button': 'Choose automatically',
  'settings_qr_address_saved': 'QR address saved',
};

const Map<String, String> settingsTranslationsKo = {
  'settings_store_info_title': '매장 정보',
  'settings_store_info_subtitle': '매장명은 영수증에 표시됩니다',
  'settings_store_name_label': '매장명',
  'settings_time_zone_label': '매장 시간대',
  'settings_time_zone_helper':
      '보고서와 문서 번호의 하루 기준입니다. 목록에서 고르거나 Asia/Bangkok 같은 이름을 입력하세요',
  'settings_time_zone_invalid': '시간대는 Asia/Bangkok 또는 UTC 같은 IANA 이름이어야 합니다',
  'settings_bill_calc_title': '금액 계산',
  'settings_bill_calc_subtitle': '이후 새로 여는 주문부터 적용됩니다',
  'settings_vat_label': '부가가치세',
  'settings_service_charge_label': '서비스 차지',
  'settings_vat_included_title': '메뉴 가격에 부가세가 포함되어 있음',
  'settings_vat_included_subtitle': '켜면 가격에 더하지 않고 가격에서 부가세를 분리해 계산합니다',
  'settings_save_button': '설정 저장',
  'settings_vat_range_error': '부가가치세는 0~100 사이여야 합니다',
  'settings_service_charge_range_error': '서비스 차지는 0~100 사이여야 합니다',
  'settings_saved_success': '설정을 저장했습니다',
  'settings_tax_invoice_title': '세금계산서 정보',
  'settings_tax_invoice_subtitle': '세금계산서를 발행하려면 매장 사업자번호와 주소를 먼저 입력해야 합니다',
  'settings_store_tax_id_label': '사업자번호',
  'settings_store_tax_id_hint': '13자리',
  'settings_store_address_label': '매장 주소',
  'settings_store_branch_label': '지점',
  'settings_receipt_header_title': '영수증 머리글과 바닥글',
  'settings_receipt_header_subtitle':
      '로고와 전화번호는 영수증 상단에, 매장 이름과 로고는 로그인 화면에도 표시됩니다',
  'settings_store_phone_label': '매장 전화번호',
  'settings_store_phone_hint': '예: 089-600-8999',
  'settings_receipt_footer_label': '영수증 하단 문구',
  'settings_receipt_footer_hint': '비워 두면 "감사합니다"',
  'settings_store_logo_pick': '로고 선택',
  'settings_store_logo_remove': '로고 삭제',
  'settings_store_logo_too_large':
      '로고 이미지가 너무 큽니다 — 더 작은 사진이나 일반 PNG/JPG 파일을 사용하세요',
  'settings_about_based_on_label': '기반 프로젝트',
  'settings_about_based_on_value':
      'PaynEat, Suruch Chakrapeesirisuk (Apache-2.0)',
  'settings_store_branch_hint': '예: 본점, 001지점',
  'settings_promptpay_title': '프롬프트페이',
  'settings_promptpay_subtitle': '입력해야 "QR" 결제 수단에서 실제로 스캔되는 프롬프트페이 QR이 표시됩니다',
  'settings_promptpay_id_label': '프롬프트페이 ID',
  'settings_promptpay_id_hint': '휴대폰 번호 / 주민등록번호 / 사업자번호',
  'settings_promptpay_not_configured_error':
      '매장에 프롬프트페이 ID가 아직 등록되지 않았습니다 (설정에서 입력하세요)',
  'settings_printer_title': '영수증 프린터',
  'settings_printer_subtitle':
      '같은 LAN/Wi-Fi 네트워크의 영수증 프린터로 출력합니다 (웹에서는 아직 지원되지 않습니다)',
  'settings_printer_enable_title': '이 프린터 사용',
  'settings_printer_enable_subtitle': '끄면 기존처럼 화면으로 영수증을 표시합니다',
  'settings_printer_ip_label': '프린터 IP',
  'settings_printer_ip_hint': '예: 192.168.1.50',
  'settings_printer_port_label': '포트',
  'settings_printer_paper_58mm': '58 mm',
  'settings_printer_paper_80mm': '80 mm',
  'settings_printer_test_button': '테스트 출력',
  'settings_printer_ip_required': '프린터 IP를 입력해 주세요',
  'settings_printer_port_invalid': '올바르지 않은 포트입니다',
  'settings_printer_saved_success': '프린터 설정을 저장했습니다',
  'settings_printer_test_success': '테스트 출력을 전송했습니다',
  'settings_printer_web_not_supported':
      '웹에서는 영수증 프린터 출력이 아직 지원되지 않습니다. 화면 영수증을 사용해 주세요.',
  'settings_printer_not_configured':
      '프린터가 아직 설정되지 않았습니다. 설정 > 영수증 프린터에서 등록해 주세요.',
  'settings_printer_print_failed':
      '출력 실패: 프린터(@error)에 연결할 수 없습니다 — 전원과 같은 Wi-Fi인지 확인하세요',
  'settings_printer_platform_not_supported': '이 플랫폼에서는 프린터 연결이 지원되지 않습니다',
  'settings_about_title': '정보',
  'settings_about_app_label': '애플리케이션',
  'settings_about_version_label': '버전',
  'settings_about_server_label': '서버',
  'settings_language_title': '언어',
  'settings_language_subtitle': '선택하면 앱 언어가 바로 바뀝니다',
  'settings_language_th': 'ไทย',
  'settings_language_en': 'English',
  'settings_language_ko': '한국어',
  'settings_contrast_title': '화면 대비',
  'settings_contrast_subtitle':
      '햇빛이 드는 자리나 주방에 두는 화면, 글씨가 잘 안 보일 때는 "높음"을 선택하세요',
  'settings_contrast_standard': '표준',
  'settings_contrast_high': '높음',
  'settings_dark_title': '다크 모드',
  'settings_dark_subtitle': '밤이나 어두운 매장에서 눈이 편한 어두운 배경',
  'settings_dark_off': '밝게',
  'settings_dark_on': '어둡게',
  'settings_daily_summary_title': '일일 매출 요약 이메일',
  'settings_daily_summary_subtitle':
      '그날의 매출, 결제 수단, 인기 메뉴를 매일 설정한 시간에 텍스트로 보냅니다',
  'settings_daily_summary_email_label': '받는 이메일',
  'settings_daily_summary_email_helper': '여러 개는 , 로 구분 — 비워 두면 보내지 않음',
  'settings_daily_summary_time_label': '매일 @time 에 보내기',
  'settings_daily_summary_send_button': '지금 테스트 보내기',
  'settings_daily_summary_sent': '오늘 요약을 @to 로 보냈습니다',
  'settings_daily_summary_invalid':
      '요약 이메일이 올바르지 않거나 (, 로 구분) 시간이 HH:MM 형식이 아닙니다',
  'settings_daily_summary_no_email': '요약을 받을 이메일이 없습니다 — 이메일을 입력하고 먼저 저장하세요',
  'settings_loyalty_title': '적립금',
  'settings_loyalty_subtitle': '적립·사용 기준 — 이후 주문부터 적용됩니다',
  'settings_points_earn_rate_label': '1포인트 적립에 필요한 결제 금액',
  'settings_points_redeem_value_label': '1포인트 사용 시 금액',
  'settings_points_baht_per_point': '바트',
  'settings_points_earn_rate_error': '1포인트 적립에 필요한 결제 금액은 최소 0.01바트여야 합니다',
  'settings_points_redeem_value_error': '1포인트 사용 시 금액은 최소 0.01바트여야 합니다',

  'settings_scale_title': '저울 라벨 (무게 바코드)',
  'settings_scale_subtitle': '라벨 저울 설정과 맞추세요 — 라벨을 스캔하면 상품과 무게를 함께 읽습니다',
  'settings_scale_prefix_label': '접두어',
  'settings_scale_plu_digits_label': 'PLU 자릿수',
  'settings_scale_example': 'EAN-13 = 접두어 + PLU @plu자리 + 무게(그램) + 체크 디지트',
  'settings_scale_label_invalid':
      '저울 라벨: 접두어는 2로 시작(1–3자리)하고 무게 자릿수가 4–6자리 남아야 합니다',
  'settings_receivable_title': '외상 고객',
  'settings_receivable_subtitle': '연체 이자 및 문서 이메일 발송',
  'settings_late_fee_rate_label': '연체 이자',
  'settings_late_fee_rate_suffix': '% / 년',
  'settings_late_fee_rate_helper': '0을 입력하면 이자를 부과하지 않습니다',
  'settings_late_fee_grace_label': '만기 후 유예',
  'settings_late_fee_grace_suffix': '일',
  'settings_late_fee_invalid': '연체 이자는 연 0–15%, 유예는 0–365일이어야 합니다',
  'settings_email_enabled': '청구서 등 문서를 PDF로 이메일 발송할 수 있습니다 (SMTP 설정됨)',
  'settings_email_disabled':
      '이메일 사용 불가 — 서버 관리자가 .env에 SMTP_HOST를 설정해야 합니다 (PDF 다운로드는 가능)',
  // POS MaxIT: 매장 카운터 QR
  'settings_counter_qr_section': '카운터 셀프 주문 QR',
  'settings_counter_qr_help':
      '매장에서 기다리는 손님이 이 QR을 스캔해 직접 주문하고 휴대폰으로 대기번호를 받습니다. 주문은 주문 화면에 주방 미전송으로 표시되고, 계산대에서 결제한 뒤 주방이 조리를 시작합니다.',
  'settings_counter_qr_regenerate_confirm_title': '카운터 QR을 새로 만들까요?',
  'settings_counter_qr_regenerate_confirm_message':
      '인쇄해 둔 QR은 바로 사용할 수 없게 되니 새 QR을 인쇄해 붙여 주세요. 이미 받은 대기표는 계속 사용할 수 있습니다.',
  'settings_counter_qr_regenerate_success': '카운터 QR을 새로 만들었습니다',
  'settings_counter_qr_demo_note':
      '데모 모드에서는 QR 모양만 보여 줍니다. 매장 서버에 연결하면 손님이 실제로 주문할 수 있습니다.',
  // POS MaxIT: 테스트 매출 지우기
  'settings_test_sales_title': '테스트 매출 지우기',
  'settings_test_sales_subtitle':
      '실제 영업 전이나 장비를 넘기기 전에 시험 판매한 주문, 결제, 근무를 지웁니다. 메뉴, 직원, 비밀번호, QR과 매장 설정은 그대로 남습니다.',
  'settings_test_sales_count': '현재 주문 @orders건, 결제 @payments건, 근무 @shifts건',
  'settings_test_sales_button': '테스트 매출 지우기',
  'settings_test_sales_confirm_title': '모든 매출을 지울까요?',
  'settings_test_sales_confirm_message':
      '먼저 백업한 다음 주문, 결제, 세금계산서, 근무와 고객 포인트를 지우고 보고서를 0으로 되돌립니다. 재료 재고는 되돌리지 않습니다.',
  'settings_test_sales_type_hint': '확인하려면 "@text"을(를) 입력하세요',
  'settings_test_sales_success': '테스트 주문 @orders건을 지웠습니다',
  // POS MaxIT: QR 주소
  'settings_qr_address_title': 'QR이 가리키는 주소',
  'settings_qr_address_help':
      '매장 안 손님 휴대폰에서 열 수 있는 주소를 고르세요. 카운터 QR과 테이블 QR에 쓰입니다. 이 PC에 주소가 여러 개면 손님이 접속하는 Wi-Fi의 주소를 고르세요.',
  'settings_qr_address_change_button': 'QR 주소 바꾸기',
  'settings_qr_address_localhost_warning':
      '이 QR은 localhost를 가리켜서 손님 휴대폰에서 열리지 않습니다. QR 주소 바꾸기를 눌러 매장 네트워크 주소를 고르세요.',
  'settings_qr_address_no_lan':
      '아직 매장 네트워크 주소를 찾지 못했습니다. 메인 PC에서 Update PaynEat.cmd를 한 번 실행하거나 아래에 주소를 입력하세요.',
  'settings_qr_address_custom_label': '또는 주소 직접 입력',
  'settings_qr_address_auto_button': '자동으로 고르기',
  'settings_qr_address_saved': 'QR 주소를 저장했습니다',
};
