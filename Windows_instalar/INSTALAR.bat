@echo off
setlocal
chcp 65001 >nul
title Boneco do Abismo - Instalador Completo Windows

for %%I in ("%~dp0..") do set "PROJECT=%%~fI"
cd /d "%PROJECT%"

echo.
echo ============================================
echo    BONECO DO ABISMO - WINDOWS 10/11
echo ============================================
echo.
echo O instalador prepara painel, Ollama, voz XTTS,
echo monitor TikTok e transmissao FFmpeg.
echo O monitor de hardware do PC NAO sera instalado.
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0INSTALAR_COMPLETO.ps1"
if errorlevel 1 (
    echo.
    echo A instalacao encontrou um erro.
    pause
    exit /b 1
)
exit /b 0
