-- =============================================================================
-- DE TAI DT07: HE THONG BAN VE XEM PHIM (POSTGRESQL 18)
-- File: src/test_trang.sql (File nhap ca kiem thu cua Trang de ghep vao 07_tests.sql)
-- Tac gia: Trang
-- Mo ta: Kiem thu Trigger 1 (trg_chan_dat_ghe_loi) voi 2 nhom ca kiem thu:
--        + Ca 1 (Hop le): Dat ve ghe HOAT_DONG cho suat chieu chua bat dau -> Thanh cong
--        + Ca 2 (Vi pham): Dat ghe BAO_TRI, dat suat chieu qua gio, UPDATE sang ghe BAO_TRI -> Bi chan
-- =============================================================================

SET client_encoding = 'UTF8';

DO $$
BEGIN
    RAISE NOTICE '=== BAT DAU KIEM THU TRIGGER 1: trg_chan_dat_ghe_loi (Tac gia: Trang) ===';
END $$;

-- -----------------------------------------------------------------------------
-- CA 1 (HOP LE): Dat ve cho ghe dang HOAT_DONG va suat chieu chua bat dau
-- Ky vong: INSERT va UPDATE hop le deu thanh cong.
-- -----------------------------------------------------------------------------
DO $$
DECLARE
    v_ma_suat_chieu suat_chieu.ma_suat_chieu%TYPE;
    v_ma_ghe        ghe.ma_ghe%TYPE;
    v_gia_ve        suat_chieu.gia_ve_co_ban%TYPE;
    v_ma_ve_moi     ve.ma_ve%TYPE;
BEGIN
    SELECT sc.ma_suat_chieu, g.ma_ghe, sc.gia_ve_co_ban
      INTO v_ma_suat_chieu, v_ma_ghe, v_gia_ve
      FROM suat_chieu sc
      JOIN ghe g ON g.ma_phong = sc.ma_phong
     WHERE sc.thoi_gian_bat_dau > CURRENT_TIMESTAMP
       AND sc.trang_thai = 'MO_BAN'
       AND g.trang_thai = 'HOAT_DONG'
       AND NOT EXISTS (
           SELECT 1
             FROM ve v
            WHERE v.ma_suat_chieu = sc.ma_suat_chieu
              AND v.ma_ghe = g.ma_ghe
              AND v.trang_thai IN ('DANG_GIU', 'DA_THANH_TOAN')
       )
     ORDER BY sc.ma_suat_chieu, g.ma_ghe
     LIMIT 1;

    IF v_ma_suat_chieu IS NULL THEN
        RAISE EXCEPTION '[Ca 1 - FAIL] Khong tim thay ghe trong hop le de kiem thu.';
    END IF;

    INSERT INTO ve (ma_suat_chieu, ma_ghe, ten_khach_hang, so_dien_thoai, gia_ve, trang_thai, het_han_giu)
    VALUES (
        v_ma_suat_chieu,
        v_ma_ghe,
        'Nguyễn Thị Trang (Test Ca 1)',
        '0901234567',
        v_gia_ve,
        'DANG_GIU',
        CURRENT_TIMESTAMP + INTERVAL '15 minutes'
    )
    RETURNING ma_ve INTO v_ma_ve_moi;

    -- Kiem tra UPDATE hop le tren ve vua tao
    UPDATE ve
       SET ten_khach_hang = 'Nguyễn Thị Trang (Đã cập nhật)'
     WHERE ma_ve = v_ma_ve_moi;

    RAISE NOTICE '[Ca 1 - PASS] Dat va cap nhat ve hop le thanh cong (ma_ve=%, ma_suat_chieu=%, ma_ghe=%).',
        v_ma_ve_moi, v_ma_suat_chieu, v_ma_ghe;
END $$;

-- -----------------------------------------------------------------------------
-- CA 2 (VI PHAM): Thu dat ghe BAO_TRI, suat chieu qua gio va UPDATE sang ghe BAO_TRI
-- Ky vong: Trigger trg_chan_dat_ghe_loi phat sinh loi va duoc khoi EXCEPTION bat lai.
-- -----------------------------------------------------------------------------

-- Ca 2a: Dat ve cho ghe dang o trang thai BAO_TRI
DO $$
DECLARE
    v_ma_suat_chieu suat_chieu.ma_suat_chieu%TYPE;
    v_ma_ghe_loi    ghe.ma_ghe%TYPE;
    v_gia_ve        suat_chieu.gia_ve_co_ban%TYPE;
    v_bi_chan       BOOLEAN := FALSE;
