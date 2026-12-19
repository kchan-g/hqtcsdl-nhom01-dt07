-- Ngô Hương Giang | Chạy trên bộ mẫu 01,02 mới nạp, trước khi thay đổi vé.
-- Các view tạm tái sử dụng nguyên văn Q1–Q6. Chạy cả file trong cùng phiên.
CREATE TEMP VIEW dt07_g_q1 AS
SELECT l.ma_suat_chieu, l.ten_phim, p.thoi_luong_phut, l.ten_phong,
       l.thoi_gian_bat_dau, l.gia_ve_co_ban
FROM vw_lich_chieu l JOIN phim p USING (ma_phim)
ORDER BY l.thoi_gian_bat_dau, l.ma_suat_chieu;
CREATE TEMP VIEW dt07_g_q2 AS
WITH dt AS (
    SELECT s.ma_suat_chieu, COALESCE(SUM(v.gia_ve), 0) AS doanh_thu
    FROM suat_chieu s LEFT JOIN ve v
      ON v.ma_suat_chieu = s.ma_suat_chieu AND v.trang_thai = 'DA_THANH_TOAN'
    WHERE s.trang_thai <> 'DA_HUY'
    GROUP BY s.ma_suat_chieu
)
SELECT * FROM dt WHERE doanh_thu > (SELECT AVG(doanh_thu) FROM dt)
ORDER BY doanh_thu DESC, ma_suat_chieu;
CREATE TEMP VIEW dt07_g_q3 AS
SELECT p.ma_phim, p.ten_phim, COUNT(*) AS so_ve_ban
FROM phim p JOIN suat_chieu s USING (ma_phim)
JOIN ve v USING (ma_suat_chieu)
WHERE v.trang_thai = 'DA_THANH_TOAN'
GROUP BY p.ma_phim, p.ten_phim
HAVING COUNT(*) >= 10
ORDER BY so_ve_ban DESC, p.ma_phim;
CREATE TEMP VIEW dt07_g_q4 AS
-- Chỉ mục duy nhất vẫn khóa DANG_GIU quá giờ cho đến khi chuyển HET_HAN.
SELECT l.ma_suat_chieu, g.ma_ghe
FROM vw_lich_chieu l JOIN ghe g USING (ma_phong)
WHERE g.trang_thai = 'HOAT_DONG'
EXCEPT
SELECT ma_suat_chieu, ma_ghe FROM ve
WHERE trang_thai IN ('DANG_GIU','DA_THANH_TOAN')
ORDER BY ma_suat_chieu, ma_ghe;
CREATE TEMP VIEW dt07_g_q5 AS
WITH xep_hang AS (
    SELECT m.*, RANK() OVER (ORDER BY doanh_thu DESC) AS hang
    FROM mv_doanh_thu_phim m
)
SELECT * FROM xep_hang ORDER BY hang, ma_phim;
CREATE TEMP VIEW dt07_g_q6 AS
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
DROP TABLE IF EXISTS pg_temp.dt07_g_test;
CREATE TEMP TABLE dt07_g_test (ma text, mong_doi text, dat boolean);
INSERT INTO dt07_g_test VALUES
('Q1a','Suất 11 có thời lượng 128 phút',(select thoi_luong_phut=128 from dt07_g_q1 where ma_suat_chieu=11)),
('Q1b','Không hiện suất đã chiếu',(select count(*)=0 from dt07_g_q1 where ma_suat_chieu<=10)),
('Q2a','20 suất vượt trung bình',(select count(*)=20 from dt07_g_q2)),
('Q2b','Không có suất doanh thu bằng 0',(select count(*)=0 from dt07_g_q2 where doanh_thu=0)),
('Q3a','Phim 1 bán 20 vé',(select so_ve_ban=20 from dt07_g_q3 where ma_phim=1)),
('Q3b','Phim 11 chỉ bán 8 vé nên bị loại',(select count(*)=0 from dt07_g_q3 where ma_phim=11)),
('Q4a','Suất 11 còn 21 ghế đặt ngay',(select count(*)=21 from dt07_g_q4 where ma_suat_chieu=11)),
('Q4b','Loại ghế A6 bảo trì và A1 đã bán của suất 11',(select count(*)=0 from dt07_g_q4 where ma_suat_chieu=11 and ma_ghe in (301,306))),
('Q5a','Phim đứng đầu có doanh thu lớn nhất',(select max(doanh_thu) filter(where hang=1)=max(doanh_thu) from dt07_g_q5)),
('Q5b','5 phim chưa có doanh thu đồng hạng 16',(select count(*)=5 from dt07_g_q5 where doanh_thu=0 and hang=16)),
('Q6a','Suất 11 có 29 ghế hoạt động, 8 bán, 21 trống',(select tong_ghe_hoat_dong=29 and da_ban=8 and trong=21 from dt07_g_q6 where ma_suat_chieu=11)),
('Q6b','Suất 31 có 8 ghế chờ dọn, 21 trống',(select cho_don=8 and trong=21 and dang_giu=0 from dt07_g_q6 where ma_suat_chieu=31)),
('V1a','40 suất mở bán',(select count(*)=40 from vw_lich_chieu)),
('V1b','Không có phòng ngừng hoạt động hoặc suất quá giờ',(select count(*)=0 from vw_lich_chieu l join phong_chieu r using(ma_phong) where r.trang_thai<>'HOAT_DONG' or l.thoi_gian_bat_dau<=now())),
('V2a','200 vé bán, tổng thu 23.075.000 đồng',(select sum(so_ve_ban)=200 and sum(doanh_thu)=23075000 from mv_doanh_thu_phim)),
('V2b','Phim 20 không bán vé vẫn hiện với số tiền 0',(select so_ve_ban=0 and doanh_thu=0 from mv_doanh_thu_phim where ma_phim=20)),
('F1','Khớp giá 500 vé mẫu',(select count(*)=500 and count(*) filter(where gia_ve is distinct from fn_tinh_gia_ve(ma_suat_chieu,ma_ghe))=0 from ve)),
('F2','Suất 1, ghế VIP C1 giá 100.000 đồng',(select fn_tinh_gia_ve(1,13)=100000)),
('F3','Suất 1, ghế đôi E1 giá 144.000 đồng',(select fn_tinh_gia_ve(1,25)=144000)),
('F4','Hệ số thử 1,1 chỉ áp dụng cuối tuần',(select bool_and(fn_tinh_gia_ve(s.ma_suat_chieu,g.ma_ghe,1.1)=
s.gia_ve_co_ban * case when extract(dow from s.thoi_gian_bat_dau at time zone 'Asia/Ho_Chi_Minh') in (0,6) then 1.1 else 1 end)
from suat_chieu s join ghe g using(ma_phong) where g.loai_ghe='THUONG'));
DO $$
BEGIN
    PERFORM fn_tinh_gia_ve(1,31);
    INSERT INTO dt07_g_test VALUES ('F5','Sai phòng phải báo 22023',false);
