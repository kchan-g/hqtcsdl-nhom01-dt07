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

-- =============================================================================
-- 4.3.3 | FUNCTION 3: fn_thong_ke_doanh_thu
-- Muc dich: Thong ke doanh thu (DA_THANH_TOAN) va ty le lap day phong chieu
--           theo khoang ngay chieu va/hoac ma phim.
-- =============================================================================
-- Tac gia: Nhuan
CREATE OR REPLACE FUNCTION fn_thong_ke_doanh_thu(
    p_tu_ngay   DATE DEFAULT NULL,
    p_den_ngay  DATE DEFAULT NULL,
    p_ma_phim   INTEGER DEFAULT NULL
)
RETURNS TABLE (
    ma_phim         INTEGER,
    ten_phim        VARCHAR,
    so_suat_chieu   BIGINT,
    tong_suc_chua   BIGINT,
    so_ve_ban       BIGINT,
    ty_le_lap_day   NUMERIC,
    doanh_thu       NUMERIC
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF p_tu_ngay IS NOT NULL AND p_den_ngay IS NOT NULL AND p_tu_ngay > p_den_ngay THEN
        RAISE EXCEPTION 'Khoảng ngày không hợp lệ: từ ngày (%) lớn hơn đến ngày (%).', p_tu_ngay, p_den_ngay
            USING ERRCODE = '22023';
    END IF;

    IF p_ma_phim IS NOT NULL AND NOT EXISTS (SELECT 1 FROM phim p WHERE p.ma_phim = p_ma_phim) THEN
        RAISE EXCEPTION 'Mã phim #% không tồn tại.', p_ma_phim
            USING ERRCODE = '22023';
    END IF;

    RETURN QUERY
    WITH suat_hop_le AS (
        SELECT sc.ma_suat_chieu,
               sc.ma_phim,
               pc.suc_chua
          FROM suat_chieu sc
          JOIN phong_chieu pc ON pc.ma_phong = sc.ma_phong
         WHERE sc.trang_thai <> 'DA_HUY'
           AND (p_ma_phim IS NULL OR sc.ma_phim = p_ma_phim)
           AND (p_tu_ngay IS NULL OR (sc.thoi_gian_bat_dau AT TIME ZONE 'Asia/Ho_Chi_Minh')::DATE >= p_tu_ngay)
           AND (p_den_ngay IS NULL OR (sc.thoi_gian_bat_dau AT TIME ZONE 'Asia/Ho_Chi_Minh')::DATE <= p_den_ngay)
    ),
    ve_da_ban AS (
        SELECT v.ma_suat_chieu,
               COUNT(*) AS so_ve,
               COALESCE(SUM(v.gia_ve), 0) AS tong_tien
          FROM ve v
         WHERE v.trang_thai = 'DA_THANH_TOAN'
         GROUP BY v.ma_suat_chieu
    )
    SELECT p.ma_phim,
           p.ten_phim,
           COUNT(sh.ma_suat_chieu)::BIGINT AS so_suat_chieu,
           COALESCE(SUM(sh.suc_chua), 0)::BIGINT AS tong_suc_chua,
           COALESCE(SUM(vb.so_ve), 0)::BIGINT AS so_ve_ban,
           COALESCE(
               ROUND(SUM(vb.so_ve) * 100.0 / NULLIF(SUM(sh.suc_chua), 0), 2),
               0.00
           ) AS ty_le_lap_day,
           COALESCE(SUM(vb.tong_tien), 0)::NUMERIC AS doanh_thu
      FROM phim p
      LEFT JOIN suat_hop_le sh ON sh.ma_phim = p.ma_phim
      LEFT JOIN ve_da_ban vb ON vb.ma_suat_chieu = sh.ma_suat_chieu
     WHERE (p_ma_phim IS NULL OR p.ma_phim = p_ma_phim)
     GROUP BY p.ma_phim, p.ten_phim
     ORDER BY doanh_thu DESC, p.ma_phim;
END;
$$;
