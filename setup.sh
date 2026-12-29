#!/bin/bash
# Cài MeTube + beets cho Synology DSM (Audio Station / DS Music)
# Chạy bằng root:  sudo bash setup.sh
set -e

cd "$(dirname "$0")"

if [ ! -f .env ]; then
  echo ">> Chưa có .env, đang tạo từ .env.example — sửa lại rồi chạy lại script."
  cp .env.example .env
  exit 1
fi

set -a; . ./.env; set +a

echo ">> Tạo thư mục..."
mkdir -p "$DOWNLOAD_DIR" "$LIBRARY_DIR" "$DOCKER_DIR/state" "$DOCKER_DIR/tmp" beets/config

echo ">> Gán quyền cho ${PUID}:${PGID}..."
chown -R "$PUID:$PGID" "$DOWNLOAD_DIR" "$LIBRARY_DIR" "$DOCKER_DIR" beets/config
chmod -R 777 "$DOWNLOAD_DIR" "$LIBRARY_DIR"

echo ">> Khởi động container..."
docker compose up -d || docker-compose up -d

echo
echo "Xong!"
echo "  MeTube : http://$(hostname -i | awk '{print $1}'):${METUBE_PORT:-8081}"
echo "  Nhạc   : $DOWNLOAD_DIR  ->  $LIBRARY_DIR"
echo
echo "Chạy sắp xếp nhạc thủ công:  docker exec beets beet import -q /downloads"
echo "Tự động: Control Panel > Task Scheduler > User-defined script, mỗi 15 phút, lệnh trên."
