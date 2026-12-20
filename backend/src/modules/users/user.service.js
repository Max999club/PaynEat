// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import bcrypt from 'bcryptjs';
import { ApiError } from '../../core/ApiError.js';
import { getDb } from '../../db/index.js';
import { auditLogService } from '../audit-logs/audit-log.service.js';
import { branchRepository } from '../branches/branch.repository.js';
import { userRepository } from './user.repository.js';
import { toUserDto } from './user.mapper.js';
import { disconnectUser } from '../../realtime/socket.js';

// ผู้จัดการจัดการได้เฉพาะพนักงานเสิร์ฟ ครัว และแคชเชียร์ ที่มีสิทธิ์ในสาขาเดียวกับตัวเองอย่างน้อยหนึ่งสาขา
// บัญชีผู้จัดการและแอดมิน (รวมบัญชีตัวเอง) เป็นของแอดมินเท่านั้น (T22 #86, docs/DECISIONS.md #77 D9, #92)
export const STAFF_ROLES = ['waiter', 'kitchen', 'cashier'];
const STAFF_ONLY = 'ผู้จัดการจัดการได้เฉพาะบัญชีพนักงานเสิร์ฟ ครัว และแคชเชียร์';

const isAdmin = (user) => user?.role === 'admin';
const managedBranchIds = (user) => branchRepository.listForUser(user).map((branch) => branch.id);

/** บทบาทที่ผู้ทำรายการตั้งให้คนอื่นได้ */
const assertAssignableRole = (actingUser, role) => {
  if (role !== undefined && !isAdmin(actingUser) && !STAFF_ROLES.includes(role)) {
    throw ApiError.forbidden(STAFF_ONLY);
  }
};

/** บัญชีระดับผู้จัดการขึ้นไป = 403 ทุกสาขา ส่วนพนักงานนอกสาขาของผู้จัดการ = 404 เหมือนไม่มีอยู่ในรายการที่เขาเห็น */
const assertCanManage = (actingUser, target) => {
  if (isAdmin(actingUser)) return;
  if (!STAFF_ROLES.includes(target.role)) throw ApiError.forbidden(STAFF_ONLY);
  if (!userRepository.inBranches(target.id, managedBranchIds(actingUser))) {
    throw ApiError.notFound('ไม่พบผู้ใช้งานนี้');
  }
};

const findTarget = (id) => {
  const user = userRepository.findById(id);
  if (!user) throw ApiError.notFound('ไม่พบผู้ใช้งานนี้');
  return toUserDto(user);
};

