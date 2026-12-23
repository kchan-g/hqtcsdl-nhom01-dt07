-- =============================================================================
-- DE TAI DT07: HE THONG BAN VE XEM PHIM (POSTGRESQL 18)
-- File: src/06_triggers.sql
-- Mo ta: Tap hop cac trigger nghiep vu (CLO4).
--        + Trigger 1 (Trang): trg_chan_dat_ghe_loi (BEFORE INSERT OR UPDATE ON ve)
--        + Trigger 2 (Tuan):  trg_log_trang_thai_ghe (AFTER UPDATE ON ve, ghe)
--        + Trigger 3 (Tuan):  trg_chan_xoa_suat_ghe (BEFORE DELETE ON suat_chieu, ghe)
-- =============================================================================

SET client_encoding = 'UTF8';

-- =============================================================================
-- TRIGGER 1: trg_chan_dat_ghe_loi
-- Muc dich: Chan dat hoac cap nhat ve khi ghe dang BAO_TRI, ghe khong thuoc phong
--           cua suat chieu, hoac suat chieu da qua gio bat dau.
-- =============================================================================

-- Tac gia: Trang
CREATE OR REPLACE FUNCTION fn_chan_dat_ghe_loi()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai_ghe    ghe.trang_thai%TYPE;
    v_ma_phong_ghe      ghe.ma_phong%TYPE;
    v_hang_ghe          ghe.hang_ghe%TYPE;
    v_so_ghe            ghe.so_ghe%TYPE;
    v_ma_phong_suat     suat_chieu.ma_phong%TYPE;
    v_thoi_gian_bat_dau suat_chieu.thoi_gian_bat_dau%TYPE;
    v_trang_thai_suat   suat_chieu.trang_thai%TYPE;
BEGIN
    -- Cho phep he thong cap nhat giai phong/huy ve DANG_GIU qua han (sp_don_ghe_qua_han)
    -- ma khong bi chan neu khong thay doi ghe hay suat chieu.
    IF TG_OP = 'UPDATE'
       AND OLD.trang_thai = 'DANG_GIU'
       AND NEW.trang_thai IN ('HET_HAN', 'DA_HUY')
       AND NEW.ma_ghe = OLD.ma_ghe
       AND NEW.ma_suat_chieu = OLD.ma_suat_chieu THEN
        RETURN NEW;
    END IF;

    -- Lay thong tin ghe
    SELECT g.trang_thai, g.ma_phong, g.hang_ghe, g.so_ghe
      INTO v_trang_thai_ghe, v_ma_phong_ghe, v_hang_ghe, v_so_ghe
      FROM ghe g
     WHERE g.ma_ghe = NEW.ma_ghe;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Không thể đặt hoặc cập nhật vé: Mã ghế % không tồn tại.', NEW.ma_ghe;
    END IF;

    -- Quy tac 1: Chan ghe dang o trang thai BAO_TRI
    IF v_trang_thai_ghe = 'BAO_TRI' THEN
        RAISE EXCEPTION 'Không thể đặt hoặc cập nhật vé: Ghế % (hàng %, số %) đang ở trạng thái BAO_TRI.',
            NEW.ma_ghe, v_hang_ghe, v_so_ghe;
    END IF;

    -- Lay thong tin suat chieu
    SELECT sc.ma_phong, sc.thoi_gian_bat_dau, sc.trang_thai
      INTO v_ma_phong_suat, v_thoi_gian_bat_dau, v_trang_thai_suat
      FROM suat_chieu sc
     WHERE sc.ma_suat_chieu = NEW.ma_suat_chieu;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Không thể đặt hoặc cập nhật vé: Mã suất chiếu % không tồn tại.', NEW.ma_suat_chieu;
    END IF;

    -- Kiem tra ghe phai thuoc dung phong chieu cua suat chieu
    IF v_ma_phong_ghe <> v_ma_phong_suat THEN
        RAISE EXCEPTION 'Không thể đặt hoặc cập nhật vé: Ghế % (phòng %) không thuộc phòng chiếu % của suất chiếu %.',
            NEW.ma_ghe, v_ma_phong_ghe, v_ma_phong_suat, NEW.ma_suat_chieu;
    END IF;

    -- Chan neu suat chieu da bi huy
    IF v_trang_thai_suat = 'DA_HUY' THEN
        RAISE EXCEPTION 'Không thể đặt hoặc cập nhật vé: Suất chiếu % đã bị hủy.', NEW.ma_suat_chieu;
    END IF;

    -- Quy tac 2: Chan dat/cap nhat ve neu suat chieu da qua gio bat dau
    IF v_thoi_gian_bat_dau <= CURRENT_TIMESTAMP THEN
        RAISE EXCEPTION 'Không thể đặt hoặc cập nhật vé: Suất chiếu % đã quá giờ bắt đầu (%).',
            NEW.ma_suat_chieu, TO_CHAR(v_thoi_gian_bat_dau, 'YYYY-MM-DD HH24:MI:SS');
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_chan_dat_ghe_loi ON ve;

