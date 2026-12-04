@echo off
setlocal
chcp 65001 >nul
title Boneco do Abismo - Ultimate 2.0
for %%I in ("%~dp0..") do set "PROJECT=%%~fI"
cd /d "%PROJECT%"
if not exist ".venv\Scripts\python.exe" (
  echo O ambiente ainda nao foi instalado.
  call "%PROJECT%\Windows_instalar\INSTALAR.bat"
  exit /b %errorlevel%
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%PROJECT%\start_boneco_windows.ps1"
if errorlevel 1 (
  echo.
  echo O Boneco encontrou um erro. Veja a mensagem acima.
  pause
  exit /b 1
)
