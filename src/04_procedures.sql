-- =============================================================================
-- DE TAI DT07: HE THONG BAN VE XEM PHIM (POSTGRESQL 18)
-- File: src/04_procedures.sql
-- Mo ta: Tap hop 3 Stored Procedure nghiep vu (CLO2):
--        + Procedure 1 (Hung): sp_giu_ghe
--        + Procedure 2 (Bao):  sp_xac_nhan_thanh_toan (bo sung sau)
--        + Procedure 3 (Dat):  sp_don_ghe_qua_han (bo sung sau)
-- =============================================================================

SET client_encoding = 'UTF8';

-- =============================================================================
-- PROCEDURE 1: sp_giu_ghe
-- Muc dich: Giu ghe tam thoi co thoi han cho mot suat chieu. Kiem tra tinh hop le
--           cua suat chieu, ghe, tinh gia ve qua fn_tinh_gia_ve va bat loi
--           trung ghe (23505) hoac vi pham nghiep vu qua khoi EXCEPTION.
-- =============================================================================

-- Tac gia: Hung
CREATE OR REPLACE PROCEDURE sp_giu_ghe(
    IN  p_ma_suat_chieu     INTEGER,
    IN  p_ma_ghe            INTEGER,
    IN  p_ten_khach_hang    VARCHAR DEFAULT 'Khách vãng lai',
    IN  p_so_dien_thoai     VARCHAR DEFAULT NULL,
    IN  p_so_phut_giu       INTEGER DEFAULT 15,
    OUT p_ma_ve             INTEGER,
    OUT p_trang_thai_kq     VARCHAR,
    OUT p_thong_bao         TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_gia_ve        NUMERIC(12, 0);
    v_ten_khach     VARCHAR(100);
    v_trang_thai_sc suat_chieu.trang_thai%TYPE;
    v_bat_dau       suat_chieu.thoi_gian_bat_dau%TYPE;
BEGIN
    p_ma_ve := NULL;

    -- Kiem tra tham so dau vao
    IF p_ma_suat_chieu IS NULL OR p_ma_ghe IS NULL THEN
        p_trang_thai_kq := 'LOI_THAM_SO';
        p_thong_bao := 'Mã suất chiếu và mã ghế không được để trống.';
        RETURN;
    END IF;

    IF p_so_phut_giu IS NULL OR p_so_phut_giu <= 0 OR p_so_phut_giu > 120 THEN
        p_trang_thai_kq := 'LOI_THAM_SO';
        p_thong_bao := 'Thời gian giữ ghế phải nằm trong khoảng 1 đến 120 phút.';
        RETURN;
    END IF;

    v_ten_khach := COALESCE(NULLIF(BTRIM(p_ten_khach_hang), ''), 'Khách vãng lai');

    -- Kiem tra trang thai suat chieu truoc khi giu
    SELECT sc.trang_thai, sc.thoi_gian_bat_dau
      INTO v_trang_thai_sc, v_bat_dau
      FROM suat_chieu sc
     WHERE sc.ma_suat_chieu = p_ma_suat_chieu;

    IF NOT FOUND THEN
        p_trang_thai_kq := 'LOI_NGHIEP_VU';
        p_thong_bao := format('Suất chiếu #%s không tồn tại.', p_ma_suat_chieu);
        RETURN;
    END IF;

    IF v_trang_thai_sc <> 'MO_BAN' THEN
        p_trang_thai_kq := 'LOI_NGHIEP_VU';
        p_thong_bao := format('Suất chiếu #%s hiện không ở trạng thái MO_BAN (%s).', p_ma_suat_chieu, v_trang_thai_sc);
        RETURN;
    END IF;

    -- Tinh gia ve bang Function 1 (fn_tinh_gia_ve)
    v_gia_ve := fn_tinh_gia_ve(p_ma_suat_chieu, p_ma_ghe);

    -- Chen ban ghi giu ghe (Trigger trg_chan_dat_ghe_loi va uq_ve_suat_ghe_hieu_luc se kiem soat)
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
    VALUES (
        p_ma_suat_chieu,
        p_ma_ghe,
        v_ten_khach,
        p_so_dien_thoai,
        v_gia_ve,
        'DANG_GIU',
        CURRENT_TIMESTAMP,
        CURRENT_TIMESTAMP + make_interval(mins => p_so_phut_giu),
        NULL
    )
    RETURNING ma_ve INTO p_ma_ve;

    p_trang_thai_kq := 'THANH_CONG';
    p_thong_bao := format('Đã giữ ghế #%s cho suất #%s (mã vé #%s) trong %s phút, giá %s VND.',
        p_ma_ghe, p_ma_suat_chieu, p_ma_ve, p_so_phut_giu, v_gia_ve);

EXCEPTION
    WHEN unique_violation THEN
        p_ma_ve := NULL;
        p_trang_thai_kq := 'LOI_TRUNG_GHE';
        p_thong_bao := format('Ghế #%s ở suất chiếu #%s đã có người giữ hoặc đã bán.', p_ma_ghe, p_ma_suat_chieu);
    WHEN OTHERS THEN
        p_ma_ve := NULL;
        p_trang_thai_kq := 'LOI_NGHIEP_VU';
        p_thong_bao := SQLERRM;
END;
$$;

-- =============================================================================
-- PROCEDURE 2: sp_xac_nhan_thanh_toan
-- Muc dich: Xac nhan thanh toan cho ve dang DANG_GIU va con han giu.
--           Su dung tham so INOUT/OUT, khoa dong FOR UPDATE va xu ly EXCEPTION.
-- =============================================================================

-- Tac gia: Bao
CREATE OR REPLACE PROCEDURE sp_xac_nhan_thanh_toan(
    IN    p_ma_ve       INTEGER,
    INOUT p_trang_thai  VARCHAR DEFAULT NULL,
    OUT   p_thong_bao   TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ve RECORD;
BEGIN
    IF p_ma_ve IS NULL THEN
        p_trang_thai := 'LOI_THAM_SO';
        p_thong_bao := 'Mã vé không được để trống.';
        RETURN;
    END IF;

    -- Khoa ban ghi ve de tranh tranh chap thanh toan dong thoi
    SELECT v.ma_ve, v.trang_thai, v.het_han_giu, v.gia_ve
      INTO v_ve
      FROM ve v
     WHERE v.ma_ve = p_ma_ve
       FOR UPDATE;

    IF NOT FOUND THEN
        p_trang_thai := 'KHONG_TIM_THAY';
        p_thong_bao := format('Không tìm thấy vé #%s.', p_ma_ve);
        RETURN;
    END IF;

    IF v_ve.trang_thai <> 'DANG_GIU' THEN
        p_trang_thai := v_ve.trang_thai;
        p_thong_bao := format('Vé #%s đang ở trạng thái %s, không thể xác nhận thanh toán.', p_ma_ve, v_ve.trang_thai);
        RETURN;
    END IF;

    -- Neu ve da qua han giu -> cap nhat thanh HET_HAN va tu choi thanh toan
    IF v_ve.het_han_giu IS NULL OR v_ve.het_han_giu <= CURRENT_TIMESTAMP THEN
        UPDATE ve
           SET trang_thai = 'HET_HAN'
         WHERE ma_ve = p_ma_ve;

        p_trang_thai := 'HET_HAN';
        p_thong_bao := format('Vé #%s đã quá hạn giữ ghế, hệ thống đã chuyển sang HET_HAN.', p_ma_ve);
        RETURN;
    END IF;

    -- Hop le -> cap nhat sang DA_THANH_TOAN
    UPDATE ve
       SET trang_thai = 'DA_THANH_TOAN',
           het_han_giu = NULL,
           thoi_gian_thanh_toan = CURRENT_TIMESTAMP
     WHERE ma_ve = p_ma_ve;

    p_trang_thai := 'DA_THANH_TOAN';
    p_thong_bao := format('Xác nhận thanh toán thành công vé #%s (%s VND).', p_ma_ve, v_ve.gia_ve);

EXCEPTION
    WHEN OTHERS THEN
        p_trang_thai := 'LOI_NGHIEP_VU';
        p_thong_bao := SQLERRM;
END;
$$;
