-- =============================================================================
-- DE TAI DT07: HE THONG BAN VE XEM PHIM (POSTGRESQL 18)
-- File: src/07_tests.sql
-- Tac gia tong hop: Tuan (ghep ca kiem thu tu 7 thanh vien)
-- Mo ta: Bo kiem thu tong hop chay tuan tu tren CSDL moi nap 01 -> 06.
--        Bao gom >= 2 ca test (hop le + vi pham) cho moi doi tuong CSDL.
-- =============================================================================

SET client_encoding = 'UTF8';

-- =============================================================================
-- PHAN 1: KIEM THU VIEWS, QUERIES & FUNCTION 1 (Tac gia: Ngo Huong Giang)
-- Chay dau tien tren du lieu mau nguyen ban 02_data.sql.
-- =============================================================================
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
SELECT ma, mong_doi, CASE WHEN dat THEN 'PASS' ELSE 'FAIL' END AS ket_qua
FROM dt07_g_test ORDER BY ma;

-- =============================================================================
-- PHAN 2: KIEM THU TRIGGER 1 - trg_chan_dat_ghe_loi (Tac gia: Trang)
-- =============================================================================
DO $$
DECLARE
    v_ma_suat_chieu suat_chieu.ma_suat_chieu%TYPE;
    v_ma_ghe        ghe.ma_ghe%TYPE;
    v_gia_ve        suat_chieu.gia_ve_co_ban%TYPE;
    v_ma_ve_moi     ve.ma_ve%TYPE;
    v_ma_ghe_loi    ghe.ma_ghe%TYPE;
    v_suat_qua_gio  suat_chieu.ma_suat_chieu%TYPE;
    v_bi_chan       BOOLEAN;
BEGIN
    RAISE NOTICE '=== PHAN 2: KIEM THU TRIGGER 1 (Trang) ===';

    SELECT sc.ma_suat_chieu, g.ma_ghe, sc.gia_ve_co_ban
      INTO v_ma_suat_chieu, v_ma_ghe, v_gia_ve
      FROM suat_chieu sc
      JOIN ghe g ON g.ma_phong = sc.ma_phong
     WHERE sc.thoi_gian_bat_dau > CURRENT_TIMESTAMP
       AND sc.trang_thai = 'MO_BAN'
       AND g.trang_thai = 'HOAT_DONG'
       AND NOT EXISTS (
           SELECT 1 FROM ve v
            WHERE v.ma_suat_chieu = sc.ma_suat_chieu
              AND v.ma_ghe = g.ma_ghe
              AND v.trang_thai IN ('DANG_GIU', 'DA_THANH_TOAN')
       )
     ORDER BY sc.ma_suat_chieu, g.ma_ghe LIMIT 1;

    INSERT INTO ve (ma_suat_chieu, ma_ghe, ten_khach_hang, so_dien_thoai, gia_ve, trang_thai, het_han_giu)
    VALUES (v_ma_suat_chieu, v_ma_ghe, 'Nguyễn Thị Trang (Test Ca 1)', '0901234567', v_gia_ve, 'DANG_GIU', CURRENT_TIMESTAMP + INTERVAL '15 minutes')
    RETURNING ma_ve INTO v_ma_ve_moi;

    UPDATE ve SET ten_khach_hang = 'Nguyễn Thị Trang (Đã cập nhật)' WHERE ma_ve = v_ma_ve_moi;
    RAISE NOTICE '[Trang - Ca 1 PASS] Dat & cap nhat ve hop le thanh cong (ma_ve=%).', v_ma_ve_moi;

    v_bi_chan := FALSE;
    SELECT g.ma_ghe INTO v_ma_ghe_loi
      FROM suat_chieu sc JOIN ghe g ON g.ma_phong = sc.ma_phong
     WHERE sc.ma_suat_chieu = v_ma_suat_chieu AND g.trang_thai = 'BAO_TRI' LIMIT 1;

    BEGIN
        INSERT INTO ve (ma_suat_chieu, ma_ghe, gia_ve, trang_thai, het_han_giu)
        VALUES (v_ma_suat_chieu, v_ma_ghe_loi, v_gia_ve, 'DANG_GIU', CURRENT_TIMESTAMP + INTERVAL '15 minutes');
    EXCEPTION WHEN OTHERS THEN
        v_bi_chan := TRUE;
        RAISE NOTICE '[Trang - Ca 2a PASS] Chan dat ghe BAO_TRI thanh cong: %', SQLERRM;
    END;
    IF NOT v_bi_chan THEN RAISE EXCEPTION '[Trang - Ca 2a FAIL]'; END IF;

    v_bi_chan := FALSE;
    SELECT sc.ma_suat_chieu, g.ma_ghe, sc.gia_ve_co_ban
      INTO v_suat_qua_gio, v_ma_ghe, v_gia_ve
      FROM suat_chieu sc JOIN ghe g ON g.ma_phong = sc.ma_phong
     WHERE sc.thoi_gian_bat_dau <= CURRENT_TIMESTAMP AND g.trang_thai = 'HOAT_DONG'
       AND NOT EXISTS (SELECT 1 FROM ve v WHERE v.ma_suat_chieu = sc.ma_suat_chieu AND v.ma_ghe = g.ma_ghe AND v.trang_thai IN ('DANG_GIU','DA_THANH_TOAN'))
     LIMIT 1;

    BEGIN
        INSERT INTO ve (ma_suat_chieu, ma_ghe, gia_ve, trang_thai, het_han_giu)
        VALUES (v_suat_qua_gio, v_ma_ghe, v_gia_ve, 'DANG_GIU', CURRENT_TIMESTAMP + INTERVAL '15 minutes');
    EXCEPTION WHEN OTHERS THEN
        v_bi_chan := TRUE;
        RAISE NOTICE '[Trang - Ca 2b PASS] Chan dat suat qua gio thanh cong: %', SQLERRM;
    END;
    IF NOT v_bi_chan THEN RAISE EXCEPTION '[Trang - Ca 2b FAIL]'; END IF;

    v_bi_chan := FALSE;
    BEGIN
        UPDATE ve SET ma_ghe = v_ma_ghe_loi WHERE ma_ve = v_ma_ve_moi;
    EXCEPTION WHEN OTHERS THEN
        v_bi_chan := TRUE;
        RAISE NOTICE '[Trang - Ca 2c PASS] Chan UPDATE sang ghe BAO_TRI thanh cong: %', SQLERRM;
    END;
    IF NOT v_bi_chan THEN RAISE EXCEPTION '[Trang - Ca 2c FAIL]'; END IF;
