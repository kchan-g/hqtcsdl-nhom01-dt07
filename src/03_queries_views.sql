-- DT07 | Ngô Hương Giang | 4.1
-- V1. Lịch còn mở bán ở phòng hoạt động.
-- Tac gia: Ngô Hương Giang
CREATE OR REPLACE VIEW vw_lich_chieu AS
SELECT s.ma_suat_chieu, s.ma_phim, p.ten_phim, s.ma_phong, r.ten_phong,
       r.loai_phong, s.thoi_gian_bat_dau, s.gia_ve_co_ban
FROM suat_chieu s
JOIN phim p USING (ma_phim)
JOIN phong_chieu r USING (ma_phong)
WHERE s.trang_thai = 'MO_BAN' AND r.trang_thai = 'HOAT_DONG'
  AND s.thoi_gian_bat_dau > CURRENT_TIMESTAMP;

-- V2. Giữ cả phim chưa bán vé. Doanh thu lấy giá thực thu đã lưu.
-- Tac gia: Ngô Hương Giang
CREATE MATERIALIZED VIEW IF NOT EXISTS mv_doanh_thu_phim AS
SELECT p.ma_phim, p.ten_phim, COUNT(v.ma_ve) AS so_ve_ban,
       COALESCE(SUM(v.gia_ve), 0) AS doanh_thu
FROM phim p
LEFT JOIN suat_chieu s USING (ma_phim)
LEFT JOIN ve v ON v.ma_suat_chieu = s.ma_suat_chieu
              AND v.trang_thai = 'DA_THANH_TOAN'
GROUP BY p.ma_phim, p.ten_phim
WITH NO DATA;
REFRESH MATERIALIZED VIEW mv_doanh_thu_phim;

-- Q1. JOIN: Lịch mở bán và thời lượng phim.
SELECT l.ma_suat_chieu, l.ten_phim, p.thoi_luong_phut, l.ten_phong,
       l.thoi_gian_bat_dau, l.gia_ve_co_ban
FROM vw_lich_chieu l JOIN phim p USING (ma_phim)
ORDER BY l.thoi_gian_bat_dau, l.ma_suat_chieu;

-- Q2. Truy vấn lồng: suất vượt doanh thu trung bình (kể cả suất 0đ, bỏ suất hủy).
WITH dt AS (
    SELECT s.ma_suat_chieu, COALESCE(SUM(v.gia_ve), 0) AS doanh_thu
    FROM suat_chieu s LEFT JOIN ve v
      ON v.ma_suat_chieu = s.ma_suat_chieu AND v.trang_thai = 'DA_THANH_TOAN'
    WHERE s.trang_thai <> 'DA_HUY'
    GROUP BY s.ma_suat_chieu
)
SELECT * FROM dt WHERE doanh_thu > (SELECT AVG(doanh_thu) FROM dt)
ORDER BY doanh_thu DESC, ma_suat_chieu;

-- Q3. GROUP BY/HAVING: phim bán ít nhất 10 vé.
SELECT p.ma_phim, p.ten_phim, COUNT(*) AS so_ve_ban
FROM phim p JOIN suat_chieu s USING (ma_phim)
JOIN ve v USING (ma_suat_chieu)
WHERE v.trang_thai = 'DA_THANH_TOAN'
GROUP BY p.ma_phim, p.ten_phim
HAVING COUNT(*) >= 10
ORDER BY so_ve_ban DESC, p.ma_phim;

-- Q4. EXCEPT: ghế có thể đặt ngay. Lọc thêm theo mã suất nếu cần.
-- Chỉ mục duy nhất vẫn khóa DANG_GIU quá giờ cho đến khi chuyển HET_HAN.
SELECT l.ma_suat_chieu, g.ma_ghe
FROM vw_lich_chieu l JOIN ghe g USING (ma_phong)
WHERE g.trang_thai = 'HOAT_DONG'
EXCEPT
SELECT ma_suat_chieu, ma_ghe FROM ve
WHERE trang_thai IN ('DANG_GIU','DA_THANH_TOAN')
ORDER BY ma_suat_chieu, ma_ghe;

-- Q5. CTE: xếp hạng theo lần REFRESH gần nhất, doanh thu bằng nhau đồng hạng.
WITH xep_hang AS (
    SELECT m.*, RANK() OVER (ORDER BY doanh_thu DESC) AS hang
    FROM mv_doanh_thu_phim m
)
SELECT * FROM xep_hang ORDER BY hang, ma_phim;

-- Q6. Mỗi ghế hoạt động chỉ xuất hiện một lần nhờ chỉ mục uq_ve_suat_ghe_hieu_luc.
SELECT l.ma_suat_chieu, COUNT(g.ma_ghe) AS tong_ghe_hoat_dong,
       COUNT(*) FILTER (WHERE v.trang_thai = 'DA_THANH_TOAN') AS da_ban,
       COUNT(*) FILTER (WHERE v.trang_thai = 'DANG_GIU' AND v.het_han_giu > CURRENT_TIMESTAMP) AS dang_giu,
       COUNT(*) FILTER (WHERE v.trang_thai = 'DANG_GIU' AND v.het_han_giu <= CURRENT_TIMESTAMP) AS cho_don,
       COUNT(g.ma_ghe) FILTER (WHERE v.ma_ve IS NULL) AS trong
FROM vw_lich_chieu l
LEFT JOIN ghe g ON g.ma_phong = l.ma_phong AND g.trang_thai = 'HOAT_DONG'
LEFT JOIN ve v ON v.ma_suat_chieu = l.ma_suat_chieu AND v.ma_ghe = g.ma_ghe
              AND v.trang_thai IN ('DANG_GIU','DA_THANH_TOAN')
GROUP BY l.ma_suat_chieu ORDER BY l.ma_suat_chieu;
