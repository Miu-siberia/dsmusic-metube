# dsmusic-metube

Tải nhạc từ YouTube về Synology NAS, tự xếp vào thư viện cho **Audio Station / DS Music**.

- **MeTube** — giao diện web của `yt-dlp`: dán link là tải, chuyển sang MP3 320kbps, nhúng tag và ảnh bìa, tự chia thư mục theo tên tác giả.
- **beets** *(tuỳ chọn)* — dò MusicBrainz, dọn lại tag, tải ảnh bìa và xếp theo `Ca sĩ/Album/01 Tên bài.mp3`.

Đã chạy thực tế trên **Synology DS220+ (DSM 7)**.

## Cấu trúc thư mục

```
/volume1/music/ThuVien/                  <- MeTube ghi thẳng vào đây
├─ Quang Lê/
│  └─ Gạo Trắng Trăng Thanh.mp3          # không chọn mục -> tự chia theo tác giả
└─ Diep/                                 # mục tự tạo trên web
   └─ Quang Lê/
      └─ ....mp3
```

## Yêu cầu

- Synology có **Container Manager** (hoặc Docker) và bật **SSH**
- Thư mục chia sẻ `music` (thư mục mặc định của Audio Station)

## Cài đặt

```bash
sudo -i                       # chuyển sang root

cd /volume2/docker
git clone https://github.com/Miu-siberia/dsmusic-metube.git
cd dsmusic-metube

cp .env.example .env
vi .env                       # sửa PUID/PGID và đường dẫn

bash setup.sh
```

Lấy đúng `PUID`/`PGID`:

```bash
id tên_user_DSM
```

Mặc định DSM: user đầu tiên là `1026`, group `users` là `100`.

## Sử dụng

Mở `http://<IP_NAS>:8081`, chọn **Audio only**, dán link.

| Muốn gì | Làm sao |
|---|---|
| Nhạc tự chia theo tác giả | Không chọn thư mục, cứ dán link |
| Để riêng vào một mục | Chọn mục trong dropdown cạnh ô URL |
| Tạo mục mới | Gõ tên mới vào ô chọn thư mục — tự tạo, khỏi SSH |
| Đặt tên file | Điền **Custom Name Prefix** trong Advanced Options |
| Đổi tuỳ chọn cho riêng một bài | Ô tuỳ chọn yt-dlp trong Advanced Options, ví dụ `{"outtmpl": "%(title)s.%(ext)s"}` |
| Dọn tag bằng beets | `docker exec beets beet import -q /music` |

### Cho Audio Station thấy nhạc mới

Thường DSM tự index sau vài phút. Nếu lâu quá:
**Control Panel → Indexing Service → Media Indexing → Re-index**

### Chạy beets tự động

**Control Panel → Task Scheduler → Create → Scheduled Task → User-defined script**, lặp mỗi 15 phút:

```bash
docker exec beets beet import -q /music
```

## Tuỳ chỉnh

**Chất lượng / định dạng** — sửa `YTDL_OPTIONS` trong `compose.yaml`:

```yaml
{"key":"FFmpegExtractAudio","preferredcodec":"flac"}
```

**Cách đặt tên thư mục** — sửa `OUTPUT_TEMPLATE`:

```yaml
# mặc định: Tác giả/Tên bài.mp3
- OUTPUT_TEMPLATE=%(artist,creator,uploader)s/%(title)s.%(ext)s

# thêm lớp album
- OUTPUT_TEMPLATE=%(artist,creator,uploader)s/%(album,playlist_title|Singles)s/%(title)s.%(ext)s

# để phẳng, không chia thư mục
- OUTPUT_TEMPLATE=%(title)s.%(ext)s
```

Lưu ý: template áp dụng cho **mọi** lượt tải, kể cả khi đã chọn thư mục — chọn `Diep` sẽ ra `Diep/Tác giả/bài.mp3`. Muốn một mục nào đó nằm phẳng thì phải chạy thêm một container MeTube riêng trỏ vào mục đó.

**Video cần đăng nhập / giới hạn tuổi** — thêm cookie:

```yaml
volumes:
  - ./cookies:/cookies
environment:
  - 'YTDL_OPTIONS={"cookiefile":"/cookies/cookies.txt", ...}'
```

## Bảo mật

`ALLOW_YTDL_OPTIONS_OVERRIDES=true` cho phép nhập tuỳ chọn yt-dlp cho từng lượt tải ngay trên web. Tiện, nhưng ô đó chạy được lệnh bên trong container — **đừng mở MeTube ra Internet khi đang bật**. Giữ trong LAN hoặc sau VPN. Nếu cần public thì xoá dòng đó khỏi `compose.yaml` rồi `docker compose up -d --force-recreate`.

## Lỗi thường gặp

**`Bind mount failed: '/volume1/music/...' does not exist`**
Docker trên DSM không tự tạo thư mục. Chạy `setup.sh`, hoặc tạo tay bằng File Station.

**`PermissionError: [Errno 13] Permission denied: '/downloads/....mp3'`**
Thư mục đích không cho user trong container ghi:

```bash
chmod -R 777 /volume1/music/ThuVien
ls -ld /volume1/music/ThuVien     # phải ra drwxrwxrwx
```

Nếu vẫn ra toàn dấu `-`, thư mục đang dùng ACL của DSM: vào
**Control Panel → Shared Folder → music → Edit → Permissions**, tick **Read/Write** cho user đó.
Hoặc cho container chạy bằng root: đặt `PUID=0`, `PGID=0` trong `.env`.

**`WARN Found multiple config files with supported names: compose.yaml, docker-compose.yml`**
Container Manager tạo sẵn `compose.yaml`, và Docker ưu tiên file đó — sửa `docker-compose.yml` sẽ không có tác dụng. Chỉ giữ **một** file:

```bash
cd /volume2/docker/dsmusic-metube
rm -f docker-compose.yml
```

**Sửa compose rồi mà container vẫn mount thư mục cũ**
`docker restart` và `docker compose up -d` đôi khi giữ nguyên container cũ. Xoá hẳn rồi tạo lại:

```bash
docker rm -f metube
docker compose up -d
docker inspect metube --format '{{range .Mounts}}{{.Source}} => {{.Destination}}{{"\n"}}{{end}}'
```

**Dropdown thư mục không hiện mục vừa tạo**
Danh sách chỉ nạp lúc mở trang — bấm **Ctrl + F5**.

**Kiểm tra nhanh container có ghi được không**

```bash
docker exec metube touch /downloads/test.txt && echo OK
```

**Nhạc Việt bị beets bỏ qua tag**
MusicBrainz thiếu dữ liệu nhạc Việt. Nhờ `quiet_fallback: asis`, file vẫn vào thư viện theo tag sẵn có chứ không kẹt lại.

**Tên thư mục ra "Quang Lê Official" thay vì "Quang Lê"**
YouTube không có field `artist` nên template rơi về tên kênh. Dùng beets để chuẩn hoá lại.

## Giấy phép

MIT
