@echo off
setlocal
chcp 65001 >nul
title Instalar Boneco do Abismo Ultimate 2.0

for %%I in ("%~dp0..") do set "PROJECT=%%~fI"
cd /d "%PROJECT%"

echo.
echo ============================================
echo   BONECO DO ABISMO - ULTIMATE 2.0
echo ============================================
echo.
echo Preparando o painel para Windows 10/11.
echo A primeira instalacao precisa de internet.
echo.

where py >nul 2>&1
if errorlevel 1 goto instalar_python

py -3.12 --version >nul 2>&1
if errorlevel 1 goto instalar_python
goto python_ok

:instalar_python
echo Python 3.12 nao foi encontrado.
where winget >nul 2>&1
if errorlevel 1 (
  echo ERRO: instale Python 3.12 em https://www.python.org/downloads/
  echo Marque "Install launcher for all users" e "Add Python to PATH".
  pause
  exit /b 1
)
echo Tentando instalar Python 3.12 pelo Gerenciador de Pacotes do Windows...
winget install --id Python.Python.3.12 --exact --scope user --accept-package-agreements --accept-source-agreements
if errorlevel 1 (
  echo A instalacao automatica do Python falhou.
  echo Instale Python 3.12 manualmente e execute este instalador novamente.
  pause
  exit /b 1
)
where py >nul 2>&1
if errorlevel 1 (
  echo Feche esta janela e abra o instalador novamente para atualizar o PATH.
  pause
  exit /b 1
)
py -3.12 --version >nul 2>&1
if errorlevel 1 (
  echo Python 3.12 foi instalado, mas o Launcher ainda nao o detecta.
  echo Reinicie a sessao do Windows e tente novamente.
  pause
  exit /b 1
)

:python_ok
echo [1/3] Criando ambiente isolado...
if not exist "%PROJECT%\.venv\Scripts\python.exe" (
  py -3.12 -m venv "%PROJECT%\.venv"
  if errorlevel 1 goto erro
)
set "PYTHON=%PROJECT%\.venv\Scripts\python.exe"

echo.
echo [2/3] Instalando dependencias do painel...
"%PYTHON%" -m pip install --upgrade pip
if errorlevel 1 goto erro
"%PYTHON%" -m pip install -r "%PROJECT%\requirements.txt"
if errorlevel 1 goto erro
"%PYTHON%" -m pip install -e "%PROJECT%" --no-deps
if errorlevel 1 goto erro

echo.
echo [3/3] Preparando pastas de dados...
if not exist "%PROJECT%\private" mkdir "%PROJECT%\private"
if not exist "%PROJECT%\runs\logs" mkdir "%PROJECT%\runs\logs"

echo.
echo Instalacao do painel concluida.
echo XTTS, Ollama, Tor e transmissao RTMP exigem componentes/configuracao adicionais.
echo O pipeline RTMP atual e Linux-oriented; nao habilite transmissao no Windows.
echo.
echo Abrindo o Boneco...
powershell -NoProfile -ExecutionPolicy Bypass -File "%PROJECT%\start_boneco_windows.ps1"
if errorlevel 1 goto erro
exit /b 0

:erro
echo.
echo ERRO: a instalacao falhou. Leia a mensagem acima.
pause
exit /b 1
