# Ultimate 2.0 — plano de distribuição

## Plataforma e distribuição
- Windows 10/11: instalador gráfico Inno Setup (.exe), instalado por usuário.
- Ubuntu/Debian: instalador shell (.sh), com dependências do sistema.
- Ambos: mesmo código Python/FastAPI, renderer e assets versionados.

## O que o pacote prepara
- Código e assets versionados no Git.
- Ambiente Python isolado.
- Dependências base do painel.
- Servidor Node local do monitor TikTok.
- Pastas de runtime privadas e logs criadas na primeira instalação.

## O que continua sendo configuração opcional
- Ollama e modelo escolhido pelo usuário.
- XTTS, pesos/modelo e áudio de referência.
- Tor e circuito SOCKS para monitoramento TikTok.
- Credenciais RTMP/Streamlabs.
- Drivers e aceleração CUDA.

## Limitações verificadas no código atual
A transmissão em `services/transmission.py` invoca `python3`, captura display e áudio PulseAudio e depende do pipeline GStreamer. O fluxo de captura atual é Linux-oriented. A versão Windows entrega painel/renderer e ferramentas de edição, mas transmissão RTMP no Windows exige implementação específica e testes reais antes de ser anunciada como suportada.

## Verificações de release
- Compilar sintaxe Python.
- Validar scripts shell.
- Verificar que assets essenciais do personagem/voz estão no pacote.
- Construir instalador Windows em runner Windows.
- Empacotar fonte Linux em tar.gz e manter o instalador shell.
