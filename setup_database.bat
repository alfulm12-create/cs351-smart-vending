@echo off
REM Creates (or resets) vending_db using XAMPP's MySQL
cd /d "%~dp0"
set MYSQL=C:\xampp\mysql\bin\mysql.exe
if not exist "%MYSQL%" (
    echo XAMPP MySQL was not found at %MYSQL%
    echo Edit the MYSQL line in this file to point to mysql.exe
    pause
    exit /b 1
)
for %%f in (01_create_tables 02_triggers 03_insert_data 04_views) do (
    echo Running sql\%%f.sql ...
    "%MYSQL%" -u root < "sql\%%f.sql"
    if errorlevel 1 (
        echo FAILED on sql\%%f.sql - is MySQL started in the XAMPP Control Panel?
        pause
        exit /b 1
    )
)
echo.
echo Database vending_db is ready.
pause
