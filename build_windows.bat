@echo off
echo ========================================
echo Sports Meet Scoring - Windows Build Kit
echo ========================================

echo 1. Building Flutter Windows Release...
call flutter build windows --release

if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Flutter build failed.
    pause
    exit /b %ERRORLEVEL%
)

echo.
echo 2. Looking for Inno Setup...
set "INNO_PATH=C:\Program Files (x86)\Inno Setup 6\ISCC.exe"

if exist "%INNO_PATH%" (
    echo [INFO] Inno Setup found. Creating installer...
    "%INNO_PATH%" windows\installer\installer_script.iss
    echo.
    echo [SUCCESS] Installer created: SportsMeetScoring_Setup.exe
) else (
    echo [WARNING] Inno Setup (ISCC.exe) not found at %INNO_PATH%.
    echo [INFO] You can still find the raw files in: build\windows\x64\release\runner
)

echo.
echo Done!
pause
