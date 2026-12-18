-- =============================================================================
-- DE TAI DT07: HE THONG BAN VE XEM PHIM (POSTGRESQL 18)
-- File: src/02_data.sql
-- Tac gia: Trang
-- Mo ta: Sinh du lieu mau hop le voi 01_schema.sql bang du lieu thuc te ket hop
--        generate_series:
--        + phong_chieu: 20 phong (>= 20 dong danh muc)
--        + ghe: 600 ghe (>= 500 ghe, gom THUONG/VIP/DOI va 20 ghe BAO_TRI)
--        + phim: 20 phim (>= 20 dong danh muc)
--        + suat_chieu: 50 suat chieu (>= 20 dong danh muc, gom suat da chieu & sap chieu)
--        + ve: 500 giao dich (>= 200 giao dich, gom DA_THANH_TOAN, DANG_GIU con han,
--              DANG_GIU da qua han, DA_HUY, HET_HAN)
--        + nhat_ky_ghe: du lieu lich su khoi tao tuong ung
-- =============================================================================

SET client_encoding = 'UTF8';

-- =============================================================================
-- 1. DU LIEU MAU BANG phong_chieu (20 phong x 30 ghe = 600 ghe)
-- =============================================================================
INSERT INTO phong_chieu (ten_phong, loai_phong, suc_chua, trang_thai)
SELECT
    'Phòng Chiếu ' || LPAD(i::TEXT, 2, '0'),
    CASE (i - 1) % 4
        WHEN 0 THEN '2D'
        WHEN 1 THEN '3D'
        WHEN 2 THEN 'IMAX'
        ELSE '4DX'
    END,
    30,
    'HOAT_DONG'
FROM generate_series(1, 20) AS s(i);

-- =============================================================================
-- 2. DU LIEU MAU BANG ghe (600 ghe: 20 phong x 5 hang A..E x 6 so 1..6)
--    + Hang A, B: THUONG (240 ghe)
--    + Hang C, D: VIP    (240 ghe)
--    + Hang E:    DOI    (120 ghe)
--    + Ghe A6 o moi phong dat trang_thai = 'BAO_TRI' (20 ghe) de test Trigger 1
-- =============================================================================
INSERT INTO ghe (ma_phong, hang_ghe, so_ghe, loai_ghe, trang_thai)
SELECT
    pc.ma_phong,
    CHR(64 + h) AS hang_ghe,
    so AS so_ghe,
    CASE
        WHEN h IN (1, 2) THEN 'THUONG'
        WHEN h IN (3, 4) THEN 'VIP'
        ELSE 'DOI'
    END AS loai_ghe,
    CASE
        WHEN h = 1 AND so = 6 THEN 'BAO_TRI'
        ELSE 'HOAT_DONG'
    END AS trang_thai
FROM phong_chieu pc
CROSS JOIN generate_series(1, 5) AS h
CROSS JOIN generate_series(1, 6) AS so
ORDER BY pc.ma_phong, h, so;