EXCEPTION WHEN SQLSTATE '22023' THEN
    INSERT INTO dt07_g_test VALUES ('F5','Sai phòng phải báo 22023',true);
END $$;
DO $$
BEGIN
    PERFORM fn_tinh_gia_ve(-1,1);
    INSERT INTO dt07_g_test VALUES ('F6','Suất không tồn tại phải báo 22023',false);
EXCEPTION WHEN SQLSTATE '22023' THEN
    INSERT INTO dt07_g_test VALUES ('F6','Suất không tồn tại phải báo 22023',true);
END $$;
DO $$
BEGIN
    PERFORM fn_tinh_gia_ve(1,NULL);
    INSERT INTO dt07_g_test VALUES ('F7','Thiếu mã ghế phải báo 22023',false);
EXCEPTION WHEN SQLSTATE '22023' THEN
    INSERT INTO dt07_g_test VALUES ('F7','Thiếu mã ghế phải báo 22023',true);
END $$;
DO $$
BEGIN
    PERFORM fn_tinh_gia_ve(1,1,0);
    INSERT INTO dt07_g_test VALUES ('F8','Hệ số bằng 0 phải báo 22023',false);
EXCEPTION WHEN SQLSTATE '22023' THEN
    INSERT INTO dt07_g_test VALUES ('F8','Hệ số bằng 0 phải báo 22023',true);
END $$;
DROP VIEW pg_temp.dt07_g_q1, pg_temp.dt07_g_q2, pg_temp.dt07_g_q3, pg_temp.dt07_g_q4, pg_temp.dt07_g_q5, pg_temp.dt07_g_q6;
DO $$
BEGIN
    IF EXISTS (SELECT FROM dt07_g_test WHERE dat IS NOT TRUE) THEN
        RAISE WARNING 'Có ca FAIL. Kiểm tra lại dữ liệu mẫu và mã ca.';
    END IF;
END $$;
SELECT ma, mong_doi, CASE WHEN dat THEN 'PASS' ELSE 'FAIL' END AS ket_qua
FROM dt07_g_test ORDER BY ma;