END $$;

-- =============================================================================
-- PHAN 3: KIEM THU PROCEDURE 1 - sp_giu_ghe (Tac gia: Hung)
-- =============================================================================
DO $$
DECLARE
    v_suat_id   INTEGER;
    v_ghe_id    INTEGER;
    v_ghe_bt_id INTEGER;
    v_ma_ve     INTEGER;
    v_kq        VARCHAR(30);
    v_tb        TEXT;
BEGIN
    RAISE NOTICE '=== PHAN 3: KIEM THU PROCEDURE 1 - sp_giu_ghe (Hung) ===';

    SELECT g.ma_suat_chieu, g.ma_ghe
      INTO v_suat_id, v_ghe_id
      FROM (
          SELECT sc.ma_suat_chieu, gh.ma_ghe
            FROM suat_chieu sc
            JOIN ghe gh ON gh.ma_phong = sc.ma_phong
           WHERE sc.trang_thai = 'MO_BAN'
             AND sc.thoi_gian_bat_dau > CURRENT_TIMESTAMP
             AND gh.trang_thai = 'HOAT_DONG'
             AND NOT EXISTS (
                 SELECT 1 FROM ve v
                  WHERE v.ma_suat_chieu = sc.ma_suat_chieu AND v.ma_ghe = gh.ma_ghe
                    AND v.trang_thai IN ('DANG_GIU', 'DA_THANH_TOAN')
             )
           ORDER BY sc.ma_suat_chieu, gh.ma_ghe
           LIMIT 1
      ) g;

    CALL sp_giu_ghe(v_suat_id, v_ghe_id, 'Đinh Trịnh Ngọc Hưng', '0905111222', 15, v_ma_ve, v_kq, v_tb);
    IF v_kq <> 'THANH_CONG' OR v_ma_ve IS NULL THEN
        RAISE EXCEPTION '[Hung - Ca 1 FAIL] Ky vong THANH_CONG, thuc te: % (%)', v_kq, v_tb;
    END IF;
    RAISE NOTICE '[Hung - Ca 1 PASS] %', v_tb;

    CALL sp_giu_ghe(v_suat_id, v_ghe_id, 'Khách Trùng', '0905333444', 15, v_ma_ve, v_kq, v_tb);
    IF v_kq <> 'LOI_TRUNG_GHE' THEN
        RAISE EXCEPTION '[Hung - Ca 2a FAIL] Ky vong LOI_TRUNG_GHE, thuc te: % (%)', v_kq, v_tb;
    END IF;
    RAISE NOTICE '[Hung - Ca 2a PASS] Da chan trung ghe: %', v_tb;

    SELECT gh.ma_ghe INTO v_ghe_bt_id
      FROM suat_chieu sc JOIN ghe gh ON gh.ma_phong = sc.ma_phong
     WHERE sc.ma_suat_chieu = v_suat_id AND gh.trang_thai = 'BAO_TRI' LIMIT 1;

    CALL sp_giu_ghe(v_suat_id, v_ghe_bt_id, 'Khách Bảo Trì', NULL, 15, v_ma_ve, v_kq, v_tb);
    IF v_kq <> 'LOI_NGHIEP_VU' THEN
        RAISE EXCEPTION '[Hung - Ca 2b FAIL] Ky vong LOI_NGHIEP_VU, thuc te: % (%)', v_kq, v_tb;
    END IF;
    RAISE NOTICE '[Hung - Ca 2b PASS] Da chan ghe BAO_TRI: %', v_tb;
