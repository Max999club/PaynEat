// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: store-day takeaway queue numbers, paid takeaway orders on the kitchen screen and the queue board.

import { ApiError } from '../../core/ApiError.js';
import { resolveBranchIdForWrite } from '../../core/branchScope.js';
import { toSatang, toBaht } from '../../core/money.js';
import { describeLine } from '../../core/weight.js';
import { getDb } from '../../db/index.js';
import { emit, EVENTS, ROOMS } from '../../realtime/socket.js';
import { menuRepository } from '../menu/menu.repository.js';
import { tableRepository } from '../tables/table.repository.js';
import { settingsService } from '../settings/settings.service.js';
import { storeClock } from '../settings/storeClock.js';
import { promotionRepository } from '../promotions/promotion.repository.js';
import { ingredientService } from '../ingredients/ingredient.service.js';
import { auditLogService } from '../audit-logs/audit-log.service.js';
import { customerRepository } from '../customers/customer.repository.js';
import { paymentRepository } from '../payments/payment.repository.js';
import { refundRepository } from '../payments/refund.repository.js';
import { orderRepository } from './order.repository.js';
import { closeFullyPaidOrder } from './order.closing.js';
import { calculateBill, lineTotalFor } from './order.calculator.js';
import {
  evaluatePromotion,
  findBestAutoPromotion,
  describeIneligibility,
} from './promotion.engine.js';
import { toOrderDto, toOrderItemDto } from './order.mapper.js';

// ย้อนกลับได้หนึ่งขั้นสำหรับ "กดผิด" ในจอครัว (cooking → pending, ready → cooking) — DECISIONS #64
// ไม่กระทบสต๊อก (ตัดตอนส่งครัว) หรือเงิน ส่วน served ย้อนไม่ได้เพราะออเดอร์อาจปิดยอดเสิร์ฟครบไปแล้ว
const ITEM_TRANSITIONS = {
  pending: ['cooking', 'ready', 'cancelled'],
  cooking: ['pending', 'ready', 'cancelled'],
  ready: ['cooking', 'served', 'cancelled'],
  served: [],
  cancelled: [],
};

const MUTABLE_ORDER_STATUSES = ['open', 'in_kitchen', 'served'];

/**
 * ขั้นที่ครัวทำรายการไปถึง เรียงจากน้อยไปมาก — `order_items.kitchen_reached` เก็บขั้นที่ไกลที่สุดและไม่ถอยลง แม้ครัวกด
 * "เลิกทำ" ถอยสถานะกลับ (T05 #104, docs/DECISIONS.md #86)
 */
const KITCHEN_STAGES = ['cooking', 'ready', 'served'];

const furthestKitchenStage = (reached, status) =>
  KITCHEN_STAGES.indexOf(status) > KITCHEN_STAGES.indexOf(reached) ? status : reached;

/** ครัวเคยลงมือทำรายการนี้แล้วหรือยัง — นับรวมรายการที่ถูกเลิกทำถอยกลับไป pending ด้วย */
const kitchenStarted = (item) => item.status !== 'pending' || item.kitchen_reached != null;

/** เวลาเริ่มวันของร้าน (UTC, ISO) ตามเขตเวลาที่ตั้งไว้ (POS MaxIT) */
const storeDayStart = () => storeClock.dayRange(storeClock.today()).start;

const assertOrderMutable = (order) => {
  if (!MUTABLE_ORDER_STATUSES.includes(order.status)) {
    throw ApiError.conflict('ออเดอร์นี้ปิดแล้ว ไม่สามารถแก้ไขได้');
  }
};

/**
 * แปลง input ของรายการอาหาร → แถวที่พร้อมบันทึก
 * ตรวจว่าเมนูมีอยู่จริง / เปิดขาย / ตัวเลือกเป็นของเมนูนั้นจริง / ครบตามกลุ่มที่บังคับ
 */
const buildItemRow = (input) => {
  const menuItem = menuRepository.findById(input.menuItemId);
  if (!menuItem) throw ApiError.badRequest(`ไม่พบเมนู id=${input.menuItemId}`);
  if (!menuItem.is_available) throw ApiError.conflict(`เมนู "${menuItem.name}" ปิดการขายอยู่`);

  const groups = menuRepository.findOptionGroups(menuItem.id);
  const optionById = new Map();
  for (const group of groups) {
    for (const option of group.options) optionById.set(option.id, { ...option, group });
  }

  const selected = [];
  for (const optionId of input.optionIds ?? []) {
    const option = optionById.get(optionId);
    if (!option) {
      throw ApiError.badRequest(`ตัวเลือก id=${optionId} ไม่ใช่ตัวเลือกของเมนู "${menuItem.name}"`);
    }
    selected.push(option);
  }

  for (const group of groups) {
    const chosen = selected.filter((option) => option.group_id === group.id);
    if (group.is_required && chosen.length < Math.max(group.min_select, 1)) {
      throw ApiError.badRequest(`กรุณาเลือก "${group.name}" ของเมนู "${menuItem.name}"`);
    }
    if (chosen.length > group.max_select) {
      throw ApiError.badRequest(`"${group.name}" เลือกได้สูงสุด ${group.max_select} รายการ`);
    }
  }

  const optionsPrice = selected.reduce((acc, option) => acc + option.price_delta, 0);

  // ขายตามน้ำหนัก (ดู docs/tickets/18-sell-by-weight.md) — ชั่งทีละถุงเป็นคนละบรรทัดเสมอ ไม่รวม
  // จำนวน เพราะแต่ละถุงหนักไม่เท่ากัน และฉลากตาชั่งหนึ่งใบคือหนึ่งถุง
  const soldByWeight = Boolean(menuItem.sold_by_weight);
  if (soldByWeight && !input.weightGrams) {
    throw ApiError.badRequest(`เมนู "${menuItem.name}" ขายตามน้ำหนัก ต้องระบุน้ำหนักที่ชั่งได้`);
  }
  if (!soldByWeight && input.weightGrams) {
    throw ApiError.badRequest(`เมนู "${menuItem.name}" ขายเป็นชิ้น ไม่ได้ขายตามน้ำหนัก`);
  }
  if (soldByWeight && input.quantity !== 1) {
    throw ApiError.badRequest('สินค้าชั่งน้ำหนักใส่ได้บรรทัดละ 1 ถุง — ชั่งถุงถัดไปเป็นอีกบรรทัด');
  }
  const weightGrams = soldByWeight ? input.weightGrams : null;

  return {
    menuItemId: menuItem.id,
    nameSnapshot: menuItem.name,
    unitPrice: menuItem.price,
    quantity: input.quantity,
    weightGrams,
    options: selected.map((option) => ({
      id: option.id,
      groupName: option.group.name,
      name: option.name,
      priceDelta: option.price_delta,
    })),
    optionsPrice,
    lineTotal: lineTotalFor({
      unitPrice: menuItem.price,
      optionsPrice,
      quantity: input.quantity,
      weightGrams,
    }),
    note: input.note,
  };
};

