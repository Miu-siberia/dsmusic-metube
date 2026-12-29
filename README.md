# dsmusic-metube

Tải nhạc từ YouTube về Synology NAS và tự động sắp xếp vào thư viện cho **Audio Station / DS Music**.

- **MeTube** — giao diện web của `yt-dlp`: dán link là tải, tự chuyển sang MP3 320kbps, nhúng tag và ảnh bìa.
- **beets** — tự dò MusicBrainz, sửa tag, tải ảnh bìa và xếp nhạc thành `Ca sĩ/Album/01 Tên bài.mp3`.

Đã chạy thực tế trên **Synology DS220+ (DSM 7)**.

## Yêu cầu

- Synology có **Container Manager** (hoặc Docker) và bật **SSH**
- Thư mục chia sẻ `music` (thư mục mặc định của Audio Station)

## Cài đặt

```bash
# SSH vào NAS rồi chuyển sang root
sudo -i

cd /volume2/docker
git clone https://github.com/Miu-siberia/dsmusic-metube.git
cd dsmusic-metube

# Tạo file cấu hình rồi sửa cho đúng NAS của bạn
cp .env.example .env
vi .env          # sửa PUID/PGID và đường dẫn volume

bash setup.sh
```

Lấy đúng `PUID`/`PGID`:

```bash
id tên_user_DSM
```

Mặc định trên DSM: user đầu tiên là `1026`, group `users` là `100`.

## Sử dụng

| Việc | Cách làm |
|---|---|
| Tải nhạc | Mở `http://<IP_NAS>:8081`, chọn **Audio only**, dán link |
| Nhạc vừa tải | `/volume1/music/MeTube` |
| Thư viện đã sắp xếp | `/volume1/music/ThuVien` |
| Sắp xếp thủ công | `docker exec beets beet import -q /downloads` |

### Tự động sắp xếp

**Control Panel → Task Scheduler → Create → Scheduled Task → User-defined script**, lặp mỗi 15 phút:

```bash
docker exec beets beet import -q /downloads
```

### Cho Audio Station thấy nhạc mới

Thường DSM tự index sau vài phút. Nếu lâu quá:
**Control Panel → Indexing Service → Media Indexing → Re-index**

## Tuỳ chỉnh

**Đổi chất lượng / định dạng** — sửa `YTDL_OPTIONS` trong `docker-compose.yml`:

```yaml
{"key":"FFmpegExtractAudio","preferredcodec":"flac"}
```

**Chia thư mục ngay từ MeTube** (không dùng beets) — sửa `OUTPUT_TEMPLATE`:

```yaml
- OUTPUT_TEMPLATE=%(artist,uploader)s/%(album,playlist_title|Singles)s/%(title)s.%(ext)s
```

**Tải video có giới hạn tuổi / cần đăng nhập** — thêm cookie:

```yaml
volumes:
  - ./cookies:/cookies
environment:
  - 'YTDL_OPTIONS={"cookiefile":"/cookies/cookies.txt", ...}'
```

## Lỗi thường gặp

**`Bind mount failed: '/volume1/music/MeTube' does not exist`**
Docker trên DSM không tự tạo thư mục. Chạy `setup.sh`, hoặc tạo tay bằng File Station.

**`PermissionError: [Errno 13] Permission denied: '/downloads/....mp3'`**
Thư mục đích không cho user trong container ghi:

```bash
chmod -R 777 /volume1/music/MeTube
ls -ld /volume1/music/MeTube      # phải ra drwxrwxrwx
```

Nếu `ls` vẫn ra toàn dấu `-`, thư mục đang dùng ACL của DSM: vào
**Control Panel → Shared Folder → music → Edit → Permissions**, tick **Read/Write** cho user đó.
Hoặc cho container chạy bằng root: đặt `PUID=0`, `PGID=0` trong `.env`.

**Nhạc Việt bị beets bỏ qua tag**
MusicBrainz thiếu dữ liệu nhạc Việt. Nhờ `quiet_fallback: asis` file vẫn được chuyển vào thư viện theo tag sẵn có, không bị kẹt lại.

**Kiểm tra nhanh container có ghi được không**

```bash
docker exec metube touch /downloads/test.txt && echo OK
```

## Giấy phép

MIT
