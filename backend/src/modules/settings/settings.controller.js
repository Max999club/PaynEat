// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: public store profile.

import { asyncHandler } from '../../core/asyncHandler.js';
import { ok } from '../../core/response.js';
import { settingsService } from './settings.service.js';

export const settingsController = {
  get: asyncHandler(async (_req, res) => ok(res, settingsService.get())),
  publicProfile: asyncHandler(async (_req, res) => ok(res, settingsService.publicProfile())),
  update: asyncHandler(async (req, res) => ok(res, settingsService.update(req.body, req.user))),
};

export default settingsController;