/**
 * หาโปรโมชันที่ควรใช้กับออเดอร์นี้ตอนนี้ — ประเมินใหม่ทุกครั้งที่ recalculate
 * (ไม่ค้างค่าเดิมไว้) เพื่อไม่ให้โปรโมชันที่หมดเงื่อนไขแล้ว (เช่นลบรายการจนต่ำกว่ายอดขั้นต่ำ)
 * ค้างอยู่ในออเดอร์
 *
 * ถ้าออเดอร์นี้เคยใส่ "โค้ด" ไว้ (promotion_code_snapshot ไม่ว่าง) จะยึดโค้ดนั้นเป็นหลัก
 * ไม่สลับไปใช้โปรโมชันอื่นอัตโนมัติแม้จะให้ส่วนลดมากกว่า — ถ้าโค้ดนั้นหมดเงื่อนไขแล้วจะถูกถอด
 * ออกเฉย ๆ ไม่ auto-fallback ไปใช้ตัวอื่นแทน (ลูกค้าต้องกรอกโค้ดใหม่เอง)
 *
 * ถ้าไม่มีโค้ดผูกไว้ จะหาโปรโมชันแบบไม่ใช้โค้อดที่ให้ส่วนลดมากที่สุดให้อัตโนมัติทุกครั้ง
 */
const resolvePromotionForOrder = (order, items) => {
  const ctx = { items, now: new Date() };

  if (order.promotion_code_snapshot) {
    const promotion = order.promotion_id ? promotionRepository.findById(order.promotion_id) : null;
    const result = promotion ? evaluatePromotion(promotion, ctx) : null;
    if (result) {
      return {
        promotionId: result.promotionId,
        name: result.name,
        code: order.promotion_code_snapshot,
        discountAmount: result.discountAmount,
      };
    }
    return { promotionId: null, name: null, code: null, discountAmount: 0 };
  }

  const best = findBestAutoPromotion(promotionRepository.findActiveForEngine(), ctx);
  return best
    ? {
        promotionId: best.promotionId,
        name: best.name,
        code: null,
        discountAmount: best.discountAmount,
      }
    : { promotionId: null, name: null, code: null, discountAmount: 0 };
};

/** คำนวณยอดใหม่ทั้งบิล (รวมประเมินโปรโมชันใหม่) แล้วบันทึกลงฐานข้อมูล — เรียกจาก `changeOrder` เท่านั้น */
const recalculate = (orderId) => {
  const order = orderRepository.findById(orderId);
  const items = orderRepository.findItems(orderId);
  const settings = settingsService.get();
  const promo = resolvePromotionForOrder(order, items);

  const totals = calculateBill({
    items,
    discountType: order.discount_type,
    discountValue: order.discount_value,
    promotionDiscountAmount: promo.discountAmount,
    vatRate: settings.vatRate,
    serviceChargeRate: settings.serviceChargeRate,
    vatIncluded: settings.vatIncluded,
  });

  orderRepository.updateTotals(orderId, {
    ...totals,
    promotionId: promo.promotionId,
    promotionName: promo.name,
    promotionCode: promo.code,
  });
  return orderRepository.findById(orderId);
};

/**
 * แผนรวมบิลต้นทางเข้าบิลปลายทาง (T09 #96, DECISIONS #77 D3, #98) — ใช้ทั้งหน้าดูตัวอย่างและตอนรวมจริง ตัวเลขจึงตรงกันเสมอ
 *
 * - ยอดที่จ่ายแล้ว (การชำระและการคืนเงิน) ย้ายตามไปทั้งหมด กะของแต่ละการชำระไม่เปลี่ยน
 * - ส่วนลดที่กรอกเองย้ายตามไปเป็นบาท: ปลายทางได้ส่วนลดของตัวเอง + ของต้นทาง (ส่วนลดแบบ % กลายเป็นยอดบาทที่ได้อยู่ตอนรวม)
 *   ถ้าต้นทางไม่มีส่วนลด ส่วนลดของปลายทางคงเดิม ส่วนลดรวมไม่เกิน subtotal ตามเพดานใน `calculateBill` (#14)
 * - โปรโมชันประเมินใหม่บนบิลที่รวมแล้ว ใช้ได้ตัวเดียว (#14): โค้ดของปลายทาง > โค้ดของต้นทาง > โปรอัตโนมัติที่ลดมากสุด
 * - การชำระที่ผูกกับลูกค้า (ขายเชื่อ หรือใช้แต้ม) ย้ายไปบิลของลูกค้าคนอื่นไม่ได้ หนี้และแต้มจะไปอยู่ผิดบัญชี
 */
const planMerge = (target, source) => {
  if (target.id === source.id) {
    throw ApiError.badRequest('เลือกออเดอร์ปลายทางเดียวกับต้นทางไม่ได้');
  }
  assertOrderMutable(target);
  assertOrderMutable(source);
  if (
    paymentRepository.countCustomerBound(source.id) > 0 &&
    (source.customer_id ?? null) !== (target.customer_id ?? null)
  ) {
    throw new ApiError(
      409,
      `บิล #${source.code} มีการชำระแบบขายเชื่อหรือใช้แต้มของลูกค้า รวมได้เฉพาะกับบิลของลูกค้าคนเดียวกัน`,
      { code: 'MERGE_CUSTOMER_MISMATCH' },
    );
  }

  const discount =
    source.discount_amount > 0
      ? { type: 'amount', value: target.discount_amount + source.discount_amount }
      : { type: target.discount_type, value: target.discount_value };
  const promotionOwner =
    !target.promotion_code_snapshot && source.promotion_code_snapshot ? source : target;
  const promotion = {
    promotionId: promotionOwner.promotion_id,
    promotionName: promotionOwner.promotion_name_snapshot,
    promotionCode: promotionOwner.promotion_code_snapshot,
  };

  const items = [...orderRepository.findItems(target.id), ...orderRepository.findItems(source.id)];
  const promo = resolvePromotionForOrder(
    {
      ...target,
      promotion_id: promotion.promotionId,
      promotion_code_snapshot: promotion.promotionCode,
    },
    items,
  );
  const settings = settingsService.get();
  const totals = calculateBill({
    items,
    discountType: discount.type,
    discountValue: discount.value,
    promotionDiscountAmount: promo.discountAmount,
    vatRate: settings.vatRate,
    serviceChargeRate: settings.serviceChargeRate,
    vatIncluded: settings.vatIncluded,
  });
  return {
    discount,
    promotion,
    promo,
    totals,
    paid: {
      target: paymentRepository.netPaid(target.id),
      source: paymentRepository.netPaid(source.id),
    },
  };
};

