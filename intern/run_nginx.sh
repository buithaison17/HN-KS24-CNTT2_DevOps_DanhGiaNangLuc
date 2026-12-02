#!/bin/sh
# Mục 4.1.2 – chạy trang tĩnh bằng image nginx có sẵn. Viết lệnh bên dưới.
# Script phải chạy được nhiều lần liên tiếp mà không lỗi.
set -e

CONTAINER_NAME="nginx-tinh"
IMAGE_NAME="nginx:1.26-alpine"
SITE_DIR="$(pwd)/intern/site/"

if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
  docker rm -f "$CONTAINER_NAME" >/dev/null
fi

docker run -d \
  --name "$CONTAINER_NAME" \
  --restart always \
  -p 8083:80 \
  -v "${SITE_DIR}:/usr/share/nginx/html:ro" \
  "$IMAGE_NAME"