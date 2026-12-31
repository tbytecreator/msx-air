# MSX Air - Documentacao

Esta pasta contem a documentacao do projeto MSX Air.

## Arquivos

- `IMPLEMENTACAO.md`: historico completo do que foi criado e por que.
- `USO-RAPIDO.md`: como instalar, configurar e iniciar.
- `MANUAL-USO.md`: manual de uso do MSX Air e importacao de arquivos.
- `ARQUITETURA.md`: visao de estrutura dos diretorios e scripts.
- `DOCKER.md`: como construir e testar a base em container Docker.
- `UNAPI-WIFI.md`: Internet WiFi via protocolo UNAPI (Oduvaldo/Konamiman).
- `SECURITY-SCAN.md`: resultado da varredura de segurança do projeto (senhas, credenciais, tokens).

## Escopo atual

Esta base cobre:

**Instalacao e setup:**

- Instalacao de openMSX (nativo ou Flatpak) no Debian/Ubuntu
- Copia automatizada de system ROMs para o local correto
- Instalacao opcional da extensao GNOME "No Overview at startup" (melhora UX)
- Verificacao automatizada de dependencias do host (SDL2, ALSA, OpenGL)
- Setup unificado via `msxair-setup.sh` que executa todos os passos em ordem
- Icone do MSX Air no lancador de aplicativos do GNOME (`setup-desktop.sh`)
- Configuracao de Internet WiFi via UNAPI (Oduvaldo/Konamiman) com `setup-unapi.sh`

**Disco rigido virtual (Sunrise IDE + Nextor):**

- Imagem HDD de 96MB com 3 particoes FAT16 (32MB cada)
- Nextor 2.1.4 (ROM) / NEXTOR.SYS v2.1.3 instalado automaticamente
- 14 ferramentas Nextor no diretorio TOOLS/ (inclui EPTCFT.COM v2.1.2)
- Download automatico dos arquivos mais recentes via `download-nextor-latest.sh`
- Criacao automatica no primeiro lancamento se extensao `nextor-ide` ativa
- Script Python independente (`create-nextor-hdd.py`) — nao depende do openMSX
- AUTOEXEC.BAT exibe versao do Nextor via NSYSVER ao iniciar
- **Novo**: Ferramentas UNAPI (HGET, TCPIP, WAITWIFI, etc.) instaladas automaticamente

**Internet WiFi (UNAPI):**

- TCP/IP UNAPI via extensao `smxwifi` do openMSX
- BIOS ESPUNAPI_IO (Oduvaldo Pavan) em ROM
- 12+ ferramentas de rede: HGET (HTTP), TCPIP, TELNET, SNTP, SSH, HUB, HUBG, etc.
- Navegador File-Hunter 1.0.2 (Natalia PC)
- AUTOEXEC.BAT aguarda WiFi na inicializacao via WAITWIFI
- Gestao automatica: scripts `setup-unapi.sh` e `check-unapi-install.sh`

**Execucao:**

- Inicializacao do emulador em maquina Turbo-R (Panasonic FS-A1GT)
- Inicializacao automatica em **tela cheia**
- Inicializacao sem janelas e indicadores persistentes do openMSX: o launcher atualiza o estado de visibilidade em `imgui.ini`. Eles podem ser reabertos pelo menu durante o uso; avisos e erros continuam aparecendo
- Carregamento de extensoes (SD mapper, FM, SCC, V9990, smxwifi)
- Disco rigido IDE montado automaticamente via `-hda`
- Diretorio configuravel para ROM/DSK
- Suporte a autostart de ROM ou disco
- Comando de preparacao de rede via host (e.g., Wi-Fi)

**Container Docker:**

- Imagem baseada em Debian Bookworm para testes isolados
- openMSX 22.0 compilado na imagem Docker; instalacoes no host nao sao alteradas
- TCP/IP UNAPI via SM-X WiFi emulado e BIOS do Oduvaldo Pavan, com HGET em HDDs novos (veja `docker/README.md`)
- HDD com Nextor pre-gerado durante o build do container
- Suporte a audio via ALSA dentro do container
- Mapeamento condicional de dispositivos graficos e de audio (compativel com Crostini/Chromebook)
- Volume `~/MSX/media` montado para acesso ao HDD do host
- Scripts de build e execucao automatizados
- Importacao de arquivos para o HDD existente com `./src/importar-hdd.sh` ou com o comando `addnextor <arquivo>` (veja `docs/MANUAL-USO.md`)

**Deteccao inteligente:**

- Detecta instalacao nativa vs Flatpak automaticamente
- Copia ROMs para o local correto baseado no tipo de instalacao
- Verifica permissoes, dispositivos e dependencias antes de executar
- Trata gracefully ambientes sem systemd --user (ex: containers)

**Seguranca:**

- Varredura completa de credenciais, senhas e tokens
- Nenhuma informacao sensivel (nome de usuario, chaves privadas, etc) no repositorio
- Projeto pronto para publicacao em repositorio publico

Itens avancados (integracoes de hardware especificas, ajustes finos de extensao) ficam para a proxima etapa.
