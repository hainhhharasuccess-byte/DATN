-- PolyTrack DATN · dữ liệu khung ASM (sinh từ DATN-khung-ASM-viec-mau.xlsx)
insert into polytrack.channel_roles (code, name, description, sort) values
  ('TN', 'Trưởng nhóm', 'Chốt đề tài, phân công, Plan 4 tháng, tổng hợp báo cáo, liên lạc GVHD, nộp ASM', 0),
  ('WEB', 'Kênh Website & SEO', 'UX/UI, audit SEO, từ khóa, nội dung web, web vệ tinh, GSC/GA', 1),
  ('FB', 'Kênh Fanpage & MXH', 'Tối ưu Fanpage, chatbot, tab cửa hàng, MXH bổ trợ', 2),
  ('SAN', 'Kênh Sàn TMĐT (Shopee)', 'Đăng đủ sản phẩm chuẩn SEO trên Shopee, tối ưu gian hàng, quy trình xử lý đơn', 3),
  ('TT', 'Kênh TikTok + TikTok Shop', 'Tối ưu kênh, tài khoản doanh nghiệp, video, livestream, TikTok Shop', 4)
on conflict (code) do update set name = excluded.name, description = excluded.description, sort = excluded.sort;

do $seed$
declare fw bigint;
begin
  insert into polytrack.frameworks (name, description, total_weeks)
  values ('DATN Digital Marketing / E-commerce', 'Timeline 10 tuần, 3 mốc chốt ASM (tuần 2, 4, 8), bảo vệ tuần 9–10', 10)
  returning id into fw;

  insert into polytrack.phases (framework_id, code, name, start_week, end_week, gate_week, weight, deliverable, gate) values
    (fw, 'GD1', 'GĐ1 · Định hướng và Chương I', 1, 1, 2, '10%', 'Mục lục DATN + Chương I (lý thuyết, giới thiệu, logo + bộ nhận diện, lý do chọn đề tài)', 'Review Chương I, chốt điểm ASM GĐ1'),
    (fw, 'GD2', 'GĐ2 · Thị trường, khách hàng, đối thủ (Chương II) + dựng kênh', 2, 3, 4, '10%', 'Chương II (2.1 → 2.9) + các kênh chính đã tối ưu + Plan Content', 'Review Chương II tổng, chốt điểm ASM GĐ2'),
    (fw, 'GD3', 'GĐ3 · Kế hoạch và triển khai (Chương III)', 4, 7, 8, '15%', 'Chương III: Kế hoạch 1 năm + 4 tháng, tạo lập/tối ưu kênh, quảng bá tự nhiên + trả phí, đo lường đánh giá, đề xuất giải pháp', 'Review Chương III tổng, chốt điểm ASM GĐ3'),
    (fw, 'GD4', 'GĐ4 · Hoàn thiện và bảo vệ', 8, 10, 10, '', 'ASM bản hoàn thiện + slide; bảo vệ vấn đáp (tuần 9) và thuyết trình (tuần 10) offline tại trường', 'Bộ môn review điều kiện ra bảo vệ; bảo vệ');
  insert into polytrack.week_agendas (framework_id, week, agenda, gate_note) values
    (fw, 1, '- Giới thiệu làm quen
- Chốt thời gian gặp mặt từng nhóm + cơ cấu điểm
- Khung dự án chung + chia sẻ DA mẫu
- Định hướng lựa chọn SPDV & tên đề tài phổ biến
- Review tình trạng dự án các nhóm', ''),
    (fw, 2, '- Review Chương I
- Review bảng khảo sát
- Hướng dẫn Chương II (2.1 - 2.6)
- Xem lại bảng phân chia công việc, các kênh dự kiến
- Định hướng triển khai dự án', 'Chốt điểm ASM GĐ1 (10%)'),
    (fw, 3, '- Review Chương II (2.1 - 2.6)
- Hướng dẫn Chương II: đối thủ, thực trạng DN (4P, SWOT)
- Kiểm tra UX/UI, audit SEO
- Kiểm tra FB chatbot + tab cửa hàng
- Yêu cầu share quyền quản trị (web, page, GSC, GA)', ''),
    (fw, 4, '- Review Chương II (tổng)
- Hướng dẫn Chương III (Marketing Plan)
- Check tối ưu website, Fanpage, MXH sau feedback + quyền quản trị
- Check Plan Content, lịch biên tập', 'Chốt điểm ASM GĐ2 (10%)'),
    (fw, 5, 'Gặp offline:
- Review Kế hoạch Chương III (1 năm + 4 tháng), yêu cầu in Plan
- Kiểm tra các kênh, yêu cầu tối ưu Ads
- Điều chỉnh cách triển khai MKT trên các kênh
- Check Plan Content & thông điệp truyền thông', ''),
    (fw, 6, '- Review Chương III: tạo lập, tối ưu kênh, nội dung, quảng bá tự nhiên
- Kiểm tra kết quả QC lần 1
- Kiểm tra content theo KPIs và lịch biên tập
- Yêu cầu tối ưu và Ads đợt 2
- Kiểm tra kênh vệ tinh', ''),
    (fw, 7, '- Kiểm tra kết quả QC lần 2 (so với KPIs)
- Hướng dẫn đo lường, đánh giá kết quả chỉ số các kênh', ''),
    (fw, 8, '- Review Chương III (tổng)
- Review tất cả các kênh
- Chữa slide
- Hướng dẫn ôn tập vấn đáp', 'Chốt điểm ASM GĐ3 (15%)'),
    (fw, 9, 'Bảo vệ tốt nghiệp (vấn đáp), offline tại trường', ''),
    (fw, 10, 'Bảo vệ tốt nghiệp (thuyết trình, câu hỏi, phản biện), offline tại trường', '');
  insert into polytrack.task_templates (framework_id, code, week, phase_code, kind, role_code, title, start_day, due_day, output_hint, reviewer, guide, source) values
    (fw, 'V01', 1, 'GD1', 'write', 'TN', 'Mục lục DATN (khung)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Lập mục lục theo khung chuẩn, gán tên người phụ trách từng mục', 'ASM mẫu · mục 0.1 · Lập mục lục theo khung chuẩn, gán tên người phụ trách từng mục'),
    (fw, 'V02', 1, 'GD1', 'write', 'NHOM', 'Viết mục 1.1.1: Cơ sở lý luận về kinh doanh trực tuyến', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Khái niệm, phân loại, đặc điểm/lợi ích, so sánh với kinh doanh truyền thống (có bảng so sánh); trích nguồn', 'ASM mẫu · mục 1.1.1 · Khái niệm, phân loại, đặc điểm/lợi ích, so sánh với kinh doanh truyền thống (có bảng so sánh); trích nguồn'),
    (fw, 'V03', 1, 'GD1', 'write', 'NHOM', 'Viết mục 1.1.2: Cơ sở lý luận về bán lẻ trực tuyến', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Khái niệm, các kênh bán lẻ trực tuyến, đặc điểm, vai trò; bảng so sánh bán lẻ trực tuyến và truyền thống', 'ASM mẫu · mục 1.1.2 · Khái niệm, các kênh bán lẻ trực tuyến, đặc điểm, vai trò; bảng so sánh bán lẻ trực tuyến và truyền thống'),
    (fw, 'V04', 1, 'GD1', 'write', 'NHOM', 'Viết mục 1.1.3: Lý luận về kênh phân phối', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Khái niệm, vai trò, chức năng, các loại, cấu trúc kênh (có sơ đồ), quản trị kênh', 'ASM mẫu · mục 1.1.3 · Khái niệm, vai trò, chức năng, các loại, cấu trúc kênh (có sơ đồ), quản trị kênh'),
    (fw, 'V05', 1, 'GD1', 'write', 'NHOM', 'Viết mục 1.1.4: Phát triển thương hiệu của doanh nghiệp kinh doanh trực tuyến', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Khái niệm, đặc điểm, nội dung, quy trình phát triển thương hiệu (có sơ đồ quy trình)', 'ASM mẫu · mục 1.1.4 · Khái niệm, đặc điểm, nội dung, quy trình phát triển thương hiệu (có sơ đồ quy trình)'),
    (fw, 'V06', 1, 'GD1', 'write', 'TN', 'Viết mục 1.2.1: Tổng quan dự án: ý tưởng, tầm nhìn, sứ mệnh', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Tên thương hiệu, ý tưởng, tầm nhìn sứ mệnh, giá trị cốt lõi', 'ASM mẫu · mục 1.2.1 · Tên thương hiệu, ý tưởng, tầm nhìn sứ mệnh, giá trị cốt lõi'),
    (fw, 'V07', 1, 'GD1', 'write', 'NHOM', 'Viết mục 1.2.2: Nhận diện và định vị thương hiệu: logo + bộ nhận diện', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Logo, màu, font, ý nghĩa; câu định vị', 'ASM mẫu · mục 1.2.2 · Logo, màu, font, ý nghĩa; câu định vị'),
    (fw, 'V08', 1, 'GD1', 'write', 'NHOM', 'Viết mục 1.2.3: Lĩnh vực, hình thức và sản phẩm kinh doanh', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Danh mục sản phẩm, giá dự kiến, hình thức kinh doanh', 'ASM mẫu · mục 1.2.3 · Danh mục sản phẩm, giá dự kiến, hình thức kinh doanh'),
    (fw, 'V09', 1, 'GD1', 'write', 'TN', 'Viết mục 1.2.4: Danh sách kênh triển khai', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Bảng kênh + link + người phụ trách từng kênh', 'ASM mẫu · mục 1.2.4 · Bảng kênh + link + người phụ trách từng kênh'),
    (fw, 'V10', 1, 'GD1', 'write', 'NHOM', 'Viết mục 1.3.1: Tiềm năng của thị trường thương mại điện tử', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Số liệu thị trường TMĐT Việt Nam có nguồn, năm gần nhất', 'ASM mẫu · mục 1.3.1 · Số liệu thị trường TMĐT Việt Nam có nguồn, năm gần nhất'),
    (fw, 'V11', 1, 'GD1', 'write', 'NHOM', 'Viết mục 1.3.2: Tiềm năng của sản phẩm và ngành hàng', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Quy mô, xu hướng ngành hàng, có nguồn', 'ASM mẫu · mục 1.3.2 · Quy mô, xu hướng ngành hàng, có nguồn'),
    (fw, 'V12', 1, 'GD1', 'write', 'TN', 'Viết mục 1.3.3: Nguồn lực của nhóm', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Nhân sự, kỹ năng, vốn, nguồn hàng', 'ASM mẫu · mục 1.3.3 · Nhân sự, kỹ năng, vốn, nguồn hàng'),
    (fw, 'V13', 1, 'GD1', 'home', 'TN', 'Chốt TÊN ĐỀ TÀI chính xác theo đúng yêu cầu, gửi GVHD', 1, 2, 'Text: tên đề tài', 'lecturer', '', 'Tuần 1 · Nhiệm vụ về nhà'),
    (fw, 'V14', 1, 'GD1', 'home', 'TN', 'Bảng phân chia công việc theo kênh triển khai (theo điểm mạnh, điểm yếu; mỗi thành viên phụ trách 1 kênh chính)', 1, 4, 'Link Google Sheet', 'lecturer', '', 'Tuần 1 · Nhiệm vụ về nhà'),
    (fw, 'V15', 1, 'GD1', 'home', 'NHOM', 'Lập bảng khảo sát khách hàng', 1, 6, 'Link Google Form', 'lecturer', '', 'Tuần 1 · Nhiệm vụ về nhà'),
    (fw, 'V17', 2, 'GD2', 'write', 'FB', 'Viết mục 2.1: Khảo sát trên Social Listening (Buzzsumo, Brand24…)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Ảnh chụp công cụ + nhận xét: chủ đề, lượng thảo luận, cảm xúc', 'ASM mẫu · mục 2.1 · Ảnh chụp công cụ + nhận xét: chủ đề, lượng thảo luận, cảm xúc'),
    (fw, 'V18', 2, 'GD2', 'write', 'WEB', 'Viết mục 2.2: Khảo sát trên công cụ tìm kiếm (Google Trends, SEMrush / volume từ khóa)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Xu hướng tìm kiếm theo mùa, volume từ khóa chính', 'ASM mẫu · mục 2.2 · Xu hướng tìm kiếm theo mùa, volume từ khóa chính'),
    (fw, 'V19', 2, 'GD2', 'write', 'SAN', 'Viết mục 2.3.1: Khảo sát Shopee', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Gian hàng top, giá, lượt bán, đánh giá của ngành hàng', 'ASM mẫu · mục 2.3.1 · Gian hàng top, giá, lượt bán, đánh giá của ngành hàng'),
    (fw, 'V20', 2, 'GD2', 'write', 'TT', 'Viết mục 2.3.2: Khảo sát TikTok / TikTok Shop', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Video và shop nổi bật trong ngành hàng, giá, lượt bán', 'ASM mẫu · mục 2.3.2 · Video và shop nổi bật trong ngành hàng, giá, lượt bán'),
    (fw, 'V21', 2, 'GD2', 'write', 'NHOM', 'Viết mục 2.4.1: Thiết kế và tiến hành khảo sát', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Mục tiêu, bảng hỏi, cách phát, số mẫu', 'ASM mẫu · mục 2.4.1 · Mục tiêu, bảng hỏi, cách phát, số mẫu'),
    (fw, 'V22', 2, 'GD2', 'write', 'TN', 'Viết mục 2.5.1: Mô hình kinh doanh Canvas', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '9 ô Business Model Canvas', 'ASM mẫu · mục 2.5.1 · 9 ô Business Model Canvas'),
    (fw, 'V23', 2, 'GD2', 'write', 'SAN', 'Viết mục 2.5.2: Quy trình vận hành và xử lý đơn hàng', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Sơ đồ từ khi nhận đơn đến giao hàng, đổi trả', 'ASM mẫu · mục 2.5.2 · Sơ đồ từ khi nhận đơn đến giao hàng, đổi trả'),
    (fw, 'V24', 2, 'GD2', 'write', 'NHOM', 'Viết mục 2.6.1: Phân đoạn thị trường mục tiêu (STP)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Tiêu chí phân đoạn, chọn phân khúc', 'ASM mẫu · mục 2.6.1 · Tiêu chí phân đoạn, chọn phân khúc'),
    (fw, 'V25', 2, 'GD2', 'write', 'NHOM', 'Viết mục 2.6.2: Chân dung khách hàng mục tiêu theo 5W1H', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Who, What, Where, Why (USP), When, How', 'ASM mẫu · mục 2.6.2 · Who, What, Where, Why (USP), When, How'),
    (fw, 'V26', 2, 'GD2', 'write', 'NHOM', 'Viết mục 2.6.3: Hành trình khách hàng (Customer Journey / 5A)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Các điểm chạm theo từng bước', 'ASM mẫu · mục 2.6.3 · Các điểm chạm theo từng bước'),
    (fw, 'V27', 2, 'GD2', 'home', 'TN', 'Plan chi tiết chia công việc 4 tháng (thời gian, nhân sự, nhiệm vụ, deadline) dựa trên plan GVHD tab 7, 8, 9', 1, 6, 'Link file Plan', 'lecturer', '', 'Tuần 2 · Nhiệm vụ về nhà'),
    (fw, 'V28', 2, 'GD2', 'home', 'WEB', 'Website: tối ưu UX/UI, audit web chuẩn SEO', 1, 6, 'Link website + file audit', 'leader', '', 'Tuần 2 · Nhiệm vụ về nhà'),
    (fw, 'V29', 2, 'GD2', 'home', 'FB', 'Fanpage: tối ưu kênh, cài đặt chatbot, tab cửa hàng', 1, 6, 'Link Fanpage + ảnh chụp chatbot', 'leader', '', 'Tuần 2 · Nhiệm vụ về nhà'),
    (fw, 'V30', 2, 'GD2', 'home', 'SAN', 'Sàn TMĐT: đăng đủ sản phẩm chuẩn SEO (trong 07 ngày đầu phải đăng đủ hết sản phẩm)', 1, 7, 'Link gian hàng', 'leader', '', 'Tuần 2 · Nhiệm vụ về nhà'),
    (fw, 'V31', 2, 'GD2', 'home', 'TT', 'TikTok: tối ưu kênh, chuyển sang tài khoản doanh nghiệp', 1, 6, 'Link kênh TikTok', 'leader', '', 'Tuần 2 · Nhiệm vụ về nhà'),
    (fw, 'V32', 2, 'GD2', 'home', 'ALL', 'Brainstorm Kế hoạch 1 năm và 4 tháng cho kênh mình, điền dần vào file Plan', 1, 6, 'Link file Plan', 'leader', '', 'Tuần 2 · Nhiệm vụ về nhà'),
    (fw, 'V33', 3, 'GD2', 'write', 'NHOM', 'Viết mục 2.4.2: Kết quả và phân tích khảo sát', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Biểu đồ từng câu hỏi quan trọng + kết luận', 'ASM mẫu · mục 2.4.2 · Biểu đồ từng câu hỏi quan trọng + kết luận'),
    (fw, 'V34', 3, 'GD2', 'write', 'TN', 'Viết mục 2.7.1: Tiêu chí lựa chọn đối thủ, định vị thị trường (bản đồ định vị)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Chọn 2–3 đối thủ, bản đồ định vị 2 trục', 'ASM mẫu · mục 2.7.1 · Chọn 2–3 đối thủ, bản đồ định vị 2 trục'),
    (fw, 'V35', 3, 'GD2', 'write', 'NHOM', 'Viết mục 2.7.2: Phân tích tổng quan đối thủ', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Bảng so sánh sản phẩm, giá, kênh, điểm mạnh/yếu', 'ASM mẫu · mục 2.7.2 · Bảng so sánh sản phẩm, giá, kênh, điểm mạnh/yếu'),
    (fw, 'V36', 3, 'GD2', 'write', 'WEB', 'Viết mục 2.7.3: Phân tích website đối thủ', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Giao diện, SEO, traffic (công cụ), từ khóa', 'ASM mẫu · mục 2.7.3 · Giao diện, SEO, traffic (công cụ), từ khóa'),
    (fw, 'V37', 3, 'GD2', 'write', 'FB', 'Viết mục 2.7.4: Phân tích Fanpage / Social của đối thủ', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Tần suất đăng, định dạng, tương tác', 'ASM mẫu · mục 2.7.4 · Tần suất đăng, định dạng, tương tác'),
    (fw, 'V38', 3, 'GD2', 'write', 'TT', 'Viết mục 2.7.5: Phân tích TikTok / TikTok Shop của đối thủ', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Nội dung, lượt xem, livestream, shop', 'ASM mẫu · mục 2.7.5 · Nội dung, lượt xem, livestream, shop'),
    (fw, 'V39', 3, 'GD2', 'write', 'SAN', 'Viết mục 2.7.6: Phân tích gian hàng sàn TMĐT của đối thủ', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Gian hàng, giá, khuyến mãi, đánh giá', 'ASM mẫu · mục 2.7.6 · Gian hàng, giá, khuyến mãi, đánh giá'),
    (fw, 'V40', 3, 'GD2', 'write', 'TN', 'Viết mục 2.8: Chiến lược SWOT (+ ma trận TOWS, chiến lược ưu tiên)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'SWOT; Mẫu 2 có thêm TOWS và chiến lược ưu tiên', 'ASM mẫu · mục 2.8 · SWOT; Mẫu 2 có thêm TOWS và chiến lược ưu tiên'),
    (fw, 'V41', 3, 'GD2', 'write', 'NHOM', 'Viết mục 2.9.1: Sản phẩm (Product)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 2.9.1'),
    (fw, 'V42', 3, 'GD2', 'write', 'NHOM', 'Viết mục 2.9.2: Giá (Price)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 2.9.2'),
    (fw, 'V43', 3, 'GD2', 'write', 'SAN', 'Viết mục 2.9.3: Phân phối (Place)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 2.9.3'),
    (fw, 'V44', 3, 'GD2', 'write', 'FB', 'Viết mục 2.9.4: Xúc tiến (Promotion)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 2.9.4'),
    (fw, 'V45', 3, 'GD2', 'home', 'WEB', 'Tối ưu website và nội dung các trang cơ bản theo feedback GVHD', 1, 6, 'Link website', 'leader', '', 'Tuần 3 · Nhiệm vụ về nhà'),
    (fw, 'V46', 3, 'GD2', 'home', 'FB', 'Tối ưu Fanpage và các MXH theo feedback GVHD', 1, 6, 'Link Fanpage', 'leader', '', 'Tuần 3 · Nhiệm vụ về nhà'),
    (fw, 'V47', 3, 'GD2', 'home', 'TN', 'Chia sẻ quyền quản trị các kênh cho cả nhóm (web, page, GSC, GA)', 1, 3, 'Ảnh chụp phân quyền', 'lecturer', '', 'Tuần 3 · Nhiệm vụ về nhà'),
    (fw, 'V48', 3, 'GD2', 'home', 'WEB', 'Nghiên cứu từ khóa cho website và nội dung', 1, 5, 'Link Google Sheet', 'leader', '', 'Tuần 3 · Nhiệm vụ về nhà'),
    (fw, 'V49', 3, 'GD2', 'home', 'ALL', 'Lập Plan Content (lịch biên tập) cho kênh mình phụ trách', 1, 6, 'Link Plan Content', 'lecturer', '', 'Tuần 3 · Nhiệm vụ về nhà'),
    (fw, 'V50', 4, 'GD3', 'write', 'TN', 'Viết mục 3.1.1: Lưu đồ tổ chức 1 năm', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Sơ đồ các giai đoạn trong năm', 'ASM mẫu · mục 3.1.1 · Sơ đồ các giai đoạn trong năm'),
    (fw, 'V51', 4, 'GD3', 'write', 'TN', 'Viết mục 3.1.2: Mục đích, mục tiêu SMART và KPIs năm đầu', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.1.2'),
    (fw, 'V52', 4, 'GD3', 'write', 'NHOM', 'Viết mục 3.1.3: Kế hoạch chi tiết từng giai đoạn trong năm', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.1.3'),
    (fw, 'V53', 4, 'GD3', 'write', 'ALL', 'Viết mục 3.1.4: Biểu đồ doanh thu kỳ vọng theo kênh + tổng (năm)', 1, 6, 'Link Google Docs (đúng mục), phần kênh mình', 'leader', 'Mỗi người đưa số kênh mình, TN ghép biểu đồ tổng', 'ASM mẫu · mục 3.1.4 · Mỗi người đưa số kênh mình, TN ghép biểu đồ tổng'),
    (fw, 'V54', 4, 'GD3', 'write', 'ALL', 'Viết mục 3.1.5: Biểu đồ ngân sách theo kênh + tổng (năm)', 1, 6, 'Link Google Docs (đúng mục), phần kênh mình', 'leader', 'Như trên', 'ASM mẫu · mục 3.1.5 · Như trên'),
    (fw, 'V55', 4, 'GD3', 'write', 'TN', 'Viết mục 3.2.1: Lưu đồ tổ chức 4 tháng', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.2.1'),
    (fw, 'V56', 4, 'GD3', 'write', 'ALL', 'Viết mục 3.2.2: Mục tiêu và KPIs cho từng kênh (4R, SMART, bảng KPI)', 1, 6, 'Link Google Docs (đúng mục), phần kênh mình', 'leader', 'KPI kênh mình phụ trách', 'ASM mẫu · mục 3.2.2 · KPI kênh mình phụ trách'),
    (fw, 'V57', 4, 'GD3', 'write', 'ALL', 'Viết mục 3.2.3: Biểu đồ doanh thu kỳ vọng 4 tháng theo kênh + tổng', 1, 6, 'Link Google Docs (đúng mục), phần kênh mình', 'leader', '', 'ASM mẫu · mục 3.2.3'),
    (fw, 'V58', 4, 'GD3', 'write', 'ALL', 'Viết mục 3.2.4: Biểu đồ ngân sách 4 tháng theo kênh + tổng', 1, 6, 'Link Google Docs (đúng mục), phần kênh mình', 'leader', '', 'ASM mẫu · mục 3.2.4'),
    (fw, 'V59', 4, 'GD3', 'write', 'TN', 'Viết mục 3.2.5: Campaign roadmap giai đoạn 1', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.2.5'),
    (fw, 'V60', 4, 'GD3', 'write', 'NHOM', 'Viết mục 3.2.6: Kế hoạch hành động, chương trình ưu đãi ngắn hạn', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.2.6'),
    (fw, 'V61', 4, 'GD3', 'write', 'ALL', 'Viết mục 3.2.7: Trụ cột nội dung và lịch biên tập', 1, 6, 'Link Google Docs (đúng mục), phần kênh mình', 'leader', 'Lịch biên tập kênh mình', 'ASM mẫu · mục 3.2.7 · Lịch biên tập kênh mình'),
    (fw, 'V62', 4, 'GD3', 'home', 'TN', 'Hoàn thiện file Hoạch định từ tab số 6 trở về sau (khuyến khích làm full)', 1, 6, 'Link file Hoạch định', 'lecturer', '', 'Tuần 4 · Nhiệm vụ về nhà'),
    (fw, 'V63', 4, 'GD3', 'home', 'TN', 'In bản Plan mang đến buổi gặp offline tuần 5', 5, 7, 'Chỉ tick', 'none', '', 'Tuần 5 · Nội dung gặp mặt (yêu cầu in Plan)'),
    (fw, 'V64', 4, 'GD3', 'home', 'WEB', 'Xây dựng web vệ tinh', 1, 6, 'Link web vệ tinh', 'leader', '', 'Tuần 4 · Nhiệm vụ về nhà'),
    (fw, 'V65', 4, 'GD3', 'home', 'FB', 'Xây dựng MXH bổ trợ', 1, 6, 'Link các kênh', 'leader', '', 'Tuần 4 · Nhiệm vụ về nhà'),
    (fw, 'V66', 4, 'GD3', 'home', 'ALL', 'Sửa Plan Content theo feedback GVHD và bắt đầu đăng nội dung trên kênh mình', 1, 6, 'Link bài đăng', 'leader', '', 'Tuần 4 · Nhiệm vụ về nhà'),
    (fw, 'V67', 4, 'GD3', 'home', 'ALL', 'Chương trình xúc tiến 1 + quảng bá không mất phí 1 (seeding lần 1)', 2, 7, 'Link bài seeding', 'leader', '', 'Tuần 4 · Nhiệm vụ về nhà'),
    (fw, 'V68', 5, 'GD3', 'write', 'WEB', 'Viết mục 3.3.1: Website: tạo lập website', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Ảnh chụp các trang, cấu trúc menu', 'ASM mẫu · mục 3.3.1 · Ảnh chụp các trang, cấu trúc menu'),
    (fw, 'V69', 5, 'GD3', 'write', 'WEB', 'Viết mục 3.3.2: Website: tối ưu SEO (on-page, từ khóa, GSC)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.3.2'),
    (fw, 'V70', 5, 'GD3', 'write', 'FB', 'Viết mục 3.4.1: Facebook: tạo lập và tối ưu Fanpage', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.4.1'),
    (fw, 'V71', 5, 'GD3', 'write', 'FB', 'Viết mục 3.4.2: Facebook: demo triển khai các định dạng nội dung', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.4.2'),
    (fw, 'V72', 5, 'GD3', 'write', 'FB', 'Viết mục 3.4.3: Facebook: quảng bá tự nhiên (seeding, group)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.4.3'),
    (fw, 'V73', 5, 'GD3', 'write', 'TT', 'Viết mục 3.5.1: TikTok: tạo lập và tối ưu kênh', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.5.1'),
    (fw, 'V74', 5, 'GD3', 'write', 'TT', 'Viết mục 3.5.2: TikTok: demo triển khai nội dung', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.5.2'),
    (fw, 'V75', 5, 'GD3', 'write', 'TT', 'Viết mục 3.5.3: TikTok: quảng bá tự nhiên', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.5.3'),
    (fw, 'V76', 5, 'GD3', 'write', 'TT', 'Viết mục 3.6.1: TikTok Shop: tạo lập và tối ưu gian hàng', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.6.1'),
    (fw, 'V77', 5, 'GD3', 'write', 'TT', 'Viết mục 3.6.2: TikTok Shop: nội dung, livestream, quảng bá tự nhiên', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Mẫu 3 có tổng kết các phiên livestream', 'ASM mẫu · mục 3.6.2 · Mẫu 3 có tổng kết các phiên livestream'),
    (fw, 'V78', 5, 'GD3', 'write', 'SAN', 'Viết mục 3.7.1: Shopee: tạo lập và tối ưu gian hàng', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.7.1'),
    (fw, 'V79', 5, 'GD3', 'write', 'SAN', 'Viết mục 3.7.2: Shopee: nội dung và tối ưu traffic (quảng bá tự nhiên)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.7.2'),
    (fw, 'V80', 5, 'GD3', 'home', 'NHOM', 'Chỉnh sửa và hoàn thiện Kế hoạch 1 năm + 4 tháng theo feedback', 1, 5, 'Link Google Docs', 'lecturer', '', 'Tuần 5 · Nhiệm vụ về nhà'),
    (fw, 'V81', 5, 'GD3', 'home', 'ALL', 'Đăng nội dung trên kênh mình (tiếp)', 1, 7, 'Link bài đăng', 'leader', '', 'Tuần 5 · Nhiệm vụ về nhà'),
    (fw, 'V82', 5, 'GD3', 'home', 'WEB', 'Tối ưu các kênh vệ tinh (tiếp)', 1, 6, 'Link', 'leader', '', 'Tuần 5 · Nhiệm vụ về nhà'),
    (fw, 'V83', 5, 'GD3', 'home', 'ALL', 'Quảng bá không mất phí (seeding lần 2)', 1, 5, 'Link bài seeding', 'leader', '', 'Tuần 5 · Nhiệm vụ về nhà'),
    (fw, 'V84', 5, 'GD3', 'home', 'ALL', 'Quảng bá trả phí đợt 1 trên kênh mình', 2, 7, 'Ảnh chụp trình quản lý QC', 'leader', '', 'Tuần 5 · Nhiệm vụ về nhà'),
    (fw, 'V85', 5, 'GD3', 'home', 'ALL', 'Gửi chỉ số và doanh thu kênh mình (đợt 1) cho Trưởng nhóm', 5, 5, 'Link sheet chỉ số', 'leader', '', 'Tuần 5 · Nhiệm vụ về nhà (Báo cáo kết quả đợt 1)'),
    (fw, 'V86', 5, 'GD3', 'home', 'TN', 'Báo cáo kết quả đợt 1: chỉ số và doanh thu các kênh', 6, 6, 'Link báo cáo', 'lecturer', '', 'Tuần 5 · Nhiệm vụ về nhà'),
    (fw, 'V87', 6, 'GD3', 'write', 'WEB', 'Viết mục 3.3.3: Website: PPC / Google Ads', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Chỉ khi nhóm chạy Google Ads', 'ASM mẫu · mục 3.3.3 · Chỉ khi nhóm chạy Google Ads'),
    (fw, 'V88', 6, 'GD3', 'write', 'FB', 'Viết mục 3.4.4: Facebook: quảng bá trả phí (Facebook Ads)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Các bước tạo chiến dịch + kết quả', 'ASM mẫu · mục 3.4.4 · Các bước tạo chiến dịch + kết quả'),
    (fw, 'V89', 6, 'GD3', 'write', 'TT', 'Viết mục 3.5.4: TikTok: quảng bá trả phí (TikTok Ads)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.5.4'),
    (fw, 'V90', 6, 'GD3', 'write', 'TT', 'Viết mục 3.6.3: TikTok Shop: quảng bá trả phí', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.6.3'),
    (fw, 'V91', 6, 'GD3', 'write', 'SAN', 'Viết mục 3.7.3: Shopee: tối ưu chuyển đổi, Shopee Ads', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.7.3'),
    (fw, 'V92', 6, 'GD3', 'home', 'ALL', 'Push chỉ số và doanh thu kênh mình theo Plan', 1, 7, 'Link sheet chỉ số', 'leader', '', 'Tuần 6 · Nhiệm vụ về nhà'),
    (fw, 'V93', 6, 'GD3', 'home', 'ALL', 'Đăng nội dung + quảng bá trả phí lần 2/3/4 trên kênh mình', 1, 7, 'Link bài + ảnh QC', 'leader', '', 'Tuần 6 · Nhiệm vụ về nhà'),
    (fw, 'V94', 6, 'GD3', 'home', 'ALL', 'Lập báo cáo QC và tối ưu QC kênh mình', 3, 6, 'Link báo cáo QC', 'leader', '', 'Tuần 6 · Nhiệm vụ về nhà'),
    (fw, 'V95', 6, 'GD3', 'home', 'TN', 'Check KPIs toàn nhóm so với Plan', 5, 6, 'Link sheet KPI', 'lecturer', '', 'Tuần 6 · Nhiệm vụ về nhà'),
    (fw, 'V96', 6, 'GD3', 'home', 'NHOM', 'Làm slide dự án phần Chương II', 1, 6, 'Link slide', 'leader', '', 'Tuần 6 · Nhiệm vụ về nhà'),
    (fw, 'V97', 7, 'GD3', 'write', 'TN', 'Viết mục 3.8: Đồng bộ chiến dịch trên các kênh (hình ảnh, nội dung, ads)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Chỉ có ở Mẫu 2', 'ASM mẫu · mục 3.8 · Chỉ có ở Mẫu 2'),
    (fw, 'V98', 7, 'GD3', 'write', 'ALL', 'Viết mục 3.9: Đo lường và đánh giá từng kênh', 1, 6, 'Link Google Docs (đúng mục), phần kênh mình', 'leader', 'Mỗi người đo kênh mình: chỉ số, ảnh chụp công cụ, so với KPI', 'ASM mẫu · mục 3.9 · Mỗi người đo kênh mình: chỉ số, ảnh chụp công cụ, so với KPI'),
    (fw, 'V99', 7, 'GD3', 'write', 'TN', 'Viết mục 3.10: KPI kênh và đơn hàng giai đoạn 1', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Bảng KPI kế hoạch so với thực tế', 'ASM mẫu · mục 3.10 · Bảng KPI kế hoạch so với thực tế'),
    (fw, 'V100', 7, 'GD3', 'write', 'NHOM', 'Viết mục 3.11: Ưu điểm, nhược điểm và giải pháp khắc phục (QUAN TRỌNG)', 1, 6, 'Link Google Docs (đúng mục)', 'leader', '', 'ASM mẫu · mục 3.11'),
    (fw, 'V101', 7, 'GD3', 'write', 'ALL', 'Viết mục 3.12: Bảng giải thích và đề xuất cải thiện chỉ số trên các kênh', 1, 6, 'Link Google Docs (đúng mục), phần kênh mình', 'leader', 'Mỗi người viết cho kênh mình', 'ASM mẫu · mục 3.12 · Mỗi người viết cho kênh mình'),
    (fw, 'V102', 7, 'GD3', 'home', 'ALL', 'Push chỉ số và doanh thu kênh mình theo Plan', 1, 7, 'Link sheet chỉ số', 'leader', '', 'Tuần 7 · Nhiệm vụ về nhà'),
    (fw, 'V103', 7, 'GD3', 'home', 'ALL', 'Rà soát lại kênh mình phụ trách', 4, 6, 'Chỉ tick + ghi chú', 'leader', '', 'Tuần 7 · Nhiệm vụ về nhà'),
    (fw, 'V104', 7, 'GD3', 'home', 'TN', 'Hoàn thiện dự án (ASM) bản đầy đủ', 3, 6, 'Link Google Docs', 'lecturer', '', 'Tuần 7 · Nhiệm vụ về nhà'),
    (fw, 'V105', 7, 'GD3', 'home', 'NHOM', 'Làm slide dự án phần Chương III', 1, 6, 'Link slide', 'leader', '', 'Tuần 7 · Nhiệm vụ về nhà'),
    (fw, 'V106', 8, 'GD4', 'write', 'TN', 'Lời cảm ơn, lời cam đoan, danh mục hình ảnh, danh mục bảng biểu', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Cập nhật mục lục tự động và danh mục hình/bảng sau khi chốt nội dung', 'ASM mẫu · mục 0.2 · Cập nhật mục lục tự động và danh mục hình/bảng sau khi chốt nội dung'),
    (fw, 'V107', 8, 'GD4', 'write', 'TN', 'Đánh giá hoạt động thành viên', 1, 6, 'Link Google Docs (đúng mục)', 'leader', 'Bảng: họ tên – MSSV, mục phụ trách, nhận xét của nhóm trưởng, % đóng góp', 'ASM mẫu · mục TV · Bảng: họ tên – MSSV, mục phụ trách, nhận xét của nhóm trưởng, % đóng góp'),
    (fw, 'V108', 8, 'GD4', 'home', 'NHOM', 'Sửa slide dự án theo feedback của GV', 1, 5, 'Link slide', 'lecturer', '', 'Tuần 8 · Nhiệm vụ về nhà'),
    (fw, 'V109', 8, 'GD4', 'home', 'ALL', 'Tập luyện thuyết trình', 2, 7, 'Chỉ tick', 'none', '', 'Tuần 8 · Nhiệm vụ về nhà'),
    (fw, 'V110', 8, 'GD4', 'home', 'ALL', 'Ôn tập vấn đáp', 2, 7, 'Chỉ tick', 'none', '', 'Tuần 8 · Nhiệm vụ về nhà'),
    (fw, 'V111-T8', 8, 'GD4', 'home', 'ALL', 'Cập nhật chỉ số kênh mình theo ngày để backup kết quả (QUAN TRỌNG) (tuần 8)', 1, 7, 'Link sheet chỉ số', 'none', 'Cập nhật mỗi ngày trong tuần', 'Tuần 8, 9 · Checklist ASM'),
    (fw, 'V111-T9', 9, 'GD4', 'home', 'ALL', 'Cập nhật chỉ số kênh mình theo ngày để backup kết quả (QUAN TRỌNG) (tuần 9)', 1, 7, 'Link sheet chỉ số', 'none', 'Cập nhật mỗi ngày trong tuần', 'Tuần 8, 9 · Checklist ASM'),
    (fw, 'V111-T10', 10, 'GD4', 'home', 'ALL', 'Cập nhật chỉ số kênh mình theo ngày để backup kết quả (QUAN TRỌNG) (tuần 10)', 1, 7, 'Link sheet chỉ số', 'none', 'Cập nhật mỗi ngày trong tuần', 'Tuần 8, 9 · Checklist ASM'),
    (fw, 'V112', 9, 'GD4', 'home', 'TN', 'Nộp ASM bản hoàn thiện để bộ môn review điều kiện ra bảo vệ', 1, 3, 'File PDF', 'lecturer', '', 'Tuần 9 · Nhiệm vụ về nhà'),
    (fw, 'V113', 9, 'GD4', 'write', 'TN', 'Cập nhật chỉ số mới nhất trong ASM (trước hôm bảo vệ 2 ngày)', 4, 6, 'Link Google Docs', 'lecturer', '', 'Tuần 10 · Checklist ASM');
end $seed$;
