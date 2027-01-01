// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: counter QR ordering; QR address setting.

import { asyncHandler } from '../../core/asyncHandler.js';
import { ok, created } from '../../core/response.js';
import { counterOrderService } from './counter-order.service.js';

export const counterOrderController = {
  getInfo: asyncHandler(async (req, res) =>
    ok(res, counterOrderService.getInfo(req.validated.params.token)),
  ),
  getMenu: asyncHandler(async (req, res) =>
    ok(res, counterOrderService.getMenu(req.validated.params.token)),
  ),
  createOrder: asyncHandler(async (req, res) =>
    created(
      res,
      counterOrderService.createOrder(req.validated.params.token, req.validated.body.items),
    ),
  ),
  getTicket: asyncHandler(async (req, res) =>
    ok(res, counterOrderService.getTicket(req.validated.params.ticket)),
  ),
  getToken: asyncHandler(async (_req, res) => ok(res, counterOrderService.getToken())),
  regenerateToken: asyncHandler(async (_req, res) =>
    ok(res, counterOrderService.regenerateToken()),
  ),
  getQrAddress: asyncHandler(async (_req, res) => ok(res, counterOrderService.getQrAddress())),
  setQrAddress: asyncHandler(async (req, res) =>
    ok(res, counterOrderService.setQrAddress(req.validated.body.baseUrl, req.user)),
  ),
};
