// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import { asyncHandler } from '../../core/asyncHandler.js';
import { ok } from '../../core/response.js';
import { dailySummaryService } from './daily-summary.service.js';

export const dailySummaryController = {
  sendNow: asyncHandler(async (_req, res) => ok(res, await dailySummaryService.sendNow())),
};

export default dailySummaryController;