BEGIN
    SELECT sc.ma_suat_chieu, g.ma_ghe, sc.gia_ve_co_ban
      INTO v_ma_suat_chieu, v_ma_ghe_loi, v_gia_ve
      FROM suat_chieu sc
      JOIN ghe g ON g.ma_phong = sc.ma_phong
     WHERE sc.thoi_gian_bat_dau > CURRENT_TIMESTAMP
       AND sc.trang_thai = 'MO_BAN'
       AND g.trang_thai = 'BAO_TRI'
     ORDER BY sc.ma_suat_chieu, g.ma_ghe
     LIMIT 1;

    IF v_ma_suat_chieu IS NULL THEN
        RAISE EXCEPTION '[Ca 2a - FAIL] Khong tim thay ghe BAO_TRI de kiem thu.';
    END IF;

    BEGIN
        INSERT INTO ve (ma_suat_chieu, ma_ghe, ten_khach_hang, gia_ve, trang_thai, het_han_giu)
        VALUES (
            v_ma_suat_chieu,
            v_ma_ghe_loi,
            'Khách Test Bảo Trì',
            v_gia_ve,
            'DANG_GIU',
            CURRENT_TIMESTAMP + INTERVAL '15 minutes'
        );
    EXCEPTION
        WHEN OTHERS THEN
            v_bi_chan := TRUE;
            RAISE NOTICE '[Ca 2a - PASS] Da chan dat ghe BAO_TRI (ma_ghe=%). Thong bao: %',
                v_ma_ghe_loi, SQLERRM;
    END;

    IF NOT v_bi_chan THEN
        RAISE EXCEPTION '[Ca 2a - FAIL] Trigger khong chan duoc ghe BAO_TRI!';
    END IF;
END $$;

-- Ca 2b: Dat ve cho suat chieu da qua gio bat dau
DO $$
DECLARE
    v_ma_suat_qua_gio suat_chieu.ma_suat_chieu%TYPE;
    v_ma_ghe          ghe.ma_ghe%TYPE;
    v_gia_ve          suat_chieu.gia_ve_co_ban%TYPE;
    v_bi_chan         BOOLEAN := FALSE;
BEGIN
    SELECT sc.ma_suat_chieu, g.ma_ghe, sc.gia_ve_co_ban
      INTO v_ma_suat_qua_gio, v_ma_ghe, v_gia_ve
      FROM suat_chieu sc
      JOIN ghe g ON g.ma_phong = sc.ma_phong
     WHERE sc.thoi_gian_bat_dau <= CURRENT_TIMESTAMP
       AND g.trang_thai = 'HOAT_DONG'
       AND NOT EXISTS (
           SELECT 1
             FROM ve v
            WHERE v.ma_suat_chieu = sc.ma_suat_chieu
              AND v.ma_ghe = g.ma_ghe
              AND v.trang_thai IN ('DANG_GIU', 'DA_THANH_TOAN')
       )
     ORDER BY sc.ma_suat_chieu, g.ma_ghe
     LIMIT 1;

    IF v_ma_suat_qua_gio IS NULL THEN
        RAISE EXCEPTION '[Ca 2b - FAIL] Khong tim thay suat chieu qua gio de kiem thu.';
    END IF;

    BEGIN
        INSERT INTO ve (ma_suat_chieu, ma_ghe, ten_khach_hang, gia_ve, trang_thai, het_han_giu)
        VALUES (
            v_ma_suat_qua_gio,
            v_ma_ghe,
            'Khách Test Quá Giờ',
            v_gia_ve,
            'DANG_GIU',
            CURRENT_TIMESTAMP + INTERVAL '15 minutes'
        );
    EXCEPTION
        WHEN OTHERS THEN
            v_bi_chan := TRUE;
            RAISE NOTICE '[Ca 2b - PASS] Da chan dat suat chieu qua gio (ma_suat_chieu=%). Thong bao: %',
                v_ma_suat_qua_gio, SQLERRM;
    END;

    IF NOT v_bi_chan THEN
        RAISE EXCEPTION '[Ca 2b - FAIL] Trigger khong chan duoc suat chieu da qua gio!';
    END IF;
END $$;

-- Ca 2c: Thu UPDATE ve hop le sang ghe dang BAO_TRI (bao phu truong hop BEFORE UPDATE)
DO $$
DECLARE
    v_ma_ve         ve.ma_ve%TYPE;
    v_ma_ghe_bao_tri ghe.ma_ghe%TYPE;
    v_bi_chan       BOOLEAN := FALSE;
BEGIN
    SELECT v.ma_ve, g_bt.ma_ghe
      INTO v_ma_ve, v_ma_ghe_bao_tri
      FROM ve v
      JOIN suat_chieu sc ON sc.ma_suat_chieu = v.ma_suat_chieu
      JOIN ghe g_bt ON g_bt.ma_phong = sc.ma_phong AND g_bt.trang_thai = 'BAO_TRI'
     WHERE v.trang_thai = 'DANG_GIU'
       AND sc.thoi_gian_bat_dau > CURRENT_TIMESTAMP
     ORDER BY v.ma_ve
     LIMIT 1;

    IF v_ma_ve IS NULL THEN
        RAISE EXCEPTION '[Ca 2c - FAIL] Khong tim thay ve phu hop de test UPDATE sang ghe BAO_TRI.';
    END IF;

    BEGIN
        UPDATE ve
           SET ma_ghe = v_ma_ghe_bao_tri
         WHERE ma_ve = v_ma_ve;
    EXCEPTION
        WHEN OTHERS THEN
            v_bi_chan := TRUE;
            RAISE NOTICE '[Ca 2c - PASS] Da chan UPDATE ve (ma_ve=%) sang ghe BAO_TRI (ma_ghe=%). Thong bao: %',
                v_ma_ve, v_ma_ghe_bao_tri, SQLERRM;
    END;

    IF NOT v_bi_chan THEN
        RAISE EXCEPTION '[Ca 2c - FAIL] Trigger khong chan duoc UPDATE sang ghe BAO_TRI!';
    END IF;
END $$;

DO $$
BEGIN
    RAISE NOTICE '=== KET THUC KIEM THU TRIGGER 1 ===';
END $$;