-- =============================================================================
-- 3. DU LIEU MAU BANG phim (20 bo phim thuc te)
-- =============================================================================
INSERT INTO phim (ten_phim, the_loai, thoi_luong_phut, do_tuoi_gioi_han, ngay_khoi_chieu, ngon_ngu, trang_thai, mo_ta)
VALUES
    ('Đào, Phở và Piano', 'Lịch sử, Chiến tranh', 100, 'T13', CURRENT_DATE - 30, 'Tiếng Việt', 'DANG_CHIEU', 'Câu chuyện tình yêu và lòng quả cảm tại Hà Nội năm 1946.'),
    ('Mai', 'Tâm lý, Tình cảm', 131, 'T18', CURRENT_DATE - 25, 'Tiếng Việt', 'DANG_CHIEU', 'Hành trình tìm kiếm hạnh phúc của người phụ nữ tên Mai.'),
    ('Lật Mặt 7: Một Điều Ước', 'Gia đình, Tâm lý', 138, 'K', CURRENT_DATE - 20, 'Tiếng Việt', 'DANG_CHIEU', 'Tình mẫu tử và những trăn trở của gia đình đông con.'),
    ('Cám', 'Kinh dị, Cổ tích', 122, 'T18', CURRENT_DATE - 18, 'Tiếng Việt', 'DANG_CHIEU', 'Phiên bản kinh dị lấy cảm hứng từ truyện Tấm Cám.'),
    ('Làm Giàu Với Ma', 'Hài, Tâm linh', 112, 'T16', CURRENT_DATE - 15, 'Tiếng Việt', 'DANG_CHIEU', 'Thương vụ kỳ lạ giữa chàng trai trẻ và hồn ma.'),
    ('Dune: Hành Tinh Cát 2', 'Khoa học viễn tưởng', 166, 'T13', CURRENT_DATE - 14, 'Phụ đề Việt', 'DANG_CHIEU', 'Paul Atreides hợp lực cùng người Fremen đòi lại công lý.'),
    ('Kung Fu Panda 4', 'Hoạt hình, Phiêu lưu', 94, 'P', CURRENT_DATE - 12, 'Lồng tiếng Việt', 'DANG_CHIEU', 'Gấu Po trên hành trình tìm kiếm Chiến Binh Rồng kế nhiệm.'),
    ('Godzilla x Kong: Đế Chế Mới', 'Hành động, Quái vật', 115, 'T13', CURRENT_DATE - 10, 'Phụ đề Việt', 'DANG_CHIEU', 'Hai quái thú huyền thoại đối đầu thế lực ẩn sâu lòng đất.'),
    ('Exhuma: Quật Mộ Trùng Ma', 'Kinh dị, Bí ẩn', 134, 'T16', CURRENT_DATE - 9, 'Phụ đề Việt', 'DANG_CHIEU', 'Nhóm pháp sư giải mã lời nguyền dòng họ bí ẩn.'),
    ('Inside Out 2', 'Hoạt hình, Gia đình', 96, 'P', CURRENT_DATE - 8, 'Lồng tiếng Việt', 'DANG_CHIEU', 'Những cảm xúc mới xuất hiện khi Riley bước vào tuổi dậy thì.'),
    ('Deadpool & Wolverine', 'Hành động, Hài', 128, 'T18', CURRENT_DATE - 7, 'Phụ đề Việt', 'DANG_CHIEU', 'Màn kết hợp bất đắc dĩ của hai dị nhân đình đám.'),
    ('Vây Hãm: Kẻ Trừng Phạt', 'Hành động, Hình sự', 109, 'T18', CURRENT_DATE - 6, 'Phụ đề Việt', 'DANG_CHIEU', 'Thanh tra Ma Seok-do truy quét đường dây tội phạm công nghệ.'),
    ('Kẻ Trộm Mặt Trăng 4', 'Hoạt hình, Hài', 94, 'P', CURRENT_DATE - 5, 'Lồng tiếng Việt', 'DANG_CHIEU', 'Gru và binh đoàn Minion đối mặt kẻ thù mới.'),
    ('Robot Hoang Dã', 'Hoạt hình, Viễn tưởng', 102, 'P', CURRENT_DATE - 4, 'Phụ đề Việt', 'DANG_CHIEU', 'Robot Roz học cách sinh tồn và làm mẹ trên đảo hoang.'),
    ('Venom: Kèo Cuối', 'Hành động, Viễn tưởng', 109, 'T13', CURRENT_DATE - 3, 'Phụ đề Việt', 'DANG_CHIEU', 'Eddie Brock và Venom trong cuộc chạy trốn cuối cùng.'),
    ('Mufasa: Vua Sư Tử', 'Phiêu lưu, Gia đình', 118, 'P', CURRENT_DATE + 5, 'Lồng tiếng Việt', 'SAP_CHIEU', 'Hành trình trưởng thành của vị vua sư tử Mufasa.'),
    ('Moana 2', 'Hoạt hình, Phiêu lưu', 100, 'P', CURRENT_DATE + 7, 'Lồng tiếng Việt', 'SAP_CHIEU', 'Moana dong buồm ra khơi theo tiếng gọi tổ tiên.'),
    ('Avatar: Lửa và Tro Tàn', 'Khoa học viễn tưởng', 190, 'T13', CURRENT_DATE + 14, 'Phụ đề Việt', 'SAP_CHIEU', 'Khám phá bộ tộc Na''vi mới trên hành tinh Pandora.'),
    ('Bố Già', 'Gia đình, Hài', 128, 'T13', CURRENT_DATE - 90, 'Tiếng Việt', 'NGUNG_CHIEU', 'Cuộc sống xóm lao động Sài Gòn qua lăng kính gia đình.'),
    ('Nhà Bà Nữ', 'Tâm lý, Gia đình', 102, 'T16', CURRENT_DATE - 75, 'Tiếng Việt', 'NGUNG_CHIEU', 'Mâu thuẫn thế hệ dưới mái nhà ba thế hệ.');

