// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: one counter QR for walk-in customers to order and get a queue number; QR address setting.

import { createHmac, randomUUID, timingSafeEqual } from 'node:crypto';
import { ApiError } from '../../core/ApiError.js';
import { env } from '../../config/env.js';
import { getDb } from '../../db/index.js';
import { categoryService } from '../categories/category.service.js';
import { menuService } from '../menu/menu.service.js';
import { menuRepository } from '../menu/menu.repository.js';
import { orderService } from '../orders/order.service.js';
import { orderRepository } from '../orders/order.repository.js';
import { auditLogService } from '../audit-logs/audit-log.service.js';
import { settingsRepository } from '../settings/settings.repository.js';
import { settingsService } from '../settings/settings.service.js';
import { storeClock } from '../settings/storeClock.js';

const TOKEN_KEY = 'counter_qr_token';
// ที่อยู่ที่มือถือลูกค้าใช้เปิดหน้า QR เช่น http://192.168.1.27:8080/ — ว่าง = ให้แอปเลือกเอง
const QR_BASE_URL_KEY = 'qr_base_url';

/**
 * ผู้สั่งในบันทึกของระบบ — ไม่ผูกกับพนักงานคนไหน (id เป็น null) แบบเดียวกับ QR ที่โต๊ะ
 * ทำให้แยกบิลที่ลูกค้าสั่งเองออกจากบิลที่พนักงานเปิดได้ (`waiter_id IS NULL`)
 */
const COUNTER_ACTOR = { id: null, name: 'ลูกค้า (สแกน QR หน้าร้าน)' };

/**
 * บิลที่ลูกค้าสั่งเองแต่ยังไม่จ่ายในวันนี้มีได้ไม่เกินเท่านี้ กันคนยิงคำสั่งซื้อปลอมจนรายการบิลของแคชเชียร์เต็ม
 * บิลพวกนี้ไม่เข้าครัวจนกว่าแคชเชียร์จะรับเงินหรือกดส่งครัวเอง
 */
const MAX_UNPAID_COUNTER_ORDERS = 20;

const storeDayStart = () => storeClock.dayRange(storeClock.today()).start;

const sameSecret = (a, b) => {
  const left = Buffer.from(String(a ?? ''));
  const right = Buffer.from(String(b ?? ''));
  return left.length === right.length && timingSafeEqual(left, right);
};

/** ลายเซ็นของบัตรคิวบนมือถือลูกค้า ใช้ดูสถานะบิลของตัวเองได้บิลเดียว เดาเลขบิลของคนอื่นไม่ได้ */
const signTicket = (orderId) =>
  createHmac('sha256', env.jwt.secret)
    .update(`counter-ticket:${orderId}`)
    .digest('base64url')
    .slice(0, 24);

export const ticketFor = (orderId) => `${orderId}.${signTicket(orderId)}`;

const orderIdFromTicket = (ticket) => {
  const [rawId, signature] = String(ticket).split('.');
  const orderId = Number(rawId);
  if (!Number.isInteger(orderId) || orderId <= 0 || !sameSecret(signature, signTicket(orderId))) {
    throw ApiError.notFound('ไม่พบบัตรคิวนี้');
  }
  return orderId;
};

/** สาขาแรกที่ยังเปิดอยู่ — ชุดร้านมีสาขาเดียว ร้านหลายสาขาใช้ QR หน้าร้านได้กับสาขาแรกเท่านั้น */
const counterBranch = () =>
  getDb().prepare('SELECT id, name FROM branches WHERE is_active = 1 ORDER BY id LIMIT 1').get();

const resolveCounter = (token) => {
  const stored = settingsRepository.get(TOKEN_KEY);
  if (!stored || !sameSecret(token, stored)) {
    throw ApiError.notFound('QR นี้ใช้ไม่ได้แล้ว กรุณาสั่งที่เคาน์เตอร์');
  }
  const branch = counterBranch();
  if (!branch) throw ApiError.notFound('ร้านปิดให้บริการอยู่ กรุณาสั่งที่เคาน์เตอร์');
  return branch;
};

/**
 * ขั้นของบัตรคิวที่ลูกค้าเห็น
 * - awaiting_payment: บิลยังเป็นร่าง รอแคชเชียร์รับเงินหรือส่งครัว
 * - preparing / ready: แบบเดียวกับจอเรียกคิว
 * - picked_up: เสิร์ฟครบแล้ว ลูกค้ารับไปแล้ว
 */
const stageOf = (order, activeItems) => {
  if (order.status === 'cancelled') return 'cancelled';
  if (order.status === 'open') return 'awaiting_payment';
  if (activeItems.length === 0) return 'cancelled';
  if (activeItems.every((item) => item.status === 'served')) return 'picked_up';
  if (activeItems.every((item) => item.status === 'ready' || item.status === 'served')) {
    return 'ready';
  }
  return 'preparing';
};

const toTicketDto = (orderDto) => {
  const active = orderDto.items.filter((item) => item.status !== 'cancelled');
  return {
    ticket: ticketFor(orderDto.id),
    queueNumber: orderDto.queueNumber,
    stage: stageOf(orderDto, active),
    total: orderDto.total,
    items: active.map((item) => ({
      name: item.name,
      quantity: item.quantity,
      options: item.options.map((option) => option.name),
      note: item.note,
      lineTotal: item.lineTotal,
      status: item.status,
    })),
  };
};

