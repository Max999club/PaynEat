// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: queue board.

import { asyncHandler } from '../../core/asyncHandler.js';
import { ok } from '../../core/response.js';
import { publicOrderService } from './public-order.service.js';
import { orderService } from '../orders/order.service.js';

export const publicOrderController = {
  getTable: asyncHandler(async (req, res) =>
    ok(res, publicOrderService.getTable(req.validated.params.qrToken)),
  ),
  getMenu: asyncHandler(async (req, res) =>
    ok(res, publicOrderService.getMenu(req.validated.params.qrToken)),
  ),
  // POS MaxIT: จอเรียกคิวของร้านแบบยืนรอ — เปิดได้โดยไม่ login ให้แค่เลขคิวกับชื่อร้าน
  queueBoard: asyncHandler(async (_req, res) => ok(res, orderService.queueBoard())),
  addItems: asyncHandler(async (req, res) =>
    ok(res, publicOrderService.addItems(req.validated.params.qrToken, req.validated.body.items)),
  ),
};

export default publicOrderController;
