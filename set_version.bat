@echo off
REM ============================================================
REM  VideoRakit - naikkan nomor versi di semua berkas sekaligus.
REM
REM  Cara pakai:
REM      set_version.bat 1.5.0
REM
REM  Pembungkus untuk set_version.ps1. -ExecutionPolicy Bypass
REM  ada karena Windows menolak menjalankan .ps1 pada pengaturan
REM  bawaannya, dan itu bukan sesuatu yang perlu diurus pemakai.
REM ============================================================
if "%~1"=="" (
    echo Cara pakai: set_version.bat 1.5.0
    if not defined VMERGE_NOPAUSE pause
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0set_version.ps1" %1
if errorlevel 1 (
    echo.
    echo GAGAL: versi tidak diubah.
    if not defined VMERGE_NOPAUSE pause
    exit /b 1
)
if not defined VMERGE_NOPAUSE pause