-- =============================================================================
-- 4. DU LIEU MAU BANG suat_chieu (50 suat chieu: 10 suat qua khu + 40 suat sap chieu)
--    + suat 1..10:  qua khu (da chieu), dung cho thong ke doanh thu & test Trigger 1
--    + suat 11..50: sap chieu (mo ban), dung cho dat ve, giu ghe, don ghe qua han
-- =============================================================================
INSERT INTO suat_chieu (ma_phim, ma_phong, thoi_gian_bat_dau, thoi_gian_ket_thuc, gia_ve_co_ban, trang_thai)
SELECT
    p.ma_phim,
    pc.ma_phong,
    t.bat_dau,
    t.bat_dau + ((p.thoi_luong_phut + 15) * INTERVAL '1 minute'),
    CASE pc.loai_phong
        WHEN '2D' THEN 80000
        WHEN '3D' THEN 100000
        WHEN 'IMAX' THEN 130000
        ELSE 150000
    END,
    CASE
        WHEN i <= 10 THEN 'DA_CHIEU'
        ELSE 'MO_BAN'
    END
FROM generate_series(1, 50) AS s(i)
JOIN phim p
    ON p.ma_phim = ((i - 1) % 15) + 1
JOIN phong_chieu pc
    ON pc.ma_phong = ((i - 1) % 20) + 1
CROSS JOIN LATERAL (
    SELECT CASE
        WHEN s.i <= 10 THEN DATE_TRUNC('day', CURRENT_TIMESTAMP) - (s.i * INTERVAL '1 day') + INTERVAL '19 hours'
        ELSE DATE_TRUNC('day', CURRENT_TIMESTAMP) + ((s.i - 10) * INTERVAL '1 day') + INTERVAL '19 hours'
    END AS bat_dau
) AS t
ORDER BY s.i;

