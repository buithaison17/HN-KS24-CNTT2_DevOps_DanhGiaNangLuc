# Bài làm DevOps – ShopLite

Họ tên: Bùi Thái Sơn
Mã sinh viên:
Lớp: HN-K24-CNTT2
Repository: https://github.com/buithaison17/HN-KS24-CNTT2_DevOps_DanhGiaNangLuc

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git  - [x] 4.1.2 Nginx  - [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile  - [x] 4.2.2 docker-compose  - [x] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | `docker compose -f junior/docker-compose.yml up -d` báo `unable to prepare context: path "...\junior\app" not found` | Service `api` khai báo `build: ./app` nhưng compose file nằm trong `junior/`, app thật ở `../app` | Đổi thành `build: ../app` | `docker compose -f junior/docker-compose.yml config` không lỗi; `up -d --build` build được image api |
| 2 | api không kết nối được PostgreSQL | `postgres` chỉ nối network `data`, `api` chỉ nối network `backend` → hai dịch vụ không thấy nhau | Cho `api` nối cả hai network `backend` và `data` | `docker compose exec api wget -qO- http://postgres:5432` / health `db: UP` |
| 3 | api kết nối sai cổng CSDL | `DB_PORT: "5433"` trong khi postgres nghe 5432 | Sửa `DB_PORT: "5432"` | `docker compose exec api env | grep DB_PORT`; `/actuator/health` có `db: UP` |
| 4 | Biến môi trường không khớp: compose đọc `${DB_PASSWORD}` nhưng `.env.example` khai báo `DB_PASSWORD`, `DB_PORT`, `PG_DB`, `PG_USER`, `HTTP_PORT` lộn xộn; gateway map `8090:8080` trong khi nginx `listen 80` | Cách dùng biến môi trường sai ngay từ đề bài | Thống nhất compose đọc `PG_DB`, `PG_USER`, `PG_PASSWORD`, `HTTP_PORT`; sửa `.env.example` đủ 4 khoá; gateway map `${HTTP_PORT}:80` | `cp junior/.env.example junior/.env` rồi `up -d`; `curl localhost:8090/api/products` trả 200 |
| 5 | postgres/api không có healthcheck; api có thể khởi động trước khi CSDL sẵn sàng trên volume trống | Thiếu `healthcheck` và `depends_on` dạng `service_healthy` | Thêm healthcheck `pg_isready` cho postgres, `wget /actuator/health` cho api; `depends_on: postgres: condition: service_healthy` | `docker compose ps` hiện `healthy` cho postgres và api |

### Pipeline phát hành (release.yml): lỗi đã sửa

- `runs-on: ubuntu-lastest` → gõ sai, sửa thành `ubuntu-latest` (job không bao giờ được tạo nếu sai).
- Thiếu `permissions: packages: write` → `GITHUB_TOKEN` mặc định không có quyền đẩy image lên GHCR, thêm block `permissions`.
- `./gradlew test` chạy ở thư mục gốc repo trong khi `gradlew` nằm trong `app/` → thêm `defaults.run.working-directory: app`.
- `context: ./app` + `file: Dockerfile` sai ngữ cảnh → chỉ cần `context: ./app`, `file` mặc định là `Dockerfile` trong context.
- Tách job `test` và job `image` (`needs: test`) để chỉ đẩy image khi test xanh; thêm tag `latest`; truyền `build-args APP_VERSION=${{ github.ref_name }}` để `/api/version` trả đúng tên tag deploy-*.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Review `junior/docker-compose.yml` xem còn lỗi gì | Chỉ ra sai build context, sai port DB, api/postgres khác network, gateway map sai cổng, biến môi trường không khớp | Giữ toàn bộ vì đối chiếu đúng hiện tượng `up` không lên; tự kiểm chứng bằng `docker compose config` và `up -d --build` |
| 2 | Healthcheck cho api trong image JRE alpine không có curl | Dùng `wget` của busybox có sẵn trong alpine | Giữ, vì `eclipse-temurin:17-jre-alpine` có sẵn busybox wget, không cần cài curl làm tăng image |
| 3 | Cách để `/api/version` trả đúng tên tag deploy-* | `ARG APP_VERSION` + `ENV` trong Dockerfile, truyền `build-args` từ workflow | Giữ; đã thêm ARG/ENV vào stage cuối `app/Dockerfile` |
| 4 | release.yml còn lỗi gì ngoài `ubuntu-lastest` | Thiếu `packages: write`, sai working-directory, nên tách job test/image, thêm tag latest | Giữ; sửa toàn bộ và tự đọc lại workflow trước khi push tag |
