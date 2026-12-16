#requires -Version 5.1
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$Project = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Set-Location $Project

function Write-Step([string]$Message) {
    Write-Host ""
    Write-Host "=== $Message ===" -ForegroundColor Cyan
}
function Find-CommandPath([string]$Name) {
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}
function Install-WingetPackage([string]$Id, [string]$Label) {
    Write-Host "Verificando $Label..."
    $installed = winget list --id $Id --exact --source winget 2>$null | Out-String
    if ($installed -match [regex]::Escape($Id)) {
        Write-Host "$Label já está instalado." -ForegroundColor Green
        return
    }
    Write-Host "Instalando $Label..."
    winget install --id $Id --exact --source winget --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { throw "Falha ao instalar $Label (winget ID: $Id)." }
}

Write-Host "BONECO DO ABISMO - INSTALADOR COMPLETO PARA WINDOWS 10/11" -ForegroundColor Magenta
Write-Host "Este instalador não instala monitor de hardware do PC."
Write-Host "Prepara painel, Ollama, voz XTTS, monitor TikTok e FFmpeg."

Write-Step "Verificando Windows e Winget"
$os = Get-CimInstance Win32_OperatingSystem
if ([int]$os.BuildNumber -lt 19041) { throw "Windows 10 versão 2004 ou superior é necessário." }
if (-not (Find-CommandPath "winget")) {
    throw "Winget não encontrado. Atualize o App Installer pela Microsoft Store e execute novamente."
}

Write-Step "Instalando ferramentas necessárias"
Install-WingetPackage "Python.Python.3.12" "Python 3.12"
Install-WingetPackage "OpenJS.NodeJS.LTS" "Node.js LTS"
Install-WingetPackage "Ollama.Ollama" "Ollama"
try {
    Install-WingetPackage "Gyan.FFmpeg.Shared" "FFmpeg"
} catch {
    Write-Host "Tentando o pacote FFmpeg padrão..." -ForegroundColor Yellow
    Install-WingetPackage "Gyan.FFmpeg" "FFmpeg"
}

$env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
            [Environment]::GetEnvironmentVariable("Path", "User")
$py = Find-CommandPath "py"
if (-not $py) { throw "Python Launcher não apareceu no PATH. Feche e abra o instalador novamente." }
& $py -3.12 --version
if ($LASTEXITCODE -ne 0) { throw "Python 3.12 não ficou disponível após a instalação." }
if (-not (Find-CommandPath "node")) { throw "Node.js não ficou disponível no PATH após a instalação." }
if (-not (Find-CommandPath "ffmpeg")) { throw "FFmpeg não ficou disponível no PATH após a instalação." }

Write-Step "Preparando o ambiente Python"
$Venv = Join-Path $Project ".venv"
$VenvPython = Join-Path $Venv "Scripts\python.exe"
if (-not (Test-Path $VenvPython)) {
    & $py -3.12 -m venv $Venv
    if ($LASTEXITCODE -ne 0) { throw "Não foi possível criar o ambiente Python." }
}
& $VenvPython -m pip install --upgrade pip setuptools wheel
if ($LASTEXITCODE -ne 0) { throw "Falha ao atualizar pip." }
& $VenvPython -m pip install torch==2.7.1 torchaudio==2.7.1 --index-url https://download.pytorch.org/whl/cpu
if ($LASTEXITCODE -ne 0) { throw "Falha ao instalar PyTorch CPU." }
& $VenvPython -m pip install -r (Join-Path $Project "requirements.txt")
if ($LASTEXITCODE -ne 0) { throw "Falha nas dependências do painel." }
& $VenvPython -m pip install -r (Join-Path $Project "requirements-live.txt")
if ($LASTEXITCODE -ne 0) { throw "Falha nas dependências de voz/transmissão." }
& $VenvPython -m pip install -e $Project --no-deps
if ($LASTEXITCODE -ne 0) { throw "Falha ao instalar o pacote Boneco do Abismo." }

Write-Step "Instalando o monitor TikTok"
$MonitorDir = Join-Path $Project "external\tiktok-live-monitoring-server"
if (-not (Test-Path (Join-Path $MonitorDir "server.js"))) {
    throw "Servidor Node do TikTok não encontrado em $MonitorDir."
}
Push-Location $MonitorDir
try {
    npm install --no-audit --no-fund
    if ($LASTEXITCODE -ne 0) { throw "npm install falhou no monitor TikTok." }
} finally {
    Pop-Location
}

Write-Step "Iniciando Ollama e baixando o modelo"
$ollama = Find-CommandPath "ollama"
if (-not $ollama) {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA "Programs\Ollama\ollama.exe"),
        "C:\Program Files\Ollama\ollama.exe"
    )
    $ollama = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $ollama) { throw "Ollama foi instalado, mas ollama.exe não foi encontrado." }
$env:OLLAMA_HOST = "127.0.0.1:11434"
$ready = $false
try {
    Invoke-RestMethod "http://127.0.0.1:11434/api/tags" -TimeoutSec 2 | Out-Null
    $ready = $true
} catch {}
if (-not $ready) {
    Start-Process -FilePath $ollama -ArgumentList "serve" -WindowStyle Hidden
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Seconds 2
        try {
            Invoke-RestMethod "http://127.0.0.1:11434/api/tags" -TimeoutSec 2 | Out-Null
            $ready = $true
            break
        } catch {}
    }
}
if (-not $ready) { throw "Ollama não iniciou em http://127.0.0.1:11434." }
& $ollama pull llama3.2:3b
if ($LASTEXITCODE -ne 0) { throw "Não foi possível baixar o modelo llama3.2:3b." }

Write-Step "Validando a voz original"
$Voice = Join-Path $Project "assets\BONECO_MAPA_2D\voz\VOZ_RAPIDA_MASCULINA.wav"
if (-not (Test-Path $Voice)) {
    Write-Host "ATENÇÃO: arquivo de voz original não encontrado: $Voice" -ForegroundColor Yellow
} else {
    Write-Host "Voz original encontrada." -ForegroundColor Green
}

Write-Step "Instalação concluída"
Write-Host "Abrindo o Boneco do Abismo..." -ForegroundColor Green
& (Join-Path $Project "start_boneco_windows.ps1")
if ($LASTEXITCODE -ne 0) { throw "O painel encerrou com erro." }