export const counterOrderService = {
  /** token ของ QR หน้าร้าน — สร้างให้ครั้งแรกที่ผู้ดูแลเปิดดู */
  getToken() {
    const stored = settingsRepository.get(TOKEN_KEY);
    if (stored) return { token: stored };
    const token = randomUUID();
    settingsRepository.set(TOKEN_KEY, token);
    return { token };
  },

  /** เปลี่ยน QR ใหม่ QR เดิมที่พิมพ์ไว้ใช้ไม่ได้ทันที บัตรคิวที่ออกไปแล้วยังดูสถานะได้ */
  regenerateToken() {
    const token = randomUUID();
    settingsRepository.set(TOKEN_KEY, token);
    return { token };
  },

  /** ที่อยู่สำหรับ QR หน้าร้านและ QR โต๊ะ กับเลขเครื่องในวง LAN ที่ตัวติดตั้งหาได้ */
  getQrAddress() {
    return {
      baseUrl: settingsRepository.get(QR_BASE_URL_KEY) || null,
      lanAddresses: env.shopLanAddresses,
    };
  },

  /** ส่ง "" เพื่อกลับไปให้แอปเลือกเอง */
  setQrAddress(baseUrl, actorUser) {
    const value = baseUrl ? (baseUrl.endsWith('/') ? baseUrl : `${baseUrl}/`) : '';
    settingsRepository.set(QR_BASE_URL_KEY, value);
    auditLogService.log({
      actorUser,
      action: 'settings.qr_address',
      entityType: 'settings',
      entityId: null,
      summary: value ? `ตั้งที่อยู่ของ QR เป็น ${value}` : 'ให้แอปเลือกที่อยู่ของ QR เอง',
      summaryArgs: { baseUrl: value },
    });
    return this.getQrAddress();
  },

  getInfo(token) {
    resolveCounter(token);
    return { storeName: settingsService.get().storeName };
  },

  getMenu(token) {
    const branch = resolveCounter(token);
    const categories = categoryService.list({ activeOnly: true });
    const { items } = menuService.list({ availableOnly: true }, branch.id);
    // ส่งเฉพาะที่หน้าสั่งของลูกค้าใช้ สินค้าขายตามน้ำหนักต้องให้พนักงานชั่ง จึงไม่อยู่ในเมนูลูกค้า
    const orderable = items
      .filter((item) => !item.soldByWeight)
      .map((item) => ({
        id: item.id,
        categoryId: item.categoryId,
        name: item.name,
        nameEn: item.nameEn,
        description: item.description,
        price: item.price,
        imageUrl: item.imageUrl,
        isRecommended: item.isRecommended,
        optionGroups: item.optionGroups,
      }));
    return {
      categories: categories.map((category) => ({ id: category.id, name: category.name })),
      items: orderable,
    };
  },

  /**
   * ลูกค้าสั่งเอง — เปิดบิลกลับบ้านพร้อมเลขคิว แต่ **ไม่ส่งครัว** บิลเป็นร่าง (`open`) รอแคชเชียร์
   * รับเงินหรือกดส่งครัวเอง คำสั่งซื้อปลอมจึงไม่ทำให้ครัวทำอาหารทิ้ง และไม่ขึ้นจอเรียกคิว
   */
  createOrder(token, items) {
    const branch = resolveCounter(token);
    for (const item of items) {
      const menuItem = menuRepository.findById(item.menuItemId);
      if (menuItem?.sold_by_weight) {
        throw ApiError.conflict(`"${menuItem.name}" ขายตามน้ำหนัก กรุณาสั่งที่เคาน์เตอร์`);
      }
    }
    const unpaid = getDb()
      .prepare(
        `
        SELECT COUNT(*) AS total
          FROM orders
         WHERE type = 'takeaway'
           AND status = 'open'
           AND waiter_id IS NULL
           AND julianday(created_at) >= julianday(?)
      `,
      )
      .get(storeDayStart());
    if (unpaid.total >= MAX_UNPAID_COUNTER_ORDERS) {
      throw ApiError.conflict('มีคิวรอชำระเงินเต็มแล้ว กรุณาสั่งที่เคาน์เตอร์');
    }
    const order = orderService.create({ type: 'takeaway', items }, COUNTER_ACTOR, branch.id);
    return toTicketDto(order);
  },

  /** สถานะบัตรคิว — เฉพาะบิลกลับบ้านของวันนี้ บัตรเก่าข้ามวันถือว่าหมดอายุ */
  getTicket(ticket) {
    const orderId = orderIdFromTicket(ticket);
    const row = orderRepository.findById(orderId);
    // created_at เก็บเป็นเวลา UTC แบบ 'YYYY-MM-DD HH:MM:SS' ของ SQLite
    const raw = String(row?.created_at ?? '');
    const createdAt = Date.parse(raw.includes('T') ? raw : `${raw.replace(' ', 'T')}Z`);
    if (!row || row.type !== 'takeaway' || !(createdAt >= Date.parse(storeDayStart()))) {
      throw ApiError.notFound('ไม่พบบัตรคิวนี้');
    }
    return toTicketDto(orderService.getById(orderId));
  },
};

export default counterOrderService;