END $$;

-- =============================================================================
-- PHAN 4: KIEM THU PROCEDURE 2 - sp_xac_nhan_thanh_toan (Tac gia: Bao)
-- =============================================================================
DO $$
DECLARE
    v_ve_con_han INTEGER;
    v_ve_qua_han INTEGER;
    v_tt         VARCHAR(30);
    v_tb         TEXT;
BEGIN
    RAISE NOTICE '=== PHAN 4: KIEM THU PROCEDURE 2 - sp_xac_nhan_thanh_toan (Bao) ===';

    SELECT v.ma_ve INTO v_ve_con_han
      FROM ve v JOIN suat_chieu sc ON sc.ma_suat_chieu = v.ma_suat_chieu
     WHERE v.trang_thai = 'DANG_GIU'
       AND v.het_han_giu > CURRENT_TIMESTAMP
       AND sc.thoi_gian_bat_dau > CURRENT_TIMESTAMP
     ORDER BY v.ma_ve LIMIT 1;

    v_tt := NULL;
    CALL sp_xac_nhan_thanh_toan(v_ve_con_han, v_tt, v_tb);
    IF v_tt <> 'DA_THANH_TOAN' THEN
        RAISE EXCEPTION '[Bao - Ca 1 FAIL] Ky vong DA_THANH_TOAN, thuc te: % (%)', v_tt, v_tb;
    END IF;
    RAISE NOTICE '[Bao - Ca 1 PASS] %', v_tb;

    SELECT v.ma_ve INTO v_ve_qua_han
      FROM ve v
     WHERE v.trang_thai = 'DANG_GIU' AND v.het_han_giu <= CURRENT_TIMESTAMP
     ORDER BY v.ma_ve LIMIT 1;

    v_tt := NULL;
    CALL sp_xac_nhan_thanh_toan(v_ve_qua_han, v_tt, v_tb);
    IF v_tt <> 'HET_HAN' THEN
        RAISE EXCEPTION '[Bao - Ca 2a FAIL] Ky vong HET_HAN, thuc te: % (%)', v_tt, v_tb;
    END IF;
    RAISE NOTICE '[Bao - Ca 2a PASS] %', v_tb;

    v_tt := NULL;
    CALL sp_xac_nhan_thanh_toan(-999, v_tt, v_tb);
    IF v_tt <> 'KHONG_TIM_THAY' THEN
        RAISE EXCEPTION '[Bao - Ca 2b FAIL] Ky vong KHONG_TIM_THAY, thuc te: % (%)', v_tt, v_tb;
    END IF;
    RAISE NOTICE '[Bao - Ca 2b PASS] %', v_tb;
END $$;

-- =============================================================================
-- PHAN 5: KIEM THU FUNCTION 2 & 3 (Tac gia: Nhuan)
-- =============================================================================
DO $$
DECLARE
    v_dem       INTEGER;
    v_doanh_thu NUMERIC;
    v_bi_chan   BOOLEAN;
