@echo off
setlocal EnableExtensions
chcp 65001 >nul
set "PGCLIENTENCODING=UTF8"

title DT07 - Khoi tao va chay tuan tu CSDL PostgreSQL 18

echo ============================================================================
echo   DE TAI DT07: BAN VE XEM PHIM - CHAY TUAN TU SCRIPT POSTGRESQL 18
echo ============================================================================
echo.

:: 1. Tu dong tim psql.exe
set "PSQL_EXE="

where psql >nul 2>&1
if %errorlevel%==0 (
    for /f "delims=" %%I in ('where psql') do (
        if not defined PSQL_EXE set "PSQL_EXE=%%I"
    )
)

if not defined PSQL_EXE if exist "C:\Program Files\PostgreSQL\18\bin\psql.exe" set "PSQL_EXE=C:\Program Files\PostgreSQL\18\bin\psql.exe"
if not defined PSQL_EXE if exist "D:\PostgreSQL\bin\psql.exe" set "PSQL_EXE=D:\PostgreSQL\bin\psql.exe"
if not defined PSQL_EXE if exist "D:\PostgreSQL\18\bin\psql.exe" set "PSQL_EXE=D:\PostgreSQL\18\bin\psql.exe"
if not defined PSQL_EXE if exist "C:\Program Files\PostgreSQL\17\bin\psql.exe" set "PSQL_EXE=C:\Program Files\PostgreSQL\17\bin\psql.exe"

:: Thu tim tu dich vu PostgreSQL dang chay tren Windows
if not defined PSQL_EXE (
    for /f "delims=" %%I in ('powershell -NoProfile -Command "$s = (Get-CimInstance Win32_Service | Where-Object { $_.Name -like 'postgresql*' } | Select-Object -First 1).PathName; if ($s -match '([^\x22]+pg_ctl\.exe)') { $p = Join-Path (Split-Path $matches[1]) 'psql.exe'; if (Test-Path $p) { $p } }" 2^>nul') do (
        set "PSQL_EXE=%%I"
    )
)

if not defined PSQL_EXE (
    echo [CANH BAO] Khong tu tim thay psql.exe.
    set /p "PSQL_EXE=Vui long dan duong dan toi file psql.exe (vi du C:\Program Files\PostgreSQL\18\bin\psql.exe): "
    set "PSQL_EXE=%PSQL_EXE:"=%"
)

if not exist "%PSQL_EXE%" (
    echo [LOI] Khong tim thay file: "%PSQL_EXE%"
    echo Vui long kiem tra lai cai dat PostgreSQL 18.
    pause
    exit /b 1
)

echo [OK] Da tim thay psql: "%PSQL_EXE%"
echo.

:: 2. Thiet lap thong tin ket noi
set "DB_HOST=localhost"
set "DB_PORT=5432"
set "DB_USER=postgres"
set "DB_NAME=dt07_ban_ve"

set /p "INPUT_DB=Nhap ten CSDL muon tao moi/reset (Enter = dt07_ban_ve): "
if not "%INPUT_DB%"=="" set "DB_NAME=%INPUT_DB%"

set /p "INPUT_PORT=Nhap cong PostgreSQL (Enter = 5432): "
if not "%INPUT_PORT%"=="" set "DB_PORT=%INPUT_PORT%"

set /p "INPUT_USER=Nhap ten user PostgreSQL (Enter = postgres): "
if not "%INPUT_USER%"=="" set "DB_USER=%INPUT_USER%"

:: Doc mat khau an qua PowerShell (khong hien ra man hinh)
for /f "delims=" %%P in ('powershell -NoProfile -Command "$s = Read-Host 'Nhap mat khau PostgreSQL (khong hien ky tu)' -AsSecureString; [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s))"') do (
    set "PGPASSWORD=%%P"
)

echo.
echo [1/3] Dang kiem tra ket noi toi PostgreSQL (%DB_HOST%:%DB_PORT%, user=%DB_USER%)...
"%PSQL_EXE%" -U "%DB_USER%" -h "%DB_HOST%" -p "%DB_PORT%" -d postgres -w -c "SELECT version();" >nul 2>&1
if errorlevel 1 (
    echo [LOI] Khong the ket noi PostgreSQL!
    echo Hay kiem tra lai: dich vu PostgreSQL da bat chua, dung cong %DB_PORT% va mat khau chua?
    pause
    exit /b 1
)
echo [OK] Ket noi thanh cong.
echo.

