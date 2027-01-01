// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: product name; counter QR order alert.

/// คำแปลของฟีเจอร์ home
const Map<String, String> homeTranslationsTh = {
  // Navigation destinations
  'home_nav_tables': 'ผังโต๊ะ',
  'home_nav_orders': 'ออเดอร์',
  'home_nav_kitchen': 'ครัว',
  'home_nav_dashboard': 'ภาพรวม',
  'home_nav_menu': 'จัดการเมนู',
  'home_nav_ingredients': 'วัตถุดิบ/สต๊อก',
  'home_nav_promotions': 'โปรโมชัน',
  'home_nav_staff': 'พนักงาน',
  'home_nav_customers': 'ลูกค้า/แต้มสะสม',
  'home_nav_audit_log': 'ประวัติการทำรายการ',
  'home_nav_reports': 'รายงาน',
  'home_nav_ai_assistant': 'ผู้ช่วย AI',
  'home_nav_settings': 'ตั้งค่า',
  'home_nav_profile': 'บัญชี',
  'home_nav_shift': 'กะ',

  // Greeting
  'home_greeting_morning': 'สวัสดีตอนเช้า',
  'home_greeting_afternoon': 'สวัสดีตอนบ่าย',
  'home_greeting_evening': 'สวัสดีตอนเย็น',

  // Offline sync queue
  'home_offline_queue_tooltip':
      'มีรายการรอส่งเข้าระบบ @count รายการ (เน็ตหลุดตอนสั่งเพิ่ม)',
  'home_pending_sync_badge': 'รอซิงก์ @count',
  'home_offline_queue_sheet_title': 'รายการรอส่งเข้าระบบ',
  'home_offline_queue_sheet_subtitle':
      'เน็ตหลุดตอนสั่งเพิ่มเข้าออเดอร์ — บันทึกไว้ในเครื่องแล้ว จะส่งอัตโนมัติเมื่อเน็ตกลับมา',
  'home_sync_now_button': 'ซิงก์ตอนนี้',

  // Realtime connection status
  'home_connection_online_tooltip': 'เชื่อมต่อเรียลไทม์อยู่',
  'home_connection_offline_tooltip': 'ไม่ได้เชื่อมต่อเรียลไทม์',
  'home_connection_offline_badge': 'ออฟไลน์',

  // User menu
  'home_logout_menu_item': 'ออกจากระบบ',

  // Drawer header
  'home_drawer_brand_name': 'POS MaxIT',

  // ขายตามน้ำหนัก/บาร์โค้ด/ขายเชื่อ (tickets 18–20)
  'home_nav_receivables': 'ลูกหนี้/ขายเชื่อ',
  // POS MaxIT: แจ้งเตือนบิลที่ลูกค้าสั่งผ่าน QR หน้าร้าน
  'home_counter_order_title': 'ลูกค้าสั่งผ่าน QR หน้าร้าน',
  'home_counter_order_message': 'คิวที่ @number รอชำระ @total',
  'home_counter_order_open': 'เปิดบิล',
};

const Map<String, String> homeTranslationsEn = {
  // Navigation destinations
  'home_nav_tables': 'Tables',
  'home_nav_orders': 'Orders',
  'home_nav_kitchen': 'Kitchen',
  'home_nav_dashboard': 'Overview',
  'home_nav_menu': 'Menu Management',
  'home_nav_ingredients': 'Ingredients/Stock',
  'home_nav_promotions': 'Promotions',
  'home_nav_staff': 'Staff',
  'home_nav_customers': 'Customers/Loyalty',
  'home_nav_audit_log': 'Audit Log',
  'home_nav_reports': 'Reports',
  'home_nav_ai_assistant': 'AI Assistant',
  'home_nav_settings': 'Settings',
  'home_nav_profile': 'Profile',
  'home_nav_shift': 'Shift',

  // Greeting
  'home_greeting_morning': 'Good morning',
  'home_greeting_afternoon': 'Good afternoon',
  'home_greeting_evening': 'Good evening',

  // Offline sync queue
  'home_offline_queue_tooltip':
      '@count item(s) pending sync (connection dropped while adding to order)',
  'home_pending_sync_badge': '@count pending sync',
  'home_offline_queue_sheet_title': 'Pending sync items',
  'home_offline_queue_sheet_subtitle':
      'Connection dropped while adding to the order — saved locally and '
      'will sync automatically once you\'re back online.',
  'home_sync_now_button': 'Sync now',

  // Realtime connection status
  'home_connection_online_tooltip': 'Connected in real time',
  'home_connection_offline_tooltip': 'Not connected in real time',
  'home_connection_offline_badge': 'Offline',

  // User menu
  'home_logout_menu_item': 'Log out',

  // Drawer header
  'home_drawer_brand_name': 'POS MaxIT',

  'home_nav_receivables': 'Receivables',
  // POS MaxIT: counter QR order alert
  'home_counter_order_title': 'New order from the counter QR',
  'home_counter_order_message': 'Queue #@number is waiting to pay @total',
  'home_counter_order_open': 'Open bill',
};

const Map<String, String> homeTranslationsKo = {
  'home_nav_tables': '테이블',
  'home_nav_orders': '주문',
  'home_nav_kitchen': '주방',
  'home_nav_dashboard': '전체 현황',
  'home_nav_menu': '메뉴 관리',
  'home_nav_ingredients': '재료/재고',
  'home_nav_promotions': '프로모션',
  'home_nav_staff': '직원',
  'home_nav_customers': '고객/적립',
  'home_nav_audit_log': '변경 이력',
  'home_nav_reports': '리포트',
  'home_nav_ai_assistant': 'AI 어시스턴트',
  'home_nav_settings': '설정',
  'home_nav_profile': '내 정보',
  'home_nav_shift': '근무',
  'home_greeting_morning': '좋은 아침입니다',
  'home_greeting_afternoon': '안녕하세요',
  'home_greeting_evening': '수고 많으십니다',
  'home_offline_queue_tooltip': '동기화 대기 @count건 (주문을 담는 중에 연결이 끊겼습니다)',
  'home_pending_sync_badge': '동기화 대기 @count건',
  'home_offline_queue_sheet_title': '동기화 대기 항목',
  'home_offline_queue_sheet_subtitle':
      '주문을 담는 중에 연결이 끊겨 기기에 임시 저장했습니다. 연결이 복구되면 자동으로 전송됩니다.',
  'home_sync_now_button': '지금 동기화',
  'home_connection_online_tooltip': '실시간 연결 사용 중',
  'home_connection_offline_tooltip': '실시간 연결이 끊겼습니다',
  'home_connection_offline_badge': '오프라인',
  'home_logout_menu_item': '로그아웃',
  'home_drawer_brand_name': 'POS MaxIT',

  'home_nav_receivables': '외상 매출',
  // POS MaxIT: 카운터 QR 주문 알림
  'home_counter_order_title': '카운터 QR로 새 주문이 들어왔습니다',
  'home_counter_order_message': '대기번호 @number 결제 대기 @total',
  'home_counter_order_open': '주문 열기',
};