BEGIN
    RAISE NOTICE '=== PHAN 5: KIEM THU FUNCTION 2 & 3 (Nhuan) ===';

    SELECT COUNT(*) INTO v_dem FROM fn_ds_ghe_trong(11);
    IF v_dem <= 0 THEN
        RAISE EXCEPTION '[Nhuan - Func2 Ca 1 FAIL] Suat 11 phai con ghe trong.';
    END IF;
    RAISE NOTICE '[Nhuan - Func2 Ca 1 PASS] Suat 11 con % ghe trong.', v_dem;

    v_bi_chan := FALSE;
    BEGIN
        PERFORM * FROM fn_ds_ghe_trong(-1);
    EXCEPTION WHEN SQLSTATE '22023' THEN
        v_bi_chan := TRUE;
        RAISE NOTICE '[Nhuan - Func2 Ca 2 PASS] Chan ma suat khong ton tai (22023).';
    END;
    IF NOT v_bi_chan THEN RAISE EXCEPTION '[Nhuan - Func2 Ca 2 FAIL]'; END IF;

    SELECT COALESCE(SUM(doanh_thu), 0) INTO v_doanh_thu FROM fn_thong_ke_doanh_thu(NULL, NULL, NULL);
    IF v_doanh_thu <= 0 THEN
        RAISE EXCEPTION '[Nhuan - Func3 Ca 1 FAIL] Tong doanh thu phai > 0.';
    END IF;
    RAISE NOTICE '[Nhuan - Func3 Ca 1 PASS] Tong doanh thu thong ke = % VND.', v_doanh_thu;

    v_bi_chan := FALSE;
    BEGIN
        PERFORM * FROM fn_thong_ke_doanh_thu(CURRENT_DATE, CURRENT_DATE - 5, NULL);
    EXCEPTION WHEN SQLSTATE '22023' THEN
        v_bi_chan := TRUE;
        RAISE NOTICE '[Nhuan - Func3 Ca 2 PASS] Chan khoang ngay khong hop le (22023).';
    END;
    IF NOT v_bi_chan THEN RAISE EXCEPTION '[Nhuan - Func3 Ca 2 FAIL]'; END IF;
END $$;

-- =============================================================================
-- PHAN 6: KIEM THU TRIGGER 2 & 3 (Tac gia: Tuan)
-- =============================================================================
DO $$
DECLARE
    v_so_log_truoc INTEGER;
    v_so_log_sau   INTEGER;
    v_suat_co_ve   INTEGER;
    v_suat_rong    INTEGER;
    v_bi_chan      BOOLEAN;
BEGIN
    RAISE NOTICE '=== PHAN 6: KIEM THU TRIGGER 2 & 3 (Tuan) ===';

    SELECT COUNT(*) INTO v_so_log_sau FROM nhat_ky_ghe WHERE hanh_dong = 'DOI_TRANG_THAI_VE';
    IF v_so_log_sau < 2 THEN
        RAISE EXCEPTION '[Tuan - Trigger2 Ca 1 FAIL] Ky vong >= 2 dong log DOI_TRANG_THAI_VE, thuc te: %', v_so_log_sau;
    END IF;
    RAISE NOTICE '[Tuan - Trigger2 Ca 1 PASS] Da ghi % dong nhat ky khi doi trang thai ve.', v_so_log_sau;

    SELECT COUNT(*) INTO v_so_log_truoc FROM nhat_ky_ghe WHERE hanh_dong = 'DOI_TRANG_THAI_GHE';
    UPDATE ghe SET trang_thai = 'BAO_TRI' WHERE ma_ghe = 1;
    UPDATE ghe SET trang_thai = 'HOAT_DONG' WHERE ma_ghe = 1;
    SELECT COUNT(*) INTO v_so_log_sau FROM nhat_ky_ghe WHERE hanh_dong = 'DOI_TRANG_THAI_GHE';
    IF v_so_log_sau <> v_so_log_truoc + 2 THEN
        RAISE EXCEPTION '[Tuan - Trigger2 Ca 2 FAIL] Khong ghi du log DOI_TRANG_THAI_GHE.';
    END IF;
    RAISE NOTICE '[Tuan - Trigger2 Ca 2 PASS] Da ghi log doi trang thai ghe truc tiep (OLD/NEW).';

    SELECT sc.ma_suat_chieu INTO v_suat_co_ve
      FROM suat_chieu sc
     WHERE EXISTS (SELECT 1 FROM ve v WHERE v.ma_suat_chieu = sc.ma_suat_chieu AND v.trang_thai IN ('DANG_GIU','DA_THANH_TOAN'))
     LIMIT 1;

    v_bi_chan := FALSE;
    BEGIN
        DELETE FROM suat_chieu WHERE ma_suat_chieu = v_suat_co_ve;
    EXCEPTION WHEN SQLSTATE '23503' THEN
        v_bi_chan := TRUE;
        RAISE NOTICE '[Tuan - Trigger3 Ca 1 PASS] Da chan xoa suat #% co ve (23503).', v_suat_co_ve;
    END;
    IF NOT v_bi_chan THEN RAISE EXCEPTION '[Tuan - Trigger3 Ca 1 FAIL]'; END IF;

    INSERT INTO suat_chieu (ma_phim, ma_phong, thoi_gian_bat_dau, thoi_gian_ket_thuc, gia_ve_co_ban, trang_thai)
    VALUES (1, 1, CURRENT_TIMESTAMP + INTERVAL '30 days', CURRENT_TIMESTAMP + INTERVAL '30 days 2 hours', 80000, 'MO_BAN')
    RETURNING ma_suat_chieu INTO v_suat_rong;

    DELETE FROM suat_chieu WHERE ma_suat_chieu = v_suat_rong;
    RAISE NOTICE '[Tuan - Trigger3 Ca 2 PASS] Cho phep xoa suat rong #% khong co ve.', v_suat_rong;
