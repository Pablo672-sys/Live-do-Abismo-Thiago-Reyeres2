# Boneco do Abismo Ultimate 2.0 — instaladores

Este diretório contém a definição do instalador gráfico do Windows. O instalador final é compilado pelo GitHub Actions em um runner Windows com Inno Setup.

## Windows

O artefato `BonecoDoAbismo-Ultimate-2.0.0-Setup.exe` instala os arquivos do repositório em `%LOCALAPPDATA%\Programs\BonecoDoAbismo`, cria atalhos e inicia o preparador de dependências. O primeiro preparo exige internet e Python 3.12. O instalador não inclui os pesos do XTTS, modelos Ollama, Tor, nem drivers CUDA; esses componentes são grandes, variam por hardware e precisam ser instalados/configurados separadamente.

## Linux

Use `linux_instalar/instalar.sh` em Ubuntu/Debian. Ele instala dependências de sistema, cria o ambiente Python e instala o servidor Node. A primeira instalação exige sudo e internet.

## Limites conhecidos importantes

A interface web, o renderer e os editores são compartilhados entre Windows e Linux. A implementação atual de captura/transmissão RTMP usa GStreamer, PulseAudio e display virtual com pressupostos Linux. Portanto, não declare transmissão RTMP nativa no Windows como funcional até existir e passar testes de uma implementação Windows própria. O monitor TikTok também depende da configuração de Tor. XTTS e aceleração GPU dependem de versões compatíveis de Python, PyTorch, CUDA e do hardware.

Nenhum instalador pode garantir funcionamento de serviços externos (TikTok, Tor, Ollama) sem conexão e configuração válida.
