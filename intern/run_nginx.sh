#!/bin/sh
# Mục 4.1.2 – chạy trang tĩnh bằng image nginx có sẵn. Viết lệnh bên dưới.
# Script phải chạy được nhiều lần liên tiếp mà không lỗi.
set -e

docker rm -f web-static >/dev/null 2>&1 || true

SITE_DIR="$(pwd -W 2>/dev/null || pwd)/intern/site"

MSYS_NO_PATHCONV=1 docker run -d \
  --name web-static \
  --restart on-failure:3 \
  -p 8084:80 \
  -v "${SITE_DIR}:/usr/share/nginx/html:ro" \
  nginx:1.27-alpine