END $$;

-- =============================================================================
-- PHAN 7: KIEM THU PROCEDURE 3 - sp_don_ghe_qua_han >= 500 GHE (Tac gia: Dat)
-- =============================================================================
DO $$
DECLARE
    v_tong INTEGER;
    v_lo   INTEGER;
    v_ok   BOOLEAN := FALSE;
BEGIN
    RAISE NOTICE '=== PHAN 7: KIEM THU PROCEDURE 3 - sp_don_ghe_qua_han (Dat) ===';
    BEGIN
        CALL sp_don_ghe_qua_han(v_tong, v_lo, 0);
    EXCEPTION WHEN SQLSTATE '22023' THEN
        v_ok := TRUE;
        RAISE NOTICE '[Dat - Ca 1 PASS] Chan kich thuoc lo <= 0 (22023).';
    END;
    IF NOT v_ok THEN RAISE EXCEPTION '[Dat - Ca 1 FAIL]'; END IF;
END $$;

INSERT INTO ve (ma_suat_chieu, ma_ghe, ten_khach_hang, gia_ve, trang_thai, thoi_gian_dat, het_han_giu)
SELECT sc.ma_suat_chieu,
       g.ma_ghe,
       'Khách Test Lô Quá Hạn',
       sc.gia_ve_co_ban,
       'DANG_GIU',
       CURRENT_TIMESTAMP - INTERVAL '3 hours',
       CURRENT_TIMESTAMP - INTERVAL '1 hour'
  FROM suat_chieu sc
  JOIN ghe g ON g.ma_phong = sc.ma_phong
 WHERE sc.trang_thai = 'MO_BAN'
   AND sc.thoi_gian_bat_dau > CURRENT_TIMESTAMP
   AND g.trang_thai = 'HOAT_DONG'
   AND NOT EXISTS (
       SELECT 1 FROM ve v
        WHERE v.ma_suat_chieu = sc.ma_suat_chieu
          AND v.ma_ghe = g.ma_ghe
          AND v.trang_thai IN ('DANG_GIU', 'DA_THANH_TOAN')
   )
 LIMIT 400;

-- Goi thu tuc su dung tham so mac dinh p_kich_thuoc_lo = 100
CALL sp_don_ghe_qua_han(NULL, NULL);

DO $$
DECLARE
    v_con_lai INTEGER;
    v_het_han INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_con_lai FROM ve WHERE trang_thai = 'DANG_GIU' AND het_han_giu <= CURRENT_TIMESTAMP;
    SELECT COUNT(*) INTO v_het_han FROM ve WHERE trang_thai = 'HET_HAN';
    IF v_con_lai <> 0 THEN
        RAISE EXCEPTION '[Dat - Ca 2 FAIL] Van con % ve DANG_GIU qua han chua duoc don!', v_con_lai;
    END IF;
    IF v_het_han < 500 THEN
        RAISE EXCEPTION '[Dat - Ca 2 FAIL] Tong so ve HET_HAN phai >= 500 (thuc te: %)', v_het_han;
    END IF;
    RAISE NOTICE '[Dat - Ca 2 PASS] Da don sach ve qua han theo lo! Tong so ve HET_HAN hien co: %.', v_het_han;
END $$;
