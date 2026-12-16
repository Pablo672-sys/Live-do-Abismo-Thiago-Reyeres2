#requires -Version 5.1
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Project = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$ToolsRoot = Join-Path $env:LOCALAPPDATA "BonecoDoAbismo\tools"
$DownloadRoot = Join-Path $env:TEMP "BonecoDoAbismo-Install"
New-Item -ItemType Directory -Force -Path $ToolsRoot, $DownloadRoot | Out-Null
Set-Location $Project

function Write-Step([string]$Message) {
    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host " $Message" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
}
function Refresh-Path {
    $machine = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $user = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$machine;$user"
}
function Find-CommandPath([string]$Name) {
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}
function Download-File([string]$Url, [string]$Destination) {
    Write-Host "Baixando $([IO.Path]::GetFileName($Destination))..."
    Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $Destination
    if (-not (Test-Path $Destination) -or (Get-Item $Destination).Length -lt 1024) {
        throw "Download incompleto: $Url"
    }
}
function Install-Python312 {
    $py = Find-CommandPath "py"
    if ($py) {
        & $py -3.12 --version *> $null
        if ($LASTEXITCODE -eq 0) { return $py }
    }
    Write-Step "Baixando e instalando Python 3.12"
    $installer = Join-Path $DownloadRoot "python-3.12.10-amd64.exe"
    Download-File "https://www.python.org/ftp/python/3.12.10/python-3.12.10-amd64.exe" $installer
    $p = Start-Process -FilePath $installer -ArgumentList "/quiet InstallAllUsers=0 PrependPath=1 Include_launcher=1 Include_pip=1 Include_test=0" -Wait -PassThru
    if ($p.ExitCode -ne 0) { throw "Instalador do Python terminou com código $($p.ExitCode)." }
    Refresh-Path
    $py = Find-CommandPath "py"
    if (-not $py) { $py = Join-Path $env:LOCALAPPDATA "Programs\Python\Launcher\py.exe" }
    if (-not (Test-Path $py)) { throw "Python Launcher não foi encontrado após instalar Python." }
    & $py -3.12 --version
    if ($LASTEXITCODE -ne 0) { throw "Python 3.12 não ficou disponível." }
    return $py
}
function Install-NodeLts {
    if (Find-CommandPath "node") { Write-Host "Node.js já instalado."; return }
    Write-Step "Baixando e instalando Node.js LTS"
    $index = Invoke-RestMethod -Uri "https://nodejs.org/dist/index.json"
    $release = $index | Where-Object { $_.lts } | Select-Object -First 1
    if (-not $release) { throw "Não foi possível localizar a versão LTS do Node.js." }
    $version = $release.version
    $msi = Join-Path $DownloadRoot "node-$version-x64.msi"
    Download-File "https://nodejs.org/dist/$version/node-$version-x64.msi" $msi
    $args = '/i "' + $msi + '" /qn /norestart'
    $p = Start-Process -FilePath "msiexec.exe" -ArgumentList $args -Wait -PassThru -Verb RunAs
    if ($p.ExitCode -notin @(0, 3010)) { throw "Instalador do Node.js terminou com código $($p.ExitCode)." }
    Refresh-Path
    if (-not (Find-CommandPath "node")) {
        $nodeDir = Join-Path $env:ProgramFiles "nodejs"
        if (Test-Path (Join-Path $nodeDir "node.exe")) { $env:Path = "$nodeDir;$env:Path" }
    }
    if (-not (Find-CommandPath "node")) { throw "Node.js foi instalado, mas não apareceu no PATH. Reinicie o Windows e execute novamente." }
    node --version
    npm --version
}
function Install-FFmpeg {
    if (Find-CommandPath "ffmpeg") { Write-Host "FFmpeg já instalado."; return }
    Write-Step "Baixando FFmpeg para Windows"
    $zip = Join-Path $DownloadRoot "ffmpeg-release-essentials.zip"
    Download-File "https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip" $zip
    $extract = Join-Path $DownloadRoot "ffmpeg-extracted"
    if (Test-Path $extract) { Remove-Item $extract -Recurse -Force }
    Expand-Archive -LiteralPath $zip -DestinationPath $extract -Force
    $bin = Get-ChildItem $extract -Directory -Recurse | Where-Object { Test-Path (Join-Path $_.FullName "ffmpeg.exe") } | Select-Object -First 1
    if (-not $bin) { throw "O arquivo baixado não contém ffmpeg.exe." }
    $target = Join-Path $ToolsRoot "ffmpeg"
    if (Test-Path $target) { Remove-Item $target -Recurse -Force }
    $ffmpegBin = Join-Path $target "bin"
    New-Item -ItemType Directory -Force -Path $ffmpegBin | Out-Null
    Copy-Item (Join-Path $bin.FullName "*") $ffmpegBin -Recurse -Force
    if (-not (Test-Path (Join-Path $ffmpegBin "ffmpeg.exe"))) { throw "FFmpeg não foi extraído corretamente." }
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if (($userPath -split ";") -notcontains $ffmpegBin) {
        [Environment]::SetEnvironmentVariable("Path", (($userPath.TrimEnd(";") + ";" + $ffmpegBin).Trim(";")), "User")
    }
    $env:Path = "$ffmpegBin;$env:Path"
    ffmpeg -version | Select-Object -First 1
}
function Install-Ollama {
    $ollama = Find-CommandPath "ollama"
    if (-not $ollama) {
        Write-Step "Baixando e instalando Ollama pelo instalador oficial"
        $scriptPath = Join-Path $DownloadRoot "ollama-install.ps1"
        Download-File "https://ollama.com/install.ps1" $scriptPath
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $scriptPath
        Refresh-Path
        $ollama = Find-CommandPath "ollama"
    }
    if (-not $ollama) {
        $candidates = @(
            (Join-Path $env:LOCALAPPDATA "Programs\Ollama\ollama.exe"),
            (Join-Path $env:LOCALAPPDATA "Ollama\ollama.exe"),
            (Join-Path $env:ProgramFiles "Ollama\ollama.exe")
        )
        $ollama = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    }
    if (-not $ollama) { throw "Não encontrei ollama.exe depois da instalação oficial." }
    $script:OllamaExe = $ollama
    Write-Host "Ollama encontrado: $ollama" -ForegroundColor Green
}
function Ensure-OllamaModel {
    Write-Step "Iniciando Ollama e baixando llama3.2:3b"
    $env:OLLAMA_HOST = "127.0.0.1:11434"
    $ready = $false
    try {
        Invoke-RestMethod "http://127.0.0.1:11434/api/tags" -TimeoutSec 3 | Out-Null
        $ready = $true
    } catch {}
    if (-not $ready) {
        Start-Process -FilePath $script:OllamaExe -ArgumentList "serve" -WindowStyle Hidden
        for ($i = 0; $i -lt 45; $i++) {
            Start-Sleep -Seconds 2
            try {
                Invoke-RestMethod "http://127.0.0.1:11434/api/tags" -TimeoutSec 3 | Out-Null
                $ready = $true
                break
            } catch {}
        }
    }
    if (-not $ready) { throw "Ollama não iniciou. Reinicie o PC e execute o instalador novamente." }
    & $script:OllamaExe pull llama3.2:3b
    if ($LASTEXITCODE -ne 0) { throw "Falha ao baixar llama3.2:3b." }
}
function Install-PythonDependencies([string]$PythonExe) {
    Write-Step "Instalando dependências do painel, IA, voz e captura"
    & $PythonExe -m pip install --upgrade pip setuptools wheel
    if ($LASTEXITCODE -ne 0) { throw "Falha ao atualizar pip." }
    & $PythonExe -m pip install torch==2.7.1 torchaudio==2.7.1 --index-url https://download.pytorch.org/whl/cpu
    if ($LASTEXITCODE -ne 0) { throw "Falha ao instalar PyTorch CPU." }
    & $PythonExe -m pip install -r (Join-Path $Project "requirements.txt")
    if ($LASTEXITCODE -ne 0) { throw "Falha nas dependências do painel." }
    & $PythonExe -m pip install -r (Join-Path $Project "requirements-live.txt")
    if ($LASTEXITCODE -ne 0) { throw "Falha nas dependências de voz/IA/transmissão." }
    & $PythonExe -m pip install -e $Project --no-deps
    if ($LASTEXITCODE -ne 0) { throw "Falha ao instalar o pacote Boneco do Abismo." }
}
function Download-XTTSModel([string]$PythonExe) {
    Write-Step "Baixando o modelo de voz XTTS-v2 para uso offline após a instalação"
    $modelName = "tts_models/multilingual/multi-dataset/xtts_v2"
    # XTTS-v2 depende de APIs antigas do Transformers; requirements-live fixa a versão compatível.
    $env:COQUI_TOS_AGREED = "1"
    $env:HF_HUB_DISABLE_SYMLINKS_WARNING = "1"
    & $PythonExe -c "import transformers; print('Transformers:', transformers.__version__); from TTS.api import TTS; print('Preparando modelo XTTS-v2...'); TTS(model_name='$modelName', progress_bar=True, gpu=False)"
    if ($LASTEXITCODE -ne 0) {
        Write-Host "O Python não conseguiu carregar/baixar XTTS-v2. O erro detalhado aparece logo acima." -ForegroundColor Yellow
        throw "Falha ao baixar/preparar o modelo de voz XTTS-v2. Consulte o erro Python acima."
    }
    Write-Host "Modelo XTTS-v2 preparado no cache local." -ForegroundColor Green
}
function Install-TikTokMonitor {
    Write-Step "Instalando servidor e dependências do monitor TikTok"
    $monitorDir = Join-Path $Project "external\tiktok-live-monitoring-server"
    if (-not (Test-Path (Join-Path $monitorDir "server.js"))) {
        throw "Servidor Node do TikTok não encontrado: $monitorDir"
    }
    Push-Location $monitorDir
    try {
        npm install --no-audit --no-fund
        if ($LASTEXITCODE -ne 0) { throw "npm install falhou no monitor TikTok." }
    } finally { Pop-Location }
}
try {
    Write-Host "BONECO DO ABISMO - INSTALADOR AUTOMÁTICO COMPLETO" -ForegroundColor Magenta
    Write-Host "Inclui painel, Python, Node.js, Ollama/modelo, FFmpeg, XTTS, TikTok e transmissão."
    Write-Host "Não instala monitor de hardware do PC."
    $os = Get-CimInstance Win32_OperatingSystem
    if ([int]$os.BuildNumber -lt 19045) { throw "É necessário Windows 10 22H2 (build 19045) ou superior." }

    Write-Step "Verificando e instalando Python 3.12"
    $py = Install-Python312
    Install-NodeLts
    Install-FFmpeg
    Install-Ollama

    Write-Step "Criando ambiente virtual do Boneco"
    $venv = Join-Path $Project ".venv"
    $venvPython = Join-Path $venv "Scripts\python.exe"
    if (Test-Path $venv) {
        Write-Host "Removendo ambiente virtual incompleto/anterior para uma instalação limpa..."
        Remove-Item $venv -Recurse -Force
    }
    & $py -3.12 -m venv $venv
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $venvPython)) {
        throw "Não foi possível criar o ambiente Python em caminho curto: $venv"
    }
    Install-PythonDependencies $venvPython
    Download-XTTSModel $venvPython
    Install-TikTokMonitor
    Ensure-OllamaModel

    Write-Step "Verificando voz original e capturador"
    $voice = Join-Path $Project "assets\BONECO_MAPA_2D\voz\VOZ_RAPIDA_MASCULINA.wav"
    if (-not (Test-Path $voice)) { throw "Arquivo de voz original não encontrado: $voice" }
    if (-not (Test-Path (Join-Path $Project "scripts\windows_ffmpeg_capture.py"))) { throw "Capturador Windows/FFmpeg ausente." }
    Write-Host "Voz original encontrada." -ForegroundColor Green
    Write-Host "Monitor TikTok instalado." -ForegroundColor Green
    Write-Host "FFmpeg e dependências de áudio instalados." -ForegroundColor Green

    Write-Step "Instalação concluída - iniciando painel e Renderer"
    & (Join-Path $Project "start_boneco_windows.ps1")
    if ($LASTEXITCODE -ne 0) { throw "O painel encerrou com erro." }
}
catch {
    Write-Host ""
    Write-Host "[ERRO] $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Corrija o erro indicado e execute INSTALAR.bat novamente."
    exit 1
}
