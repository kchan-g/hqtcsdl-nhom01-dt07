-- 4.3.1 | Hàm báo giá, không thực hiện giữ ghế. STABLE vì đọc hai bảng.
-- Hệ số cuối tuần là tham số đề xuất, mặc định 1 để khớp toàn bộ 02_data.sql.
-- Tac gia: Ngô Hương Giang
CREATE OR REPLACE FUNCTION fn_tinh_gia_ve(
    p_ma_suat_chieu integer, p_ma_ghe integer, p_he_so_cuoi_tuan numeric DEFAULT 1
) RETURNS numeric LANGUAGE plpgsql STABLE AS $$
DECLARE
    gia numeric;
    loai text;
    thu integer;
BEGIN
    IF p_ma_suat_chieu IS NULL OR p_ma_ghe IS NULL OR p_he_so_cuoi_tuan IS NULL
       OR p_he_so_cuoi_tuan <= 0 OR p_he_so_cuoi_tuan >= 'Infinity'::numeric THEN
        RAISE EXCEPTION 'Thiếu mã hoặc hệ số không hợp lệ' USING ERRCODE='22023';
    END IF;
    SELECT s.gia_ve_co_ban, g.loai_ghe,
           EXTRACT(ISODOW FROM s.thoi_gian_bat_dau AT TIME ZONE 'Asia/Ho_Chi_Minh')
    INTO gia, loai, thu
    FROM suat_chieu s JOIN ghe g USING (ma_phong)
    WHERE s.ma_suat_chieu=p_ma_suat_chieu AND g.ma_ghe=p_ma_ghe;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Mã không tồn tại hoặc ghế khác phòng của suất chiếu' USING ERRCODE='22023';
    END IF;
    RETURN ROUND(gia * CASE loai WHEN 'THUONG' THEN 1 WHEN 'VIP' THEN 1.25 WHEN 'DOI' THEN 1.8 END
                     * CASE WHEN thu IN (6,7) THEN p_he_so_cuoi_tuan ELSE 1 END, 0);
END;
$$;

-- =============================================================================
-- 4.3.2 | FUNCTION 2: fn_ds_ghe_trong
-- Muc dich: Liet ke danh sach ghe trong co the dat ngay theo ma suat chieu
--           (RETURNS TABLE, STABLE), kem don gia du kien tu fn_tinh_gia_ve.
-- =============================================================================
-- Tac gia: Nhuan
CREATE OR REPLACE FUNCTION fn_ds_ghe_trong(
    p_ma_suat_chieu INTEGER
)
RETURNS TABLE (
    ma_ghe      INTEGER,
    hang_ghe    VARCHAR,
    so_ghe      INTEGER,
    loai_ghe    VARCHAR,
    gia_du_kien NUMERIC
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_ma_phong  suat_chieu.ma_phong%TYPE;
    v_trang_thai suat_chieu.trang_thai%TYPE;
BEGIN
    IF p_ma_suat_chieu IS NULL THEN
        RAISE EXCEPTION 'Mã suất chiếu không được để trống.'
            USING ERRCODE = '22023';
    END IF;

    SELECT sc.ma_phong, sc.trang_thai
      INTO v_ma_phong, v_trang_thai
      FROM suat_chieu sc
     WHERE sc.ma_suat_chieu = p_ma_suat_chieu;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Suất chiếu #% không tồn tại.', p_ma_suat_chieu
            USING ERRCODE = '22023';
    END IF;

    IF v_trang_thai = 'DA_HUY' THEN
        RAISE EXCEPTION 'Suất chiếu #% đã bị hủy, không có ghế mở bán.', p_ma_suat_chieu
            USING ERRCODE = '22023';
    END IF;

    RETURN QUERY
    SELECT g.ma_ghe,
           g.hang_ghe,
           g.so_ghe,
           g.loai_ghe,
           fn_tinh_gia_ve(p_ma_suat_chieu, g.ma_ghe) AS gia_du_kien
      FROM ghe g
     WHERE g.ma_phong = v_ma_phong
       AND g.trang_thai = 'HOAT_DONG'
       AND NOT EXISTS (
           SELECT 1
             FROM ve v
            WHERE v.ma_suat_chieu = p_ma_suat_chieu
              AND v.ma_ghe = g.ma_ghe
              AND v.trang_thai IN ('DANG_GIU', 'DA_THANH_TOAN')
       )
     ORDER BY g.hang_ghe, g.so_ghe;
END;
$$;
