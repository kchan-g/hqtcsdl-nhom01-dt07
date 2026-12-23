# ĐỒ ÁN HỆ QUẢN TRỊ CSDL (POSTGRESQL 18) — ĐỀ TÀI DT07: BÁN VÉ XEM PHIM

## 1. Thành viên nhóm & Phân công đối tượng CSDL
| STT | Thành viên | Đối tượng CSDL phụ trách (`-- Tac gia`) | File chính |
|---|---|---|---|
| 1 | Trang | Lược đồ 6 bảng, dữ liệu mẫu (`>=500` ghế, `>=200` giao dịch), Trigger 1 (`trg_chan_dat_ghe_loi`) | `src/01_schema.sql`, `src/02_data.sql`, `src/06_triggers.sql` |
| 2 | Hưng | Procedure 1 (`sp_giu_ghe`), hướng dẫn `README.md`, sao lưu `DT07.backup`, tổng hợp báo cáo | `src/04_procedures.sql`, `README.md`, `DT07.backup` |
| 3 | Bảo | Procedure 2 (`sp_xac_nhan_thanh_toan`), Slide & điều phối Demo | `src/04_procedures.sql` |
| 4 | Đạt | Procedure 3 (`sp_don_ghe_qua_han` dùng `LOOP` + `COMMIT` theo lô), đóng gói nộp bài | `src/04_procedures.sql` |
| 5 | Giang | `>= 6` truy vấn nghiệp vụ, `2` View (`vw_lich_chieu`, `mv_doanh_thu_phim`), Function 1 (`fn_tinh_gia_ve`) | `src/03_queries_views.sql`, `src/05_functions.sql` |
| 6 | Nhuận | Function 2 (`fn_ds_ghe_trong`), Function 3 (`fn_thong_ke_doanh_thu`) | `src/05_functions.sql` |
| 7 | Tuân | Trigger 2 (`trg_log_trang_thai_ghe`), Trigger 3 (`trg_chan_xoa_suat_ghe`), ghép `07_tests.sql` | `src/06_triggers.sql`, `src/07_tests.sql` |

---

## 2. Cấu trúc thư mục
```text
hqtcsdl-nhom01-dt07/
├── README.md
├── run_all.bat                 # Script Windows chạy tự động 01 -> 07 trên CSDL trống
└── src/
    ├── 01_schema.sql           # 6 bảng: phong_chieu, ghe, phim, suat_chieu, ve, nhat_ky_ghe
    ├── 02_data.sql             # 20 phòng, 600 ghế, 20 phim, 50 suất, 500 vé
    ├── 03_queries_views.sql    # 2 Views (1 Materialized View) + 6 truy vấn nghiệp vụ
    ├── 04_procedures.sql       # sp_giu_ghe, sp_xac_nhan_thanh_toan, sp_don_ghe_qua_han
    ├── 05_functions.sql        # fn_tinh_gia_ve, fn_ds_ghe_trong, fn_thong_ke_doanh_thu
    ├── 06_triggers.sql         # trg_chan_dat_ghe_loi, trg_log_trang_thai_ghe, trg_chan_xoa_suat_ghe
    └── 07_tests.sql            # Bộ ca kiểm thử tổng hợp (hợp lệ + vi phạm)
```

---

## 3. Hướng dẫn chạy tuần tự `01 -> 07` trên PostgreSQL 18

### Cách 1: Chạy tự động trên Windows bằng `run_all.bat`
Nhấp đúp vào `run_all.bat` (hoặc chạy trong CMD/PowerShell), nhập tên database (mặc định `dt07_ban_ve`), cổng (`5432`), user (`postgres`) và mật khẩu. Script sẽ tự động tạo CSDL trống và chạy tuần tự `01_schema.sql` → `07_tests.sql` với cờ `-v ON_ERROR_STOP=1`.

### Cách 2: Chạy thủ công bằng `psql`
```bash
# 1. Tạo CSDL trống
psql -U postgres -h localhost -p 5432 -c "DROP DATABASE IF EXISTS dt07_ban_ve WITH (FORCE);"
psql -U postgres -h localhost -p 5432 -c "CREATE DATABASE dt07_ban_ve ENCODING 'UTF8';"

# 2. Chạy tuần tự 01 -> 07
psql -U postgres -d dt07_ban_ve -v ON_ERROR_STOP=1 -f src/01_schema.sql
psql -U postgres -d dt07_ban_ve -v ON_ERROR_STOP=1 -f src/02_data.sql
psql -U postgres -d dt07_ban_ve -v ON_ERROR_STOP=1 -f src/03_queries_views.sql
psql -U postgres -d dt07_ban_ve -v ON_ERROR_STOP=1 -f src/04_procedures.sql
psql -U postgres -d dt07_ban_ve -v ON_ERROR_STOP=1 -f src/05_functions.sql
psql -U postgres -d dt07_ban_ve -v ON_ERROR_STOP=1 -f src/06_triggers.sql
psql -U postgres -d dt07_ban_ve -v ON_ERROR_STOP=1 -f src/07_tests.sql
```

---

## 4. Sao lưu (`pg_dump`) và Kiểm tra phục hồi (`pg_restore`)

### Tạo file sao lưu định dạng nén Custom (`DT07.backup`)
```bash
pg_dump -U postgres -h localhost -p 5432 -Fc -b -v -f DT07.backup dt07_ban_ve
```

### Kiểm tra phục hồi lên CSDL trống (`dt07_ban_ve_restore`)
```bash
psql -U postgres -h localhost -p 5432 -c "DROP DATABASE IF EXISTS dt07_ban_ve_restore WITH (FORCE);"
psql -U postgres -h localhost -p 5432 -c "CREATE DATABASE dt07_ban_ve_restore ENCODING 'UTF8';"
pg_restore -U postgres -h localhost -p 5432 -d dt07_ban_ve_restore -v DT07.backup
```

### Kiểm tra nhanh sau phục hồi
```bash
psql -U postgres -d dt07_ban_ve_restore -c "SELECT 've' AS bang, COUNT(*) FROM ve UNION ALL SELECT 'nhat_ky_ghe', COUNT(*) FROM nhat_ky_ghe;"
```
