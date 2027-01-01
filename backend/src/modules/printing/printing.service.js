// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Added by MaxIT Chanthaburi (POS MaxIT), 2027: print relay so phones and tablets that open the
// web app can print to a LAN receipt printer through the shop server.

import net from 'node:net';
import { ApiError } from '../../core/ApiError.js';

/** พอร์ตเครื่องพิมพ์ความร้อนแบบ raw (ESC/POS) — 9100 เป็นค่ามาตรฐาน บางรุ่นใช้ 9101–9109 */
export const PRINTER_PORT_MIN = 9100;
export const PRINTER_PORT_MAX = 9109;

/**
 * รับเฉพาะ IPv4 ในวงแลนส่วนตัว (10/8, 172.16/12, 192.168/16) — เครื่องแม่ข่ายส่งข้อมูลต่อให้
 * เครื่องพิมพ์ในร้านเท่านั้น ไม่ใช่ทางออกไปเครื่องอื่นบนอินเทอร์เน็ต
 */
export const isPrivateLanIpv4 = (host) => {
  if (net.isIPv4(host) === false) return false;
  const [a, b] = host.split('.').map(Number);
  if (a === 10) return true;
  if (a === 172 && b >= 16 && b <= 31) return true;
  if (a === 192 && b === 168) return true;
  return false;
};

const defaultSend = (host, port, bytes, timeoutMs) =>
  new Promise((resolve, reject) => {
    const socket = net.createConnection({ host, port });
    let settled = false;
    const finish = (error) => {
      if (settled) return;
      settled = true;
      socket.destroy();
      if (error) reject(error);
      else resolve();
    };
    socket.setTimeout(timeoutMs, () => finish(new Error('timeout')));
    socket.once('error', finish);
    socket.once('connect', () => {
      socket.end(bytes, () => finish());
    });
  });

let sendImpl = defaultSend;

export const printingService = {
  /** เปลี่ยนตัวส่งจริงในเทสต์ — คืนค่าตัวเดิมเพื่อใส่กลับ */
  setTransportForTests(fn) {
    const previous = sendImpl;
    sendImpl = fn ?? defaultSend;
    return previous;
  },

  async send({ host, port, data }) {
    if (!isPrivateLanIpv4(host)) {
      throw ApiError.badRequest(
        'IP เครื่องพิมพ์ต้องเป็นเครื่องในวงแลนของร้าน (ขึ้นต้น 192.168., 10. หรือ 172.16–31.)',
      );
    }
    if (port < PRINTER_PORT_MIN || port > PRINTER_PORT_MAX) {
      throw ApiError.badRequest(
        `พอร์ตเครื่องพิมพ์ต้องอยู่ระหว่าง ${PRINTER_PORT_MIN}–${PRINTER_PORT_MAX} (ปกติ 9100)`,
      );
    }
    const bytes = Buffer.from(data, 'base64');
    if (bytes.length === 0) throw ApiError.badRequest('ไม่มีข้อมูลที่จะพิมพ์');
    try {
      await sendImpl(host, port, bytes, 8000);
    } catch {
      throw new ApiError(
        502,
        `เชื่อมต่อเครื่องพิมพ์ ${host}:${port} ไม่ได้ — ตรวจว่าเปิดเครื่องพิมพ์และต่อสายแลนในร้านแล้ว`,
        { code: 'PRINTER_UNREACHABLE' },
      );
    }
    return { printed: true, bytes: bytes.length };
  },
};

export default printingService;
