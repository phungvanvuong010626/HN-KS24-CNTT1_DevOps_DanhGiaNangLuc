# Bài làm DevOps – ShopLite

Họ tên: Phùng Văn Vượng
Mã sinh viên: <Điền mã sinh viên>
Lớp: HN-KS24-CNTT1
Repository: https://github.com/phungvanvuong010626/HN-KS24-CNTT1_DevOps_DanhGiaNangLuc

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git  - [ ] 4.1.2 Nginx  - [ ] 4.1.3 PostgreSQL
- [ ] 4.2.1 Dockerfile  - [ ] 4.2.2 docker-compose  - [ ] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | `docker compose -f junior/docker-compose.yml up -d --build` báo lỗi `service "web" depends on undefined service "api"` | Trong `junior/docker-compose.yml`, service `web` khai báo `depends_on: - api`, nhưng tên service ứng dụng là `shop` | Đổi `depends_on` của `web` sang `shop` (với `condition: service_healthy`) | `docker compose -f junior/docker-compose.yml config` và `docker compose -f junior/docker-compose.yml up -d --build` |
| 2 | Container `web` không khởi động được, Docker báo lỗi mount thư mục lên tệp tin (`not a directory` / `Are you trying to mount a directory onto a file?`) khi chạy `docker compose up` | Trong `junior/docker-compose.yml`, `web` mount `./nginx:/etc/nginx/conf.d/default.conf:ro` (mount cả thư mục `./nginx` vào đường dẫn file trong container) | Đổi thành `./nginx/default.conf:/etc/nginx/conf.d/default.conf:ro` | `docker compose -f junior/docker-compose.yml ps` (trạng thái `web` là `Up`) |
| 3 | Xem `docker compose -f junior/docker-compose.yml logs shop` thấy lỗi kết nối PostgreSQL: `FATAL: database "shoplite" does not exist` | Service `db` đặt `POSTGRES_DB: shop`, trong khi `shop` kết nối `DB_NAME: shoplite` | Đổi `POSTGRES_DB` ở `db` thành `shoplite` cho khớp với `DB_NAME` của `shop` | `docker compose -f junior/docker-compose.yml logs shop` và `curl -i http://localhost:8085/actuator/health` trả `db` là `UP` |
| 4 | Gọi `http://localhost:8085/api/products` trả lỗi `502 Bad Gateway`; log `web` báo `connect() failed (111: Connection refused) while connecting to upstream` tới `shop:8080` | `junior/nginx/default.conf` cấu hình `proxy_pass http://shop:8080;` trong khi `shop` chạy ở cổng `9090` (`SERVER_PORT: "9090"`) | Sửa `proxy_pass http://shop:9090;` trong `junior/nginx/default.conf` | `curl -i http://localhost:8085/api/products` trả HTTP `200`, `curl http://localhost:8085/actuator/health` trả `UP` |
| 5 | Khởi động lần đầu trên volume trống, `shop` báo lỗi `Connection refused` tới `db:5432` rồi phải khởi động lại; `db` và `shop` không có trạng thái `healthy` | Thiếu `healthcheck` cho `db` và `shop`, và `shop` chỉ dùng `depends_on: - db` (chờ container start chứ chưa chờ PostgreSQL sẵn sàng) | Thêm `healthcheck` (`pg_isready` cho `db`, `wget` `/actuator/health` cho `shop`), đặt `depends_on: db: condition: service_healthy` cho `shop`; bổ sung `restart: unless-stopped` và `mem_limit: 512m` cho `shop` | `docker compose -f junior/docker-compose.yml ps` thấy `db` và `shop` ở trạng thái `healthy`; `docker inspect --format '{{.RestartCount}}' <shop_container>` bằng `0` |

### Pipeline phát hành (release.yml): lỗi đã sửa

1. **Sai sự kiện kích hoạt (`on:`)**: Pipeline cũ dùng `release: types: [published]` nên không chạy khi push tag `phat-hanh-*`. Đã sửa thành `push: tags: ['phat-hanh-*']`.
2. **Thiếu quyền đẩy package lên GHCR**: `permissions` cũ chỉ có `contents: read`, gây lỗi `denied: permission_denied: write_package` khi push lên `ghcr.io`. Đã bổ sung `packages: write`.
3. **Lỗi bước chạy test và setup Java**: `actions/setup-java@v4` thiếu tham số `distribution: temurin` (và thêm `cache: gradle`); bước `Test` dùng `run: gradlew test` bị lỗi `gradlew: command not found` trên Linux, đã sửa thành `./gradlew test --no-daemon`.
4. **Không đẩy image (`push: false`) và có thể lỗi viết hoa tên owner**: Đã sửa `push: true`, chuyển `${GITHUB_REPOSITORY_OWNER,,}` thành chữ thường đúng chuẩn GHCR (`ghcr.io/<tk>/shoplite-shop:<tag>`).
5. **Nâng cao (4.3.4 c, d)**: Tách job `test` và cho job `image` phụ thuộc `needs: test` (chỉ build & đẩy image khi test xanh), gắn thêm tag `:latest`, và truyền `build-args: APP_VERSION=${{ github.ref_name }}` kết hợp `ARG APP_VERSION` / `ENV APP_VERSION` trong `app/Dockerfile` để `GET /api/version` trả đúng tên tag.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Phân tích nguyên nhân hệ thống `junior/` không lên và `502 Bad Gateway` khi gọi qua Nginx cổng `8085` | Chỉ ra 4 lỗi cấu hình (`depends_on: api`, mount thư mục `./nginx` vào file `default.conf`, lệch `POSTGRES_DB: shop` vs `DB_NAME: shoplite`, `proxy_pass http://shop:8080` sai cổng `9090`) và đề xuất thêm `healthcheck` + `condition: service_healthy` | **Giữ** toàn bộ phần sửa lỗi vì đúng với log thực tế và `SERVER_PORT=9090` của đề; **sửa** lệnh `pg_isready` dùng `$$POSTGRES_USER` và `$$POSTGRES_DB` để đọc đúng biến môi trường trong container, và kiểm chứng bằng `docker compose up -d --build` + `curl` cổng `8085` |
| 2 | Sửa lỗi `.github/workflows/release.yml` để build, test và đẩy image công khai lên GHCR theo tag `phat-hanh-*` kèm tag `latest` và `/api/version` đúng tên tag | Đề xuất sửa trigger `push.tags: phat-hanh-*`, thêm `packages: write`, `./gradlew test`, `push: true`, lowercase owner bằng bash `${GITHUB_REPOSITORY_OWNER,,}`, tách `needs: test`, gắn thêm tag `latest`, và dùng `ARG APP_VERSION` trong `app/Dockerfile` | **Giữ** cấu trúc 2 job (`test` -> `image`) và `build-args: APP_VERSION=${{ github.ref_name }}`; **kiểm tra kỹ** để `ENV APP_VERSION=${APP_VERSION}` không ảnh hưởng đến biến `APP_VERSION` truyền từ `.env` trong `docker-compose.yml` khi chạy runtime |
