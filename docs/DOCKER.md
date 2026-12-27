# Docker

## Objetivo

Fornecer um ambiente de testes em container para a base do projeto MSX Air usando Debian Bookworm, com suporte completo a interface grafica (X11) e audio (ALSA).

## Arquivos relacionados

- `docker/Dockerfile` — definicao da imagem
- `docker/README.md` — instrucoes detalhadas de build e execucao
- `dockerrun.sh` — script recomendado para execucao com deteccao automatica de dispositivos

## O que o Dockerfile faz

1. Usa `debian:bookworm` como imagem base
2. Compila o openMSX 22.0 da release oficial em uma etapa separada e instala `python3`, `alsa-utils`, `libasound2` e `libasound2-plugins`
3. Alinha o GID do grupo `audio` com o host (GID 29) para acesso correto a `/dev/snd/seq` e `/dev/snd/timer`
4. Adiciona `root` ao grupo `audio`
5. Copia `src/`, `docs/`, `msxair.md` e `openmsx-install.sh` para `/opt/msxair`
6. Copia o conteudo de `src/systemroms` para o file pool de system ROMs do openMSX em `/usr/share/openmsx/systemroms`
7. Gera imagem HDD com Nextor 2.1.4 via `create-nextor-hdd.py` (3 particoes FAT16, 96MB)
8. Ajusta permissoes de execucao dos scripts
9. Cria o diretorio `/root/MSX/media`
10. Valida sintaxe Bash de todos os scripts durante o build

## Como construir

```bash
docker build -f docker/Dockerfile -t msxair:bookworm .
```

## Como executar

Use o script wrapper na raiz do projeto:

```bash
./dockerrun.sh
```

O container ativa a extensao SM-X WiFi com TCP/IP UNAPI por padrao. Para
desativa-la, use `MSXAIR_UNAPI=0 ./src/docker-run.sh`. Instrucoes para HGET, HDDs
existentes e limitacoes de rede estao em [docker/README.md](../docker/README.md).

O `dockerrun.sh` detecta automaticamente e mapeia:

| Dispositivo/caminho   | Finalidade                    | Comportamento se ausente  |
|-----------------------|-------------------------------|---------------------------|
| `/dev/dri`            | Aceleracao grafica            | Software rendering        |
| `/dev/snd`            | Dispositivos ALSA de audio    | Sem audio                 |
| `/tmp/.X11-unix`      | Interface grafica X11         | Sem janela                |
| `~/roms/msx`          | ROMs e DSKs do usuario        | Diretorio vazio           |
| `~/MSX/media`         | Imagem HDD (Sunrise IDE)      | HDD pre-gerado no build   |

Depois de entrar no container:

```bash
cd /opt/msxair
./src/launch-msxair.sh
```

## Particularidades do Chromebook / Crostini

- `/dev/dri` nao e exposto ao Linux guest no Crostini: o openMSX usa software rendering automaticamente
- `/dev/snd` existe como dispositivo VirtIO: o audio funciona normalmente com os mapeamentos do `dockerrun.sh`
- O GID do grupo `audio` no Crostini e 29: o Dockerfile ja alinha esse valor