-- =============================================================================
-- 5. DU LIEU MAU BANG ve (500 giao dich hop le, khong dung ghe BAO_TRI)
--    + Phan loai day du cac trang thai:
--      * 200 ve DA_THANH_TOAN (suat 1..10: 120 ve; suat 11..20: 80 ve)
--      *  60 ve DANG_GIU con han (suat 21..30: 60 ve, het_han_giu > NOW())
--      * 160 ve DANG_GIU da qua han (suat 31..50: 160 ve, het_han_giu < NOW()) -> phuc vu sp_don_ghe_qua_han
--      *  50 ve DA_HUY (suat 1..10: 30 ve; suat 11..20: 20 ve)
--      *  30 ve HET_HAN (suat 1..10: 30 ve)
-- =============================================================================
WITH ghe_hoat_dong AS (
    SELECT
        ma_ghe,
        ma_phong,
        loai_ghe,
        ROW_NUMBER() OVER (PARTITION BY ma_phong ORDER BY hang_ghe, so_ghe) AS stt_ghe
    FROM ghe
    WHERE trang_thai = 'HOAT_DONG'
),
danh_sach_ve AS (
    -- Nhom A: 120 ve DA_THANH_TOAN cho 10 suat da chieu (suat 1..10, stt_ghe 1..12)
    SELECT
        sc.ma_suat_chieu,
        g.ma_ghe,
        'Khách hàng ' || LPAD((sc.ma_suat_chieu * 100 + g.stt_ghe)::TEXT, 4, '0') AS ten_khach_hang,
        '09' || LPAD(((sc.ma_suat_chieu * 137 + g.stt_ghe * 19) % 100000000)::TEXT, 8, '0') AS so_dien_thoai,
        ROUND(sc.gia_ve_co_ban * CASE g.loai_ghe WHEN 'THUONG' THEN 1.0 WHEN 'VIP' THEN 1.25 ELSE 1.8 END, 0) AS gia_ve,
        'DA_THANH_TOAN' AS trang_thai,
        sc.thoi_gian_bat_dau - INTERVAL '3 hours' AS thoi_gian_dat,
        NULL::TIMESTAMPTZ AS het_han_giu,
        sc.thoi_gian_bat_dau - INTERVAL '2 hours 50 minutes' AS thoi_gian_thanh_toan
    FROM suat_chieu sc
    JOIN ghe_hoat_dong g ON g.ma_phong = sc.ma_phong
    WHERE sc.ma_suat_chieu BETWEEN 1 AND 10
      AND g.stt_ghe BETWEEN 1 AND 12

    UNION ALL

    -- Nhom B: 30 ve DA_HUY cho 10 suat da chieu (suat 1..10, stt_ghe 13..15)
    SELECT
        sc.ma_suat_chieu,
        g.ma_ghe,
        'Khách hàng ' || LPAD((sc.ma_suat_chieu * 100 + g.stt_ghe)::TEXT, 4, '0'),
        '09' || LPAD(((sc.ma_suat_chieu * 149 + g.stt_ghe * 23) % 100000000)::TEXT, 8, '0'),
        ROUND(sc.gia_ve_co_ban * CASE g.loai_ghe WHEN 'THUONG' THEN 1.0 WHEN 'VIP' THEN 1.25 ELSE 1.8 END, 0),
        'DA_HUY',
        sc.thoi_gian_bat_dau - INTERVAL '4 hours',
        sc.thoi_gian_bat_dau - INTERVAL '3 hours 45 minutes',
        NULL::TIMESTAMPTZ
    FROM suat_chieu sc
    JOIN ghe_hoat_dong g ON g.ma_phong = sc.ma_phong
    WHERE sc.ma_suat_chieu BETWEEN 1 AND 10
      AND g.stt_ghe BETWEEN 13 AND 15

    UNION ALL

    -- Nhom C: 30 ve HET_HAN cho 10 suat da chieu (suat 1..10, stt_ghe 16..18)
    SELECT
        sc.ma_suat_chieu,
        g.ma_ghe,
        'Khách hàng ' || LPAD((sc.ma_suat_chieu * 100 + g.stt_ghe)::TEXT, 4, '0'),
        '09' || LPAD(((sc.ma_suat_chieu * 157 + g.stt_ghe * 29) % 100000000)::TEXT, 8, '0'),
        ROUND(sc.gia_ve_co_ban * CASE g.loai_ghe WHEN 'THUONG' THEN 1.0 WHEN 'VIP' THEN 1.25 ELSE 1.8 END, 0),
        'HET_HAN',
        sc.thoi_gian_bat_dau - INTERVAL '5 hours',
        sc.thoi_gian_bat_dau - INTERVAL '4 hours 45 minutes',
        NULL::TIMESTAMPTZ
    FROM suat_chieu sc
    JOIN ghe_hoat_dong g ON g.ma_phong = sc.ma_phong
    WHERE sc.ma_suat_chieu BETWEEN 1 AND 10
      AND g.stt_ghe BETWEEN 16 AND 18

    UNION ALL

    -- Nhom D: 80 ve DA_THANH_TOAN cho suat sap chieu 11..20 (stt_ghe 1..8)
    SELECT
        sc.ma_suat_chieu,
        g.ma_ghe,
        'Khách hàng ' || LPAD((sc.ma_suat_chieu * 100 + g.stt_ghe)::TEXT, 4, '0'),
        '09' || LPAD(((sc.ma_suat_chieu * 163 + g.stt_ghe * 31) % 100000000)::TEXT, 8, '0'),
        ROUND(sc.gia_ve_co_ban * CASE g.loai_ghe WHEN 'THUONG' THEN 1.0 WHEN 'VIP' THEN 1.25 ELSE 1.8 END, 0),
        'DA_THANH_TOAN',
        CURRENT_TIMESTAMP - INTERVAL '1 day',
        NULL::TIMESTAMPTZ,
        CURRENT_TIMESTAMP - INTERVAL '23 hours 50 minutes'
    FROM suat_chieu sc
    JOIN ghe_hoat_dong g ON g.ma_phong = sc.ma_phong
    WHERE sc.ma_suat_chieu BETWEEN 11 AND 20
      AND g.stt_ghe BETWEEN 1 AND 8

    UNION ALL

    -- Nhom E: 20 ve DA_HUY cho suat sap chieu 11..20 (stt_ghe 9..10)
    SELECT
        sc.ma_suat_chieu,
        g.ma_ghe,
        'Khách hàng ' || LPAD((sc.ma_suat_chieu * 100 + g.stt_ghe)::TEXT, 4, '0'),
        '09' || LPAD(((sc.ma_suat_chieu * 173 + g.stt_ghe * 37) % 100000000)::TEXT, 8, '0'),
        ROUND(sc.gia_ve_co_ban * CASE g.loai_ghe WHEN 'THUONG' THEN 1.0 WHEN 'VIP' THEN 1.25 ELSE 1.8 END, 0),
        'DA_HUY',
        CURRENT_TIMESTAMP - INTERVAL '6 hours',
        CURRENT_TIMESTAMP - INTERVAL '5 hours 45 minutes',
        NULL::TIMESTAMPTZ
    FROM suat_chieu sc
    JOIN ghe_hoat_dong g ON g.ma_phong = sc.ma_phong
    WHERE sc.ma_suat_chieu BETWEEN 11 AND 20
      AND g.stt_ghe BETWEEN 9 AND 10

    UNION ALL

    -- Nhom F: 60 ve DANG_GIU CON HAN cho suat sap chieu 21..30 (stt_ghe 1..6)
    SELECT
        sc.ma_suat_chieu,
        g.ma_ghe,
        'Khách hàng ' || LPAD((sc.ma_suat_chieu * 100 + g.stt_ghe)::TEXT, 4, '0'),
        '09' || LPAD(((sc.ma_suat_chieu * 181 + g.stt_ghe * 41) % 100000000)::TEXT, 8, '0'),
        ROUND(sc.gia_ve_co_ban * CASE g.loai_ghe WHEN 'THUONG' THEN 1.0 WHEN 'VIP' THEN 1.25 ELSE 1.8 END, 0),
        'DANG_GIU',
        CURRENT_TIMESTAMP - INTERVAL '3 minutes',
        CURRENT_TIMESTAMP + INTERVAL '12 minutes',
        NULL::TIMESTAMPTZ
    FROM suat_chieu sc
    JOIN ghe_hoat_dong g ON g.ma_phong = sc.ma_phong
    WHERE sc.ma_suat_chieu BETWEEN 21 AND 30
      AND g.stt_ghe BETWEEN 1 AND 6

    UNION ALL

    -- Nhom G: 160 ve DANG_GIU DA QUA HAN cho suat sap chieu 31..50 (stt_ghe 1..8)
    -- Phuc vu kiem tra sp_xac_nhan_thanh_toan (chan qua han) va sp_don_ghe_qua_han
    SELECT
        sc.ma_suat_chieu,
        g.ma_ghe,
        'Khách hàng ' || LPAD((sc.ma_suat_chieu * 100 + g.stt_ghe)::TEXT, 4, '0'),
        '09' || LPAD(((sc.ma_suat_chieu * 191 + g.stt_ghe * 43) % 100000000)::TEXT, 8, '0'),
        ROUND(sc.gia_ve_co_ban * CASE g.loai_ghe WHEN 'THUONG' THEN 1.0 WHEN 'VIP' THEN 1.25 ELSE 1.8 END, 0),
        'DANG_GIU',
        CURRENT_TIMESTAMP - INTERVAL '2 hours',
        CURRENT_TIMESTAMP - INTERVAL '45 minutes',
        NULL::TIMESTAMPTZ
    FROM suat_chieu sc
    JOIN ghe_hoat_dong g ON g.ma_phong = sc.ma_phong
    WHERE sc.ma_suat_chieu BETWEEN 31 AND 50
      AND g.stt_ghe BETWEEN 1 AND 8
)
INSERT INTO ve (
    ma_suat_chieu,
    ma_ghe,
    ten_khach_hang,
    so_dien_thoai,
    gia_ve,
    trang_thai,
    thoi_gian_dat,
    het_han_giu,
    thoi_gian_thanh_toan
)
SELECT
    ma_suat_chieu,
    ma_ghe,
    ten_khach_hang,
    so_dien_thoai,
    gia_ve,
    trang_thai,
    thoi_gian_dat,
    het_han_giu,
    thoi_gian_thanh_toan
