// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

/**
 * Smoke test of the shop install: a waiter's order reaches the kitchen screen in real time,
 * with every request going through the web port (8080) the way tablets on the shop Wi-Fi reach it.
 *
 *   PAYNEAT_URL=http://localhost:8080 ADMIN_PASSWORD=... WAITER_PASSWORD=... KITCHEN_PASSWORD=... \
 *     node smoke-kitchen.mjs
 *
 * Needs socket.io-client next to it (npm i socket.io-client). Creates one menu item and one order.
 */
import { io } from "socket.io-client";

const base = process.env.PAYNEAT_URL ?? "http://localhost:8080";
const api = `${base}/api/v1`;

const call = async (method, path, token, body) => {
  const res = await fetch(`${api}${path}`, {
    method,
    headers: {
      "content-type": "application/json",
      ...(token ? { authorization: `Bearer ${token}` } : {}),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const json = await res.json().catch(() => ({}));
  if (!res.ok)
    throw new Error(
      `${method} ${path} -> ${res.status} ${JSON.stringify(json)}`,
    );
  return json.data;
};

const login = async (username, password) =>
  (await call("POST", "/auth/login", null, { username, password })).token;

const admin = await login("admin", process.env.ADMIN_PASSWORD);
const waiter = await login("waiter1", process.env.WAITER_PASSWORD);
const kitchen = await login("kitchen", process.env.KITCHEN_PASSWORD);

const [category] = await call("GET", "/categories", admin);
const menuItem = await call("POST", "/menu-items", admin, {
  categoryId: category.id,
  name: "ข้าวผัดทดสอบครัว",
  price: 60,
});
const [table] = await call("GET", "/tables", waiter);

// The kitchen screen connects first, like a tablet left open in the kitchen.
const socket = io(base, {
  transports: ["websocket"],
  auth: { token: kitchen },
  reconnection: false,
});
await new Promise((resolve, reject) => {
  socket.on("connected", resolve);
  socket.on("connect_error", reject);
});
const ticket = new Promise((resolve, reject) => {
  const timer = setTimeout(
    () => reject(new Error("kitchen:ticket did not arrive in 10 s")),
    10_000,
  );
  socket.on("kitchen:ticket", (payload) => {
    clearTimeout(timer);
    resolve(payload);
  });
});

const order = await call("POST", "/orders", waiter, {
  type: "dine_in",
  tableId: table.id,
  guestCount: 2,
  items: [{ menuItemId: menuItem.id, quantity: 2 }],
});
await call("POST", `/orders/${order.id}/send-to-kitchen`, waiter);

const payload = await ticket;
socket.close();
const names = (payload.items ?? []).map(
  (item) => item.name ?? item.menuItemName,
);
if (payload.id !== order.id || !names.includes(menuItem.name)) {
  throw new Error(
    `unexpected kitchen ticket: ${JSON.stringify(payload).slice(0, 400)}`,
  );
}

const queue = await call("GET", "/orders/kitchen/queue", kitchen);
const queued = (Array.isArray(queue) ? queue : (queue.orders ?? [])).some(
  (o) => o.id === order.id,
);
if (!queued) throw new Error("the order is not in the kitchen queue");

console.log(
  `OK: order ${order.code ?? order.id} for ${table.name} reached the kitchen screen`,
);
