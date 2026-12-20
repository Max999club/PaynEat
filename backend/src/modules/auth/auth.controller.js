// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import { ApiError } from '../../core/ApiError.js';
import { asyncHandler } from '../../core/asyncHandler.js';
import { createRateLimiter } from '../../core/rateLimit.js';
import { ok } from '../../core/response.js';
import { authService } from './auth.service.js';

// จำกัดการล็อกอินผิด: ต่อเครื่อง+ชื่อผู้ใช้ 5 ครั้ง และต่อชื่อผู้ใช้ (ทุกเครื่องรวมกัน) 20 ครั้ง ใน 15 นาที
// ล็อกอินถูกแล้วล้างตัวนับของเครื่องนั้น ระหว่างถูกจำกัดตอบ 429 โดยไม่ตรวจรหัสผ่านเลย
export const LOGIN_WINDOW_MS = 15 * 60 * 1000;
const failuresPerClient = createRateLimiter({ windowMs: LOGIN_WINDOW_MS, max: 5 });
const failuresPerUsername = createRateLimiter({ windowMs: LOGIN_WINDOW_MS, max: 20 });

const login = (req) => {
  const username = String(req.body.username ?? '')
    .trim()
    .toLowerCase();
  const clientKey = `${req.ip ?? 'unknown'}|${username}`;
  if (failuresPerClient.isLimited(clientKey) || failuresPerUsername.isLimited(username)) {
    throw ApiError.tooManyRequests('เข้าสู่ระบบไม่สำเร็จหลายครั้ง กรุณารอ 15 นาทีแล้วลองใหม่');
  }
  try {
    const result = authService.login(req.body);
    failuresPerClient.reset(clientKey);
    return result;
  } catch (error) {
    if (error?.statusCode === 401) {
      failuresPerClient.hit(clientKey);
      failuresPerUsername.hit(username);
    }
    throw error;
  }
};

export const authController = {
  login: asyncHandler(async (req, res) => ok(res, login(req))),

  selectBranch: asyncHandler(async (req, res) =>
    ok(res, authService.selectBranch(req.user, req.body.branchId ?? null)),
  ),

  me: asyncHandler(async (req, res) => ok(res, authService.me(req.user.id, req.branchId))),

  changePassword: asyncHandler(async (req, res) => {
    authService.changePassword(req.user.id, req.body);
    return ok(res, { message: 'เปลี่ยนรหัสผ่านเรียบร้อยแล้ว' });
  }),
};

export default authController;
