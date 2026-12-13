@echo off
title KinTrace Launcher
color 5F

set "ROOT_DIR=%~dp0"
set "PATH=%LOCALAPPDATA%\Programs\nodejs;%PATH%"

echo ============================================================================
echo   KinTrace — Deceased Persons Identification ^& Family Location Support
echo   Oracle 21c XE PDB: I_28278_KINTRACE_DB
echo ============================================================================
echo.

where node >nul 2>nul
if errorlevel 1 (
    echo [ERROR] Node.js was not found. Please install Node.js LTS or check PATH.
    pause
    exit /b 1
)

if not exist "%ROOT_DIR%innovation\server\.env" (
    echo [WARN] innovation\server\.env not found!
    echo        Copy .env.example to innovation\server\.env and configure your Oracle credentials first.
    pause
    exit /b 1
)

echo [1/3] Starting KinTrace Backend API (Oracle 21c XE + Gemini AI) on port 4000...
start "KinTrace Backend API (Port 4000)" cmd /k "set PATH=%LOCALAPPDATA%\Programs\nodejs;%PATH% && cd /d "%ROOT_DIR%innovation\server" && node src/index.js"

echo [2/3] Starting KinTrace Web Frontend on port 5173...
start "KinTrace Web Frontend (Port 5173)" cmd /k "set PATH=%LOCALAPPDATA%\Programs\nodejs;%PATH% && cd /d "%ROOT_DIR%innovation\client" && npm.cmd run dev"

echo [3/3] Waiting for servers to initialize...
timeout /t 4 /nobreak >nul

echo Opening http://localhost:5173 in your browser...
start "" "http://localhost:5173"

echo.
echo KinTrace is now running!
echo - Website : http://localhost:5173
echo - API     : http://localhost:4000/api/health
echo.
echo To stop KinTrace later, close the two "KinTrace" terminal windows.
echo.
pause