-- Tac gia: Trang
CREATE TRIGGER trg_chan_dat_ghe_loi
    BEFORE INSERT OR UPDATE ON ve
    FOR EACH ROW
    EXECUTE FUNCTION fn_chan_dat_ghe_loi();

-- =============================================================================
-- TRIGGER 2: trg_log_trang_thai_ghe
-- Muc dich: Tu dong ghi nhat ky lich su moi khi trang thai ve hoac trang thai
--           ghe trong phong chieu thay doi (su dung OLD/NEW).
-- =============================================================================

-- Tac gia: Tuan
CREATE OR REPLACE FUNCTION fn_log_trang_thai_ghe()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_TABLE_NAME = 've' THEN
        IF OLD.trang_thai IS DISTINCT FROM NEW.trang_thai THEN
            INSERT INTO nhat_ky_ghe (
                ma_ve,
                ma_ghe,
                ma_suat_chieu,
                trang_thai_cu,
                trang_thai_moi,
                hanh_dong,
                ghi_chu
            )
            VALUES (
                NEW.ma_ve,
                NEW.ma_ghe,
                NEW.ma_suat_chieu,
                OLD.trang_thai,
                NEW.trang_thai,
                'DOI_TRANG_THAI_VE',
                format('Vé #%s: %s -> %s', NEW.ma_ve, OLD.trang_thai, NEW.trang_thai)
            );
        END IF;
    ELSIF TG_TABLE_NAME = 'ghe' THEN
        IF OLD.trang_thai IS DISTINCT FROM NEW.trang_thai THEN
            INSERT INTO nhat_ky_ghe (
                ma_ve,
                ma_ghe,
                ma_suat_chieu,
                trang_thai_cu,
                trang_thai_moi,
                hanh_dong,
                ghi_chu
            )
            VALUES (
                NULL,
                NEW.ma_ghe,
                NULL,
                OLD.trang_thai,
                NEW.trang_thai,
                'DOI_TRANG_THAI_GHE',
                format('Ghế #%s (%s%s): %s -> %s', NEW.ma_ghe, NEW.hang_ghe, NEW.so_ghe, OLD.trang_thai, NEW.trang_thai)
            );
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_log_trang_thai_ghe ON ve;
-- Tac gia: Tuan
CREATE TRIGGER trg_log_trang_thai_ghe
    AFTER UPDATE OF trang_thai ON ve
    FOR EACH ROW
    EXECUTE FUNCTION fn_log_trang_thai_ghe();

DROP TRIGGER IF EXISTS trg_log_trang_thai_ghe_phong ON ghe;
-- Tac gia: Tuan
CREATE TRIGGER trg_log_trang_thai_ghe_phong
    AFTER UPDATE OF trang_thai ON ghe
    FOR EACH ROW
    EXECUTE FUNCTION fn_log_trang_thai_ghe();

-- =============================================================================
-- TRIGGER 3: trg_chan_xoa_suat_ghe
-- Muc dich: Chan hanh vi DELETE tren suat_chieu hoac ghe neu da phat sinh ve
--           dang giu (DANG_GIU) hoac da thanh toan (DA_THANH_TOAN).
-- =============================================================================

-- Tac gia: Tuan
CREATE OR REPLACE FUNCTION fn_chan_xoa_suat_ghe()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_so_ve INTEGER;
BEGIN
    IF TG_TABLE_NAME = 'suat_chieu' THEN
        SELECT COUNT(*)
          INTO v_so_ve
          FROM ve v
         WHERE v.ma_suat_chieu = OLD.ma_suat_chieu
           AND v.trang_thai IN ('DANG_GIU', 'DA_THANH_TOAN');

        IF v_so_ve > 0 THEN
            RAISE EXCEPTION 'Không thể xóa suất chiếu #%: đang có % vé đã thanh toán hoặc đang giữ.',
                OLD.ma_suat_chieu, v_so_ve
                USING ERRCODE = '23503';
        END IF;
    ELSIF TG_TABLE_NAME = 'ghe' THEN
        SELECT COUNT(*)
          INTO v_so_ve
          FROM ve v
         WHERE v.ma_ghe = OLD.ma_ghe
           AND v.trang_thai IN ('DANG_GIU', 'DA_THANH_TOAN');

        IF v_so_ve > 0 THEN
            RAISE EXCEPTION 'Không thể xóa ghế #% (% %): đang có % vé đã thanh toán hoặc đang giữ.',
                OLD.ma_ghe, OLD.hang_ghe, OLD.so_ghe, v_so_ve
                USING ERRCODE = '23503';
        END IF;
    END IF;

    RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trg_chan_xoa_suat_ghe ON suat_chieu;
-- Tac gia: Tuan
CREATE TRIGGER trg_chan_xoa_suat_ghe
    BEFORE DELETE ON suat_chieu
    FOR EACH ROW
    EXECUTE FUNCTION fn_chan_xoa_suat_ghe();

DROP TRIGGER IF EXISTS trg_chan_xoa_ghe_co_ve ON ghe;
-- Tac gia: Tuan
CREATE TRIGGER trg_chan_xoa_ghe_co_ve
    BEFORE DELETE ON ghe
    FOR EACH ROW
    EXECUTE FUNCTION fn_chan_xoa_suat_ghe();