const mergeSideDto = (order, paid) => ({
  id: order.id,
  code: order.code,
  tableId: order.table_id,
  subtotal: toBaht(order.subtotal),
  discount: toBaht(order.discount_amount),
  promotionDiscount: toBaht(order.promotion_discount_amount),
  promotionName: order.promotion_name_snapshot,
  total: toBaht(order.total),
  paid: toBaht(paid),
});

const loadOrder = (id) => {
  const order = orderRepository.findById(id);
  if (!order) throw ApiError.notFound('ไม่พบออเดอร์นี้');
  return order;
};

const buildDto = (orderRow) => toOrderDto(orderRow, orderRepository.findItems(orderRow.id));

/**
 * ช่องทางกลางของการแก้ออเดอร์ทุกแบบ (T02 #81, DECISIONS #84): เปลี่ยนข้อมูล → คำนวณยอดใหม่ → บันทึก audit ใน transaction เดียว
 *
 * `change()` เปลี่ยนข้อมูลและบันทึก audit ของตัวเอง แล้วคืน id ของออเดอร์ที่ต้องคำนวณยอดใหม่ ถ้าขั้นไหน throw รวมถึงการคำนวณยอด
 * ทุกอย่างของการแก้ครั้งนั้น rollback พร้อมกัน ยอดรวมจึงไม่ค้างค่าเก่าหลังรายการเปลี่ยนไปแล้ว
 * การแก้ที่ไม่กระทบบิล (ย้ายโต๊ะ, ส่งครัว, ข้อมูลทั่วไป) ส่ง `recalculateTotals: false` เพื่อให้ยอดเหมือนเดิมทุกประการ
 * guard ที่ต้องเห็นออเดอร์หลังแก้ใส่ที่นี่ ก่อน commit — ยอดบิลต้องไม่ต่ำกว่าเงินที่รับไว้ (T07) อยู่ใน `settleIfCovered`
 * คืนแถวออเดอร์หลังแก้
 */
const changeOrder = (change, { recalculateTotals = true } = {}) => {
  let closed = false;
  const updated = getDb().transaction(() => {
    const orderId = change();
    const order = recalculateTotals ? recalculate(orderId) : orderRepository.findById(orderId);
    closed = settleIfCovered(order);
    return closed ? orderRepository.findById(orderId) : order;
  })();
  if (closed) {
    emit(EVENTS.ORDER_PAID, buildDto(updated));
    if (updated.table_id) emit(EVENTS.TABLE_UPDATED, { id: updated.table_id, status: 'available' });
  }
  return updated;
};

/**
 * ยอดบิลที่ยังเปิดต้องไม่ต่ำกว่าเงินที่ร้านถือไว้สุทธิ (T07 #105, DECISIONS #95) — ตรวจหลังคำนวณยอดใหม่ ก่อน commit
 * การแก้ใดๆ (ลบ/ยกเลิก/แก้จำนวน/ส่วนลด/โปรโมชัน) ที่ทำให้ยอดต่ำกว่า จึง rollback ทั้งก้อนพร้อมบอกยอดที่ต้องคืนก่อน และถ้ายอดใหม่
 * เท่ากับเงินที่รับไว้พอดี บิลปิดใน transaction เดียวกัน ไม่มีบิลที่เก็บเงินไม่ได้และปิดไม่ได้ค้างอยู่ คืน true เมื่อปิดบิล
 * บิลที่ปิดแล้วหรือถูกยกเลิกไม่อยู่ในกติกานี้ (ยกเลิกทั้งบิล #49 และรวมบิล #47 เป็นใบของตัวเอง)
 */
const settleIfCovered = (order) => {
  if (!MUTABLE_ORDER_STATUSES.includes(order.status)) return false;
  const paid = paymentRepository.netPaid(order.id);
  if (paid > 0 && order.total === paid) {
    // เงินที่รับไว้ครบยอดใหม่พอดี = เก็บครบแล้ว ปิดบิลตามกฎเดียวกับรอบจ่ายสุดท้าย (DECISIONS #87) ไม่ปล่อยค้างเปิดที่คงเหลือ 0
    closeFullyPaidOrder(order);
    return true;
  }
  if (order.total >= paid) return false;
  throw ApiError.conflict(
    `ยอดบิลจะเหลือ ${toBaht(order.total)} บาท น้อยกว่าเงินที่รับไว้แล้ว ${toBaht(paid)} บาท ` +
      `ต้องคืนเงิน ${toBaht(paid - order.total)} บาทก่อน`,
    { refundRequired: toBaht(paid - order.total), total: toBaht(order.total), paid: toBaht(paid) },
  );
};

/**
 * ยกเลิกออเดอร์ที่ร้านยังถือเงินลูกค้าไว้ไม่ได้ (T08 #100, DECISIONS #77 D2) — ไม่งั้นเงินที่รับไว้ค้างบนออเดอร์ที่ยกเลิก
 * ไม่มียอดขายรองรับใน Z-report และลูกค้าเครดิตยังมีหนี้บนบิลที่ไม่มีอยู่แล้ว ต้องคืนเงินให้ครบก่อน ซึ่งบิลขายเชื่อ
 * ออกใบลดหนี้ให้เองอยู่แล้ว (DECISIONS #56) จึงไม่มีทางลดหนี้ทางที่สอง ตรวจใน transaction เดียวกับการยกเลิก
 */
