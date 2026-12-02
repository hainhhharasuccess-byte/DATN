# PolyTrack DATN

Web app quản lý tiến độ Dự án tốt nghiệp (DATN) cho các nhóm sinh viên FPT Polytechnic.

- Sinh viên: xem việc cần làm hôm nay, nộp kết quả, check-in hằng ngày.
- Trưởng nhóm: gán vai trò theo kênh, tự sinh việc từ khung ASM, duyệt bài thành viên.
- Giảng viên: bảng điều khiển các nhóm, bản đồ tiến độ 10 tuần, cảnh báo trễ hạn, duyệt bài.

## Công nghệ

- Vite + React + TypeScript + Tailwind.
- Supabase (Postgres + RLS). Mọi thao tác ghi đi qua hàm RPC trong `supabase/migrations/002_functions.sql`.
- Chế độ demo: chạy cùng bộ SQL trong trình duyệt bằng PGlite, dữ liệu giả lập ở `src/demo/demo_seed.sql`.

## Chạy thử

```bash
npm install
npm run dev          # có .env.local thì dùng Supabase, không có thì chạy demo
npm run build:demo   # bản demo tĩnh trong dist/
```

## Nối Supabase

App dùng schema riêng `polytrack` (bảng, hàm) và `polytrack_private` (hàm phụ), nên chạy chung được với project Supabase khác mà không đụng `public`.

1. Mở SQL Editor, chạy lần lượt `supabase/migrations/001_schema.sql`, `002_functions.sql`, `003_seed_framework.sql`.
2. Project Settings → Data API → Exposed schemas: thêm `polytrack`.
3. Authentication → URL Configuration: thêm địa chỉ app vào Redirect URLs.
4. Tạo `.env.local` (không commit) theo mẫu `.env.example`, điền Project URL và publishable key.
5. Đăng nhập một lần bằng email giảng viên, rồi chạy `update polytrack.profiles set app_role = 'lecturer' where email = '...';`.

Tài khoản đăng nhập (auth.users) dùng chung với các app khác trong cùng project. Gói free chỉ gửi vài email đăng nhập mỗi giờ, nên cần cài SMTP riêng trước khi cho cả lớp dùng.

Không bao giờ đưa service_role key vào app hoặc repo.