:: 3. Xoa va tao lai CSDL trong de chay sach tu dau
echo [2/3] Dang tao lai CSDL trong "%DB_NAME%"...
"%PSQL_EXE%" -U "%DB_USER%" -h "%DB_HOST%" -p "%DB_PORT%" -d postgres -w -v ON_ERROR_STOP=1 -c "DROP DATABASE IF EXISTS %DB_NAME% WITH (FORCE);"
if errorlevel 1 (
    echo [LOI] Khong xoa duoc CSDL "%DB_NAME%".
    pause
    exit /b 1
)

"%PSQL_EXE%" -U "%DB_USER%" -h "%DB_HOST%" -p "%DB_PORT%" -d postgres -w -v ON_ERROR_STOP=1 -c "CREATE DATABASE %DB_NAME% ENCODING 'UTF8';"
if errorlevel 1 (
    echo [LOI] Khong tao duoc CSDL "%DB_NAME%".
    pause
    exit /b 1
)
echo [OK] Da tao CSDL trong "%DB_NAME%".
echo.

:: 4. Chay tuan tu cac file trong src/ tu 01 den 07
echo [3/3] Dang chay tuan tu cac file SQL trong thu muc src\ ...
echo.

for %%F in (
    "src\01_schema.sql"
    "src\02_data.sql"
    "src\03_queries_views.sql"
    "src\04_procedures.sql"
    "src\05_functions.sql"
    "src\06_triggers.sql"
    "src\07_tests.sql"
) do (
    if exist "%~dp0%%~F" (
        echo ----------------------------------------------------------------------------
        echo [CHAY] %%~F
        "%PSQL_EXE%" -U "%DB_USER%" -h "%DB_HOST%" -p "%DB_PORT%" -d "%DB_NAME%" -w -P pager=off -v ON_ERROR_STOP=1 -f "%~dp0%%~F"
        if errorlevel 1 (
            echo.
            echo [THAT BAI] Phat sinh loi khi chay file: %%~F
            pause
            exit /b 1
        )
        echo [XONG] %%~F
    ) else (
        echo [BO QUA] Chua co file %%~F
    )
)

:: Neu chua co 07_tests.sql thi chay file test nhap cua Trang (neu co)
if not exist "%~dp0src\07_tests.sql" (
    if exist "%~dp0src\test_trang.sql" (
        echo ----------------------------------------------------------------------------
        echo [CHAY] src\test_trang.sql ^(chua co 07_tests.sql^)
        "%PSQL_EXE%" -U "%DB_USER%" -h "%DB_HOST%" -p "%DB_PORT%" -d "%DB_NAME%" -w -P pager=off -v ON_ERROR_STOP=1 -f "%~dp0src\test_trang.sql"
        if errorlevel 1 (
            echo.
            echo [THAT BAI] Phat sinh loi khi chay file: src\test_trang.sql
            pause
            exit /b 1
        )
        echo [XONG] src\test_trang.sql
    )
)

echo.
echo ============================================================================
echo   KIEM TRA SO DONG DU LIEU TRONG CSDL "%DB_NAME%"
echo ============================================================================
"%PSQL_EXE%" -U "%DB_USER%" -h "%DB_HOST%" -p "%DB_PORT%" -d "%DB_NAME%" -w -P pager=off -c "SELECT 'phong_chieu' AS bang, COUNT(*) AS so_dong FROM phong_chieu UNION ALL SELECT 'ghe', COUNT(*) FROM ghe UNION ALL SELECT 'phim', COUNT(*) FROM phim UNION ALL SELECT 'suat_chieu', COUNT(*) FROM suat_chieu UNION ALL SELECT 've', COUNT(*) FROM ve UNION ALL SELECT 'nhat_ky_ghe', COUNT(*) FROM nhat_ky_ghe;"

echo.
echo [HOAN TAT] Tat ca script hien co da chay thanh cong khong loi!
echo Ban co the mo pgAdmin 4 va ket noi vao database "%DB_NAME%" de xem ket qua.
pause
exit /b 0
