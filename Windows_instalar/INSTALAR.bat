@echo off
setlocal
chcp 65001 >nul
title Boneco do Abismo - Instalador Completo Windows

for %%I in ("%~dp0..") do set "SOURCE=%%~fI"
set "TARGET=%LOCALAPPDATA%\BonecoAbismo\app"

echo.
echo ============================================
echo    BONECO DO ABISMO - WINDOWS 10/11
echo ============================================
echo.

if /I not "%SOURCE%"=="%TARGET%" (
    echo Preparando o projeto em um caminho curto para evitar limite de caminho do Windows...
    if not exist "%TARGET%" mkdir "%TARGET%"
    robocopy "%SOURCE%" "%TARGET%" /E /R:2 /W:1 /XD ".git" ".venv" "__pycache__" "node_modules" /XF "*.pyc"
    if errorlevel 8 (
        echo [ERRO] Nao foi possivel preparar os arquivos em "%TARGET%".
        pause
        exit /b 1
    )
)

cd /d "%TARGET%"
echo Instalacao automatica em: %TARGET%
echo O instalador prepara painel, Python, Ollama, voz XTTS,
echo monitor TikTok e transmissao FFmpeg.
echo O monitor de hardware do PC NAO sera instalado.
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%TARGET%\Windows_instalar\INSTALAR_COMPLETO.ps1"
if errorlevel 1 (
    echo.
    echo A instalacao encontrou um erro.
    pause
    exit /b 1
)
exit /b 0