const assertNoMoneyHeld = (order) => {
  const paid = paymentRepository.netPaid(order.id);
  if (paid <= 0) return;
  throw new ApiError(
    409,
    `ออเดอร์นี้รับเงินไว้แล้ว ${toBaht(paid)} บาท ต้องคืนเงินให้ครบก่อนจึงจะยกเลิกได้`,
    {
      code: 'REFUND_REQUIRED',
      details: {
        refundRequired: toBaht(paid),
        payments: paymentRepository
          .findByOrder(order.id)
          .map((payment) => ({
            id: payment.id,
            method: payment.method,
            refundable: toBaht(payment.amount - refundRepository.totalByPayment(payment.id)),
          }))
          .filter((payment) => payment.refundable > 0),
      },
    },
  );
};

export const orderService = {
  list(filters, currentBranchId) {
    const query = { ...filters, branchId: currentBranchId };
    if (query.activeOnly) {
      query.statuses = ['open', 'in_kitchen', 'served'];
      delete query.activeOnly;
    }
    const { rows, total } = orderRepository.findAll(query);
    return { orders: rows.map((row) => buildDto(row)), total };
  },

  getById(id) {
    return buildDto(loadOrder(id));
  },

  getByCode(code) {
    const order = orderRepository.findByCode(code);
    if (!order) throw ApiError.notFound('ไม่พบออเดอร์นี้');
    return buildDto(order);
  },

  getOpenByTable(tableId) {
    const order = orderRepository.findOpenByTable(tableId);
    return order ? buildDto(order) : null;
  },

  create(payload, user, currentBranchId) {
    const branchId = resolveBranchIdForWrite(currentBranchId, payload.branchId);
    if (payload.tableId) {
      const table = tableRepository.findById(payload.tableId);
      if (!table) throw ApiError.badRequest('ไม่พบโต๊ะที่ระบุ');
      if (orderRepository.findOpenByTable(payload.tableId)) {
        throw ApiError.conflict('โต๊ะนี้มีออเดอร์ที่เปิดอยู่แล้ว กรุณาเพิ่มรายการเข้าออเดอร์เดิม');
      }
    }
    // ผูกลูกค้าแบบ optional (ดู docs/tickets/09-customer-loyalty.md) — ลูกค้าทั่วไปไม่ต้องผูกก็ได้
    if (payload.customerId && !customerRepository.findById(payload.customerId)) {
      throw ApiError.badRequest('ไม่พบลูกค้าที่ระบุ');
    }

    const itemRows = (payload.items ?? []).map(buildItemRow);

    const created = changeOrder(() => {
      const order = orderRepository.create({
        code: orderRepository.nextCode(),
        type: payload.type,
        tableId: payload.tableId,
        waiterId: user?.id,
        customerId: payload.customerId,
        guestCount: payload.guestCount,
        note: payload.note,
        // เลขคิวรับอาหารเฉพาะ takeaway (ดู docs/tickets/10-takeaway-delivery-flow.md) — delivery
        // ไม่มีคนมายืนรอคิวหน้าร้าน ไรเดอร์อ้างอิงจาก code แทน
        queueNumber:
          payload.type === 'takeaway' ? orderRepository.nextQueueNumber(storeDayStart()) : null,
        branchId,
      });
      for (const item of itemRows) orderRepository.addItem(order.id, item);
      if (payload.tableId) tableRepository.setStatus(payload.tableId, 'occupied');
      // ดู docs/tickets/13-order-audit-trail.md — บันทึกทุกครั้งที่เปิดออเดอร์ใหม่ ไม่ใช่แค่
      // เหตุการณ์เสี่ยง เพื่อให้ audit ทางการเงิน/ผู้จัดการย้อนดูได้ว่าใครกดสั่งออเดอร์นี้
      auditLogService.log({
        actorUser: user,
        action: 'order.create',
        summaryArgs: { code: order.code, count: itemRows.length },
        entityType: 'order',
        entityId: order.id,
        summary: `เปิดออเดอร์ใหม่ #${order.code} (${itemRows.length} รายการ)`,
        metadata: {
          orderCode: order.code,
          type: payload.type,
          tableId: payload.tableId,
          itemCount: itemRows.length,
        },
      });
      return order.id;
    });

    const dto = buildDto(created);
    emit(EVENTS.ORDER_CREATED, dto);
    if (dto.tableId) emit(EVENTS.TABLE_UPDATED, { id: dto.tableId, status: 'occupied' });
    return dto;
  },

  addItems(orderId, items, user) {
    const order = loadOrder(orderId);
    assertOrderMutable(order);

    const itemRows = items.map(buildItemRow);
    const updated = changeOrder(() => {
      for (const item of itemRows) {
        const created = orderRepository.addItem(order.id, item);
        // ออเดอร์ที่ส่งครัวไปแล้ว รายการที่เพิ่มใหม่ถือว่า "ส่งครัว" ทันทีโดยไม่ต้องกดส่งซ้ำ
        // (ดู docs/tickets/06-inventory-stock.md) จึงตัดสต๊อกทันทีตรงนี้ ไม่ต้องรอ sendToKitchen
        if (order.status !== 'open') {
          ingredientService.deductForOrderItem(created);
          orderRepository.updateItem(created.id, { stockDeducted: true });
        }
      }
      auditLogService.log({
        actorUser: user,
        action: 'order.item.add',
        summaryArgs: {
          code: order.code,
          count: itemRows.length,
          items: itemRows.map((row) => ({
            name: row.nameSnapshot,
            quantity: row.quantity,
            weightGrams: row.weightGrams ?? null,
          })),
        },
        entityType: 'order',
        entityId: order.id,
        summary: `เพิ่ม ${itemRows.length} รายการเข้าออเดอร์ #${order.code}: ${itemRows
          .map((row) => describeLine(row.nameSnapshot, row))
          .join(', ')}`,
        metadata: {
          orderCode: order.code,
          items: itemRows.map((row) => ({
            name: row.nameSnapshot,
            quantity: row.quantity,
            ...(row.weightGrams ? { weightGrams: row.weightGrams } : {}),
          })),
        },
      });
      return order.id;
    });

    const dto = buildDto(updated);
    emit(EVENTS.ORDER_UPDATED, dto);
    // ถ้าออเดอร์ถูกส่งครัวไปแล้ว รายการที่เพิ่มใหม่ต้องเด้งเข้าครัวทันที
    if (order.status !== 'open') emit(EVENTS.KITCHEN_TICKET, dto, [ROOMS.KITCHEN]);
    return dto;
  },

  updateItem(orderId, itemId, payload, user) {
    const order = loadOrder(orderId);
    assertOrderMutable(order);

    const item = orderRepository.findItemById(itemId);
    if (!item || item.order_id !== order.id) throw ApiError.notFound('ไม่พบรายการนี้ในออเดอร์');
    if (kitchenStarted(item)) {
      throw ApiError.conflict('แก้ไขไม่ได้ เพราะครัวเริ่มทำรายการนี้แล้ว');
    }
    if (item.weight_grams && payload.quantity !== undefined && payload.quantity !== 1) {
      throw ApiError.badRequest('สินค้าชั่งน้ำหนักแก้จำนวนไม่ได้ — ลบรายการนี้แล้วชั่งใหม่');
    }

    const quantity = payload.quantity ?? item.quantity;
    const updated = changeOrder(() => {
      orderRepository.updateItem(itemId, {
        quantity,
        note: payload.note,
        lineTotal: lineTotalFor({
          unitPrice: item.unit_price,
          optionsPrice: item.options_price,
          quantity,
          weightGrams: item.weight_grams,
        }),
      });
      if (item.stock_deducted) {
        ingredientService.adjustForQuantityChange(item, item.quantity, quantity);
      }
      if (quantity !== item.quantity) {
        auditLogService.log({
          actorUser: user,
          action: 'order.item.edit',
          summaryArgs: {
            code: order.code,
            name: item.name_snapshot,
            from: item.quantity,
            to: quantity,
          },
          entityType: 'order_item',
          entityId: item.id,
          summary: `แก้ไขจำนวน "${item.name_snapshot}" ในออเดอร์ #${order.code} จาก ${item.quantity} เป็น ${quantity}`,
          metadata: {
            orderId: order.id,
            orderCode: order.code,
            previousQuantity: item.quantity,
            newQuantity: quantity,
          },
        });
      }
      return order.id;
    });

    const dto = buildDto(updated);
    emit(EVENTS.ORDER_UPDATED, dto);
    return dto;
  },

  removeItem(orderId, itemId, user) {
    const order = loadOrder(orderId);
    assertOrderMutable(order);

    const item = orderRepository.findItemById(itemId);
    if (!item || item.order_id !== order.id) throw ApiError.notFound('ไม่พบรายการนี้ในออเดอร์');
    if (kitchenStarted(item)) {
      throw ApiError.conflict('ลบไม่ได้ เพราะครัวเริ่มทำรายการนี้แล้ว กรุณาใช้การยกเลิกรายการแทน');
    }

    const updated = changeOrder(() => {
      if (item.stock_deducted) ingredientService.restoreForOrderItem(item);
      orderRepository.removeItem(itemId);
      // entityType เป็น 'order' ไม่ใช่ 'order_item' เพราะรายการนี้ถูกลบออกจากฐานข้อมูลจริง
      // (ไม่เหมือน order_item.void ที่แค่เปลี่ยนสถานะ) entityId ที่ถูกลบไปแล้วจะลิงก์ไม่ได้
      auditLogService.log({
        actorUser: user,
        action: 'order.item.remove',
        summaryArgs: {
          code: order.code,
          name: item.name_snapshot,
          quantity: item.quantity,
          weightGrams: item.weight_grams ?? null,
        },
        entityType: 'order',
        entityId: order.id,
        summary: `ลบรายการ "${describeLine(item.name_snapshot, {
          quantity: item.quantity,
          weightGrams: item.weight_grams,
        })}" ออกจากออเดอร์ #${order.code}`,
        metadata: {
          orderCode: order.code,
          itemName: item.name_snapshot,
          quantity: item.quantity,
          ...(item.weight_grams ? { weightGrams: item.weight_grams } : {}),
        },
      });
      return order.id;
    });
    const dto = buildDto(updated);
    emit(EVENTS.ORDER_UPDATED, dto);
    return dto;
  },

  updateItemStatus(orderId, itemId, status, user) {
    const order = loadOrder(orderId);
    const item = orderRepository.findItemById(itemId);
    if (!item || item.order_id !== order.id) throw ApiError.notFound('ไม่พบรายการนี้ในออเดอร์');

    // บิลที่ปิดแล้วและรายการที่รับเงินไปแล้วยกเลิกไม่ได้ (T04 #95, DECISIONS #85) — ยอดขาย VAT ใบกำกับภาษี และสต๊อก
    // ของเงินที่รับไปแล้วต้องไม่เปลี่ยนเงียบๆ ต้องคืนเงินก่อน ส่วนครัวยังเดินสถานะอาหารของบิลที่จ่ายก่อนทำ (takeaway) ได้
    if (status === 'cancelled') {
      if (!MUTABLE_ORDER_STATUSES.includes(order.status)) {
        throw ApiError.conflict('ออเดอร์นี้ปิดแล้ว ไม่สามารถแก้ไขได้');
      }
      if (item.is_paid) {
        throw ApiError.conflict('รายการนี้ชำระเงินแล้ว ต้องคืนเงินก่อนจึงจะยกเลิกได้');
      }
    }

    if (!ITEM_TRANSITIONS[item.status].includes(status)) {
      throw ApiError.conflict(`เปลี่ยนสถานะจาก "${item.status}" เป็น "${status}" ไม่ได้`);
    }

    // ยกเลิกรายการที่ครัวเคยลงมือทำแล้ว (void) ต้องเป็นผู้จัดการขึ้นไป และ log ทุกครั้ง — ดู docs/tickets/08-audit-log.md
    // ตัดสินจากขั้นที่ครัวเคยทำถึง ไม่ใช่สถานะตอนนี้ (T05 #104, DECISIONS #86): ปุ่ม "เลิกทำ" มีไว้แก้กดผิดบนจอครัว
    // ถอยสถานะแล้วรายการยังนับว่าครัวลงมือทำแล้ว ส่วนรายการที่ครัวยังไม่เคยแตะ พนักงานยกเลิกเองได้โดยไม่ log
    const isRiskyVoid = status === 'cancelled' && kitchenStarted(item);
    if (isRiskyVoid && !['admin', 'manager'].includes(user.role)) {
      throw ApiError.forbidden('ยกเลิกรายการที่ครัวทำแล้วต้องใช้สิทธิ์ผู้จัดการ');
    }
    const kitchenReached = furthestKitchenStage(item.kitchen_reached, status);

    const updated = changeOrder(() => {
      orderRepository.updateItem(itemId, { status, kitchenReached });
      if (status === 'cancelled' && item.stock_deducted) {
        ingredientService.restoreForOrderItem(item);
      }
      if (isRiskyVoid) {
        // ถ้าครัวเคยทำไปไกลกว่าสถานะตอนยกเลิก (ถูกเลิกทำถอยกลับมา) ให้ผู้ตรวจเห็นขั้นที่เคยไปถึงด้วย
        const reached = item.kitchen_reached ?? item.status;
        const undone = reached !== item.status;
        auditLogService.log({
          actorUser: user,
          action: 'order_item.void',
          summaryArgs: {
            code: order.code,
            name: item.name_snapshot,
            status: item.status,
            ...(undone ? { reached } : {}),
          },
          entityType: 'order_item',
          entityId: item.id,
          summary: undone
            ? `ยกเลิกรายการ "${item.name_snapshot}" ในออเดอร์ #${order.code} (สถานะก่อนยกเลิก: ${item.status}, ครัวเคยทำถึง: ${reached})`
            : `ยกเลิกรายการ "${item.name_snapshot}" ในออเดอร์ #${order.code} (สถานะก่อนยกเลิก: ${item.status})`,
          metadata: {
            orderId: order.id,
            orderCode: order.code,
            previousStatus: item.status,
            kitchenReached: reached,
          },
        });
      }

      // ถ้าเสิร์ฟครบทุกรายการแล้ว ให้ออเดอร์ขึ้นสถานะ "เสิร์ฟครบ" อัตโนมัติ
      const active = orderRepository
        .findItems(order.id)
        .filter((row) => row.status !== 'cancelled');
      if (
        active.length > 0 &&
        active.every((row) => row.status === 'served') &&
        order.status === 'in_kitchen'
      ) {
        orderRepository.updateStatus(order.id, 'served');
      }
      return order.id;
    });

    const dto = buildDto(updated);
    emit(EVENTS.ORDER_ITEM_UPDATED, {
      orderId: order.id,
      item: toOrderItemDto(orderRepository.findItemById(itemId)),
      order: dto,
    });
    emit(EVENTS.ORDER_UPDATED, dto);
    return dto;
  },

  sendToKitchen(orderId) {
    const order = loadOrder(orderId);
    assertOrderMutable(order);

    const items = orderRepository.findItems(order.id).filter((item) => item.status !== 'cancelled');
    if (items.length === 0) throw ApiError.badRequest('ออเดอร์ยังไม่มีรายการอาหาร');

    const updated = changeOrder(
      () => {
        if (order.status === 'open') orderRepository.updateStatus(order.id, 'in_kitchen');
        // ตัดสต๊อกเฉพาะรายการที่ยังไม่เคยตัด กัน sendToKitchen ที่ถูกเรียกซ้ำ (เช่น มีรายการเพิ่มมาใหม่)
        // ไม่ตัดซ้ำรายการเดิมที่ตัดไปแล้วตั้งแต่รอบก่อน
        for (const item of items) {
          if (!item.stock_deducted) {
            ingredientService.deductForOrderItem(item);
            orderRepository.updateItem(item.id, { stockDeducted: true });
          }
        }
        return order.id;
      },
      { recalculateTotals: false },
    );

    const dto = buildDto(updated);
    emit(EVENTS.KITCHEN_TICKET, dto, [ROOMS.KITCHEN]);
    emit(EVENTS.ORDER_UPDATED, dto);
    return dto;
  },

  updateMeta(orderId, payload) {
    const order = loadOrder(orderId);
    assertOrderMutable(order);
    const updated = changeOrder(
      () => {
        orderRepository.updateMeta(order.id, payload);
        return order.id;
      },
      { recalculateTotals: false },
    );
    const dto = buildDto(updated);
    emit(EVENTS.ORDER_UPDATED, dto);
    return dto;
  },

  applyDiscount(orderId, { type, value }, user) {
    const order = loadOrder(orderId);
    assertOrderMutable(order);

    // เก็บส่วนลดแบบบาท → สตางค์, แบบเปอร์เซ็นต์ → basis point (5.5% = 550)
    const storedValue = type === 'percent' ? Math.round(value * 100) : toSatang(value);
    if (type === 'percent' && value > 100) throw ApiError.badRequest('ส่วนลดเกิน 100% ไม่ได้');

    const updated = changeOrder(() => {
      orderRepository.setDiscount(order.id, {
        discountType: type,
        discountValue: type === 'none' ? 0 : storedValue,
      });
      auditLogService.log({
        actorUser: user,
        action: 'order.discount',
        summaryArgs: { code: order.code, type, value },
        entityType: 'order',
        entityId: order.id,
        summary:
          type === 'none'
            ? `ยกเลิกส่วนลดออเดอร์ #${order.code}`
            : `ให้ส่วนลดออเดอร์ #${order.code} เป็น ${value}${type === 'percent' ? '%' : ' บาท'}`,
        metadata: {
          orderCode: order.code,
          previousType: order.discount_type,
          previousValue: order.discount_value,
          newType: type,
          newValue: storedValue,
        },
      });
      return order.id;
    });

    const dto = buildDto(updated);
    emit(EVENTS.ORDER_UPDATED, dto);
    return dto;
  },

  /** กรอกโค้ดส่วนลด — ถ้าเข้าเงื่อนไขจะผูกไว้กับออเดอร์และคำนวณใหม่ทันที
   * ผูก/ถอดโปรโมชันกระทบยอดขาย/ส่วนลดโดยตรงเหมือน applyDiscount จึง wrap transaction + audit
   * แบบเดียวกัน (ดู docs/tickets/14-financial-audit-trail.md) */
  redeemPromotionCode(orderId, code, user) {
    const order = loadOrder(orderId);
    assertOrderMutable(order);

    const promotion = promotionRepository.findByCode(code);
    if (!promotion) throw ApiError.notFound('ไม่พบโค้ดส่วนลดนี้');

    const items = orderRepository.findItems(orderId);
    const reason = describeIneligibility(promotion, { items, now: new Date() });
    if (reason) throw ApiError.badRequest(reason);

    const updated = changeOrder(() => {
      orderRepository.setPromotion(order.id, {
        promotionId: promotion.id,
        promotionName: promotion.name,
        promotionCode: promotion.code,
      });
      auditLogService.log({
        actorUser: user,
        action: 'order.promotion_redeem',
        summaryArgs: { code: order.code, promoCode: promotion.code, promoName: promotion.name },
        entityType: 'order',
        entityId: order.id,
        summary: `ใช้โค้ดส่วนลด "${promotion.code}" (${promotion.name}) กับออเดอร์ #${order.code}`,
        metadata: {
          orderCode: order.code,
          promotionId: promotion.id,
          promotionCode: promotion.code,
          previousPromotionId: order.promotion_id,
        },
      });
      return order.id;
    });

    const dto = buildDto(updated);
    emit(EVENTS.ORDER_UPDATED, dto);
    return dto;
  },

  /** เอาโปรโมชันที่ผูกด้วยโค้ดออก — ถ้ายังเข้าเงื่อนไขโปรโมชันแบบ auto อื่นอยู่ ระบบจะใส่ให้ใหม่เอง */
  removePromotion(orderId, user) {
    const order = loadOrder(orderId);
    assertOrderMutable(order);

    const updated = changeOrder(() => {
      orderRepository.setPromotion(order.id, {
        promotionId: null,
        promotionName: null,
        promotionCode: null,
      });
      auditLogService.log({
        actorUser: user,
        action: 'order.promotion_remove',
        summaryArgs: { code: order.code },
        entityType: 'order',
        entityId: order.id,
        summary: `เอาโปรโมชันออกจากออเดอร์ #${order.code}`,
        metadata: {
          orderCode: order.code,
          previousPromotionId: order.promotion_id,
          previousPromotionCode: order.promotion_code_snapshot,
        },
      });
      return order.id;
    });

    const dto = buildDto(updated);
    emit(EVENTS.ORDER_UPDATED, dto);
    return dto;
  },

  /** โปรโมชันทั้งหมดที่เข้าเงื่อนไขกับบิลนี้ตอนนี้ — ให้ UI แสดง "โปรโมชันที่ใช้ได้ตอนนี้" */
  listEligiblePromotions(orderId) {
    const order = loadOrder(orderId);
    const items = orderRepository.findItems(orderId);
    const ctx = { items, now: new Date() };

    return promotionRepository
      .findActiveForEngine()
      .map((promotion) => {
        const result = evaluatePromotion(promotion, ctx);
        return {
          promotionId: promotion.id,
          name: promotion.name,
          type: promotion.type,
          requiresCode: Boolean(promotion.code),
          isEligibleNow: Boolean(result),
          discountAmountIfApplied: result ? toBaht(result.discountAmount) : 0,
          isCurrentlyApplied: order.promotion_id === promotion.id,
        };
      })
      .filter((entry) => entry.isEligibleNow || entry.isCurrentlyApplied);
  },

  /** ย้ายออเดอร์ (ที่ยังไม่ปิดบิล) ไปโต๊ะอื่น เช่น ลูกค้าขอย้ายที่นั่ง */
  moveTable(orderId, tableId, user) {
    const order = loadOrder(orderId);
    assertOrderMutable(order);
    if (!order.table_id) throw ApiError.badRequest('ออเดอร์นี้ไม่ได้ผูกกับโต๊ะ ย้ายโต๊ะไม่ได้');
    if (tableId === order.table_id) throw ApiError.badRequest('เลือกโต๊ะเดิม ไม่ต้องย้าย');

    const table = tableRepository.findById(tableId);
    if (!table) throw ApiError.badRequest('ไม่พบโต๊ะที่ระบุ');
    if (orderRepository.findOpenByTable(tableId)) {
      throw ApiError.conflict('โต๊ะปลายทางมีออเดอร์ที่เปิดอยู่แล้ว');
    }

    const oldTableId = order.table_id;
    const oldTable = tableRepository.findById(oldTableId);
    const updated = changeOrder(
      () => {
        orderRepository.updateTable(order.id, tableId);
        tableRepository.setStatus(tableId, 'occupied');
        tableRepository.setStatus(oldTableId, 'available');
        auditLogService.log({
          actorUser: user,
          action: 'order.move_table',
          summaryArgs: {
            code: order.code,
            fromTable: oldTable?.name ?? oldTableId,
            toTable: table.name,
          },
          entityType: 'order',
          entityId: order.id,
          summary: `ย้ายออเดอร์ #${order.code} จากโต๊ะ "${oldTable?.name ?? oldTableId}" ไปโต๊ะ "${table.name}"`,
          metadata: { orderCode: order.code, fromTableId: oldTableId, toTableId: tableId },
        });
        return order.id;
      },
      { recalculateTotals: false },
    );

    const dto = buildDto(updated);
    emit(EVENTS.ORDER_UPDATED, dto);
    emit(EVENTS.TABLE_UPDATED, { id: tableId, status: 'occupied' });
    emit(EVENTS.TABLE_UPDATED, { id: oldTableId, status: 'available' });
    return dto;
  },

  /**
   * ดูผลของการรวมบิลก่อนกดยืนยัน (T09 #96, DECISIONS #77 D3, #98) — ยอดจ่ายแล้วและส่วนลดของทั้งสองฝั่ง ยอดของบิลที่รวมแล้ว
   * และส่วนลดที่จะหายไป (โปรโมชันใช้ได้ตัวเดียวต่อบิล หรือติดเพดาน subtotal) คำนวณด้วยแผนเดียวกับตอนรวมจริง ไม่เขียนอะไรลงฐานข้อมูล
   */
  previewMerge(targetOrderId, sourceOrderId) {
    const target = loadOrder(targetOrderId);
    const source = loadOrder(sourceOrderId);
    const plan = planMerge(target, source);
    const { totals } = plan;
    const paid = plan.paid.target + plan.paid.source;
    const discountsBefore =
      target.discount_amount +
      target.promotion_discount_amount +
      source.discount_amount +
      source.promotion_discount_amount;
    const discountsAfter = totals.discountAmount + totals.promotionDiscountAmount;
    return {
      target: mergeSideDto(target, plan.paid.target),
      source: mergeSideDto(source, plan.paid.source),
      merged: {
        subtotal: toBaht(totals.subtotal),
        discount: toBaht(totals.discountAmount),
        promotionDiscount: toBaht(totals.promotionDiscountAmount),
        promotionName: plan.promo.name,
        serviceCharge: toBaht(totals.serviceCharge),
        vat: toBaht(totals.vat),
        total: toBaht(totals.total),
        paid: toBaht(paid),
        remaining: toBaht(Math.max(totals.total - paid, 0)),
        refundRequired: toBaht(Math.max(paid - totals.total, 0)),
      },
      discountLost: toBaht(Math.max(discountsBefore - discountsAfter, 0)),
    };
  },

  /**
   * รวมออเดอร์ต้นทางเข้ากับออเดอร์ปลายทาง — ใช้ตอนลูกค้าขอรวมโต๊ะ/รวมบิล ย้ายรายการ การชำระ การคืนเงิน และส่วนลดตามไปที่ปลายทาง
   * แล้วปิดต้นทางโดยไม่มียอดเงินค้าง (T09 #96, DECISIONS #77 D3, #98) ทั้งหมดใน transaction เดียว ยอดใหม่ที่ต่ำกว่าเงินที่รับไว้
   * ถูกปฏิเสธ และยอดที่เท่าเงินที่รับไว้พอดีปิดบิลปลายทางทันที (กติกา T07 ใน `settleIfCovered`)
   */
  mergeOrders(targetOrderId, sourceOrderId, user) {
    const target = loadOrder(targetOrderId);
    const source = loadOrder(sourceOrderId);

    const sourceTableId = source.table_id;
    const updated = changeOrder(() => {
      const plan = planMerge(target, source);
      orderRepository.reassignItems(source.id, target.id);
      paymentRepository.reassignToOrder(source.id, target.id);
      refundRepository.reassignToOrder(source.id, target.id);
      orderRepository.setDiscount(target.id, {
        discountType: plan.discount.type,
        discountValue: plan.discount.value,
      });
      orderRepository.setPromotion(target.id, plan.promotion);

      // ต้นทางไม่เหลือรายการ เงิน หรือส่วนลด ยอดเป็น 0 ไม่ถูกนับในรายงานหรือ Z-report
      orderRepository.setDiscount(source.id, { discountType: 'none', discountValue: 0 });
      orderRepository.setPromotion(source.id, {});
      recalculate(source.id);
      orderRepository.updateStatus(source.id, 'cancelled', {
        closedAt: new Date().toISOString(),
        cancelledReason: `รวมเข้ากับบิล #${target.code}`,
      });
      if (sourceTableId) tableRepository.setStatus(sourceTableId, 'available');
      auditLogService.log({
        actorUser: user,
        action: 'order.merge',
        summaryArgs: { source: source.code, target: target.code },
        entityType: 'order',
        entityId: target.id,
        summary: `รวมบิล #${source.code} เข้ากับ #${target.code}`,
        metadata: {
          targetOrderCode: target.code,
          sourceOrderCode: source.code,
          movedPaid: plan.paid.source,
          movedDiscount: source.discount_amount,
          sourcePromotion: source.promotion_name_snapshot,
          mergedPromotion: plan.promo.name,
        },
      });
      return target.id;
    });

    const dto = buildDto(updated);
    emit(EVENTS.ORDER_UPDATED, dto);
    emit(EVENTS.ORDER_UPDATED, buildDto(loadOrder(source.id)));
    if (sourceTableId) emit(EVENTS.TABLE_UPDATED, { id: sourceTableId, status: 'available' });
    return dto;
  },

  cancel(orderId, reason, user) {
    const order = loadOrder(orderId);
    if (order.status === 'paid') throw ApiError.conflict('ออเดอร์ที่ชำระเงินแล้วยกเลิกไม่ได้');
    if (order.status === 'cancelled') throw ApiError.conflict('ออเดอร์นี้ถูกยกเลิกไปแล้ว');

    const updated = changeOrder(() => {
      assertNoMoneyHeld(order);
      const items = orderRepository.findItems(order.id);
      for (const item of items) {
        if (item.status !== 'cancelled' && item.stock_deducted) {
          ingredientService.restoreForOrderItem(item);
        }
      }
      for (const status of ['pending', 'cooking', 'ready']) {
        orderRepository.markItemsStatus(order.id, status, 'cancelled');
      }
      orderRepository.updateStatus(order.id, 'cancelled', {
        closedAt: new Date().toISOString(),
        cancelledReason: reason,
      });
      if (order.table_id) tableRepository.setStatus(order.table_id, 'available');
      auditLogService.log({
        actorUser: user,
        action: 'order.cancel',
        summaryArgs: { code: order.code },
        entityType: 'order',
        entityId: order.id,
        summary: `ยกเลิกออเดอร์ #${order.code}`,
        reason,
        metadata: { orderCode: order.code, previousStatus: order.status },
      });
      return order.id;
    });

    const dto = buildDto(updated);
    emit(EVENTS.ORDER_UPDATED, dto);
    if (order.table_id) emit(EVENTS.TABLE_UPDATED, { id: order.table_id, status: 'available' });
    return dto;
  },

  /** คิวครัว (KDS) — รายการที่ถูกส่งครัวแล้วและยังไม่เสิร์ฟ รวมบิลกลับบ้านของวันนี้ที่จ่ายก่อนทำ (POS MaxIT) */
  kitchenQueue(statuses = ['pending', 'cooking', 'ready']) {
    return orderRepository
      .findItemsByStatuses(statuses, { paidTakeawaySince: storeDayStart() })
      .map(toOrderItemDto);
  },

  /**
   * จอเรียกคิว (POS MaxIT) — เลขคิวกลับบ้านของวันนี้แยกเป็น "กำลังทำ" กับ "เสร็จแล้ว รอรับ"
   * เสร็จ = ทุกรายการที่ไม่ยกเลิกอยู่ที่ ready หรือ served และยังมีอย่างน้อยหนึ่งรายการที่ ready (ยังไม่ได้รับ)
   * เสิร์ฟครบแล้ว = ลูกค้ารับไปแล้ว หายจากจอ
   */
  queueBoard() {
    const preparing = [];
    const ready = [];
    for (const order of orderRepository.findTakeawayQueueSince(storeDayStart())) {
      const active = orderRepository
        .findItems(order.id)
        .filter((item) => item.status !== 'cancelled');
      if (active.length === 0 || active.every((item) => item.status === 'served')) continue;
      if (active.every((item) => item.status === 'ready' || item.status === 'served')) {
        ready.push(order.queue_number);
      } else {
        preparing.push(order.queue_number);
      }
    }
    return {
      storeName: settingsService.get().storeName,
      preparing: preparing.slice(-40),
      // เลขที่เพิ่งเสร็จล่าสุดอยู่ท้าย — จอแสดง 12 เลขล่าสุด กันร้านที่ไม่กดเสิร์ฟมีเลขค้างเต็มจอ
      ready: ready.slice(-12),
    };
  },
};

export default orderService;
