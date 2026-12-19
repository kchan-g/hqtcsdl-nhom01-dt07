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