export const userService = {
  list(filters, actingUser) {
    const scope = isAdmin(actingUser)
      ? {}
      : { roles: STAFF_ROLES, branchIds: managedBranchIds(actingUser) };
    return userRepository.findAll({ ...filters, ...scope }).map(toUserDto);
  },

  getById(id, actingUser) {
    const target = findTarget(id);
    assertCanManage(actingUser, target);
    return target;
  },

  // currentBranchId มาจาก req.branchId ของผู้สร้าง (null เฉพาะ admin โหมด "ทุกสาขา" ดู
  // docs/DECISIONS.md #36) — พนักงานใหม่ต้องมีสิทธิ์เข้าอย่างน้อย 1 สาขาเสมอ ไม่งั้นจะล็อกอินไม่ได้
  // เลย (สาขาว่างเปล่า) จึงต้องระบุ branchId มาทาง payload แทนตอนสร้างในโหมดนี้
  create({ name, username, password, role, branchId }, actingUser, currentBranchId) {
    assertAssignableRole(actingUser, role);
    if (userRepository.findByUsername(username)) {
      throw ApiError.conflict('username นี้ถูกใช้งานแล้ว');
    }
    const resolvedBranchId = currentBranchId ?? branchId;
    if (!resolvedBranchId) {
      throw ApiError.badRequest('ต้องระบุ branchId เพราะกำลังดูข้อมูลรวมทุกสาขาอยู่ (โหมดทุกสาขา)');
    }
    if (!branchRepository.findById(resolvedBranchId)) {
      throw ApiError.badRequest('ไม่พบสาขานี้');
    }

    const run = getDb().transaction(() => {
      const passwordHash = bcrypt.hashSync(password, 10);
      const created = userRepository.create({ name, username, passwordHash, role });
      branchRepository.addUser(created.id, resolvedBranchId);
      return created;
    });
    return toUserDto(run());
  },

  update(id, payload, actingUser) {
    const target = this.getById(id, actingUser);
    assertAssignableRole(actingUser, payload.role);
    // ห้ามลดสิทธิ์/ปิดบัญชีตัวเอง — กดพลาดครั้งเดียวแล้วล็อกตัวเองออกจากหน้าจัดการพนักงานทันที
    // (เหลือ admin คนเดียวในร้าน = ไม่มีใครเปิดคืนให้ได้) ดู docs/DECISIONS.md #62
    if (Number(id) === Number(actingUser.id)) {
      if (payload.role !== undefined && payload.role !== target.role) {
        throw ApiError.badRequest('ไม่สามารถเปลี่ยนบทบาทของบัญชีตัวเองได้');
      }
      if (payload.isActive === false) {
        throw ApiError.badRequest('ไม่สามารถปิดการใช้งานบัญชีตัวเองได้');
      }
    }

    const run = getDb().transaction(() => {
      const updated = userRepository.update(id, payload);
      // แก้ role กับปิดการใช้งานเป็นการกระทำที่เสี่ยง ต้อง log แยกจากกัน (แก้ชื่อเฉยๆ ไม่ต้อง log)
      // ดู docs/tickets/08-audit-log.md
      if (payload.role !== undefined && payload.role !== target.role) {
        auditLogService.log({
          actorUser: actingUser,
          action: 'user.role_change',
          summaryArgs: { name: target.name, from: target.role, to: payload.role },
          entityType: 'user',
          entityId: target.id,
          summary: `เปลี่ยนสิทธิ์บัญชี "${target.name}" จาก ${target.role} เป็น ${payload.role}`,
          metadata: { username: target.username, previousRole: target.role, newRole: payload.role },
        });
      }
      if (payload.isActive === false && target.isActive) {
        auditLogService.log({
          actorUser: actingUser,
          action: 'user.deactivate',
          summaryArgs: { name: target.name, username: target.username },
          entityType: 'user',
          entityId: target.id,
          summary: `ปิดการใช้งานบัญชี "${target.name}" (${target.username})`,
          metadata: { username: target.username },
        });
      }
      return updated;
    });
    const result = toUserDto(run());
    // เครื่องที่ต่อสดอยู่ต้องต่อใหม่และผ่านการตรวจด้วยสถานะใหม่ (ปิดบัญชี/เปลี่ยนบทบาท)
    if (
      payload.isActive === false ||
      (payload.role !== undefined && payload.role !== target.role)
    ) {
      disconnectUser(target.id);
    }
    return result;
  },

  resetPassword(id, password, actingUser) {
    const target = this.getById(id, actingUser);

    const run = getDb().transaction(() => {
      const updated = userRepository.updatePassword(id, bcrypt.hashSync(password, 10));
      auditLogService.log({
        actorUser: actingUser,
        action: 'user.password_reset',
        summaryArgs: { name: target.name, username: target.username },
        entityType: 'user',
        entityId: target.id,
        summary: `ตั้งรหัสผ่านใหม่ให้บัญชี "${target.name}" (${target.username})`,
        metadata: { username: target.username },
      });
      return updated;
    });
    return toUserDto(run());
  },

  remove(id, actingUser) {
    if (Number(id) === Number(actingUser.id)) {
      throw ApiError.badRequest('ไม่สามารถลบบัญชีของตัวเองได้');
    }
    const target = this.getById(id, actingUser);

    const run = getDb().transaction(() => {
      userRepository.remove(id);
      auditLogService.log({
        actorUser: actingUser,
        action: 'user.delete',
        summaryArgs: { name: target.name, username: target.username },
        entityType: 'user',
        entityId: target.id,
        summary: `ลบบัญชี "${target.name}" (${target.username}) ออกจากระบบ`,
        metadata: { username: target.username, role: target.role },
      });
    });
    try {
      run();
    } catch (error) {
      // บัญชีที่มีประวัติกะ/ธุรกรรมอ้างอิงอยู่ (foreign key แบบ RESTRICT) ลบไม่ได้ — ปิดการใช้งานแทน
      // ประวัติการเงินต้องยังบอกได้ว่าใครทำ (T19)
      // (SQLite รายงาน ON DELETE RESTRICT เป็น SQLITE_CONSTRAINT_TRIGGER ส่วน FK ปกติเป็น _FOREIGNKEY)
      if (/^SQLITE_CONSTRAINT/.test(error?.code) && /FOREIGN KEY/.test(error.message)) {
        throw new ApiError(
          409,
          'บัญชีนี้มีประวัติการทำรายการแล้วจึงลบไม่ได้ ให้ปิดการใช้งานบัญชีแทน',
          { code: 'USER_HAS_HISTORY' },
        );
      }
      throw error;
    }
    disconnectUser(target.id);
  },
};

export default userService;
