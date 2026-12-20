# Copyright 2026 Suruch Chakrapeesirisuk
# SPDX-License-Identifier: Apache-2.0

# ---------- build Flutter Web ----------
FROM ghcr.io/cirruslabs/flutter:3.35.1 AS build
WORKDIR /app

ARG API_BASE_URL=http://localhost:3000
ARG DEMO_MODE=false
# true = ซ่อนเมนูที่ร้านอาหารทั่วไปไม่ใช้ (ตาชั่ง ลูกหนี้ หลายสาขา ERP ผู้ช่วย AI ภาษาเกาหลี) — ชุดติดตั้งร้าน deploy/shop/
ARG SIMPLE_SHOP=false

COPY pubspec.* ./
# pubspec อ้าง payneat_lints แบบ path (dev_dependency) — pub get ต้องเห็นแพ็กเกจนี้ก่อน ไม่งั้น
# resolve ไม่ผ่านตั้งแต่ขั้นนี้ ("payneat_lints from path which doesn't exist")
COPY tool/lints ./tool/lints
RUN flutter pub get

COPY . .
RUN flutter build web --release \
      --dart-define=API_BASE_URL=$API_BASE_URL \
      --dart-define=DEMO_MODE=$DEMO_MODE \
      --dart-define=SIMPLE_SHOP=$SIMPLE_SHOP

# ---------- serve ----------
FROM nginx:alpine AS runtime
# nginx.shop.conf = เว็บส่งต่อ /api และ /socket.io ไปคอนเทนเนอร์ api (คู่กับ API_BASE_URL=same-origin)
ARG NGINX_CONF=nginx.conf
COPY --from=build /app/build/web /usr/share/nginx/html
COPY ${NGINX_CONF} /etc/nginx/conf.d/default.conf

EXPOSE 80
