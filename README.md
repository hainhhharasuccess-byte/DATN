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

1. Tạo project trên Supabase.
2. Mở SQL Editor, chạy lần lượt `supabase/migrations/001_schema.sql`, `002_functions.sql`, `003_seed_framework.sql`.
3. Tạo `.env.local` (không commit) theo mẫu `.env.example`, điền Project URL và anon public key.
4. Đăng nhập một lần bằng email giảng viên, rồi đặt `profiles.app_role = 'lecturer'` cho tài khoản đó.

Không bao giờ đưa service_role key vào app hoặc repo.