FROM danh_sach_ve
ORDER BY ma_suat_chieu, ma_ghe;

-- =============================================================================
-- 6. DU LIEU MAU BANG nhat_ky_ghe (70 dong nhat ky khoi tao)
--    + 50 dong ghi lich su chuyen trang thai ve ban dau
--    + 20 dong ghi nhan trang thai BAO_TRI cua ghe A6 o cac phong
-- =============================================================================
INSERT INTO nhat_ky_ghe (ma_ve, ma_ghe, ma_suat_chieu, trang_thai_cu, trang_thai_moi, hanh_dong, thoi_gian_ghi, ghi_chu)
SELECT
    v.ma_ve,
    v.ma_ghe,
    v.ma_suat_chieu,
    'DANG_GIU',
    v.trang_thai,
    'KHOI_TAO_DU_LIEU_VE',
    COALESCE(v.thoi_gian_thanh_toan, v.thoi_gian_dat),
    'Dữ liệu mẫu khởi tạo trạng thái vé'
FROM ve v
WHERE v.trang_thai IN ('DA_THANH_TOAN', 'DA_HUY', 'HET_HAN')
ORDER BY v.ma_ve
LIMIT 50;

INSERT INTO nhat_ky_ghe (ma_ve, ma_ghe, ma_suat_chieu, trang_thai_cu, trang_thai_moi, hanh_dong, ghi_chu)
SELECT
    NULL,
    g.ma_ghe,
    NULL,
    'HOAT_DONG',
    'BAO_TRI',
    'CAP_NHAT_BAO_TRI_GHE',
    'Khóa ghế A6 để bảo trì định kỳ'
FROM ghe g
WHERE g.trang_thai = 'BAO_TRI';
