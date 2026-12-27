# UNAPI WiFi no MSX Air

## Visão Geral

O **MSX Air** inclui suporte integrado para **Internet WiFi via protocolo UNAPI** (Oduvaldo Pavan/Konamiman). Isso permite que o emulador MSX tenha acesso à internet usando a conexão da máquina host, sem necessidade de hardware WiFi físico.

UNAPI é um protocolo padronizado para networking em MSX, implementado como uma BIOS em ROM que se comunica com o driver TCP/IP do sistema operacional.

## Componentes

### 1. ROM BIOS UNAPI (`ESPUNAPI_IO.rom`)

- **Localização no repositório**: `src/systemroms/extensions/ESPUNAPI_IO.rom`
- **SHA256**: `233ef8d636ae8e34038fc281972cd15b194c6affdca453d82339c2e125b73332`
- **Localização do usuário**: `~/.openMSX/share/systemroms/ESPUNAPI_IO.rom` (após instalação)
- **Função**: Registra-se automaticamente como driver UNAPI antes do Nextor iniciar
- **Não requer**: Carregamento adicional no `AUTOEXEC.BAT`

### 2. Extensão openMSX (`smxwifi`)

- **Tipo**: Extensão de rede emulada do openMSX
- **Emula**: Interface SMX-WiFi com ESP32 virtual
- **Configuração**: Ativada automaticamente em `msxair.conf`
- **Suporte**: Apenas conexões de saída (sem SSH UNAPI; entrada não publicada automaticamente)

### 3. Ferramentas UNAPI no HDD

Localizadas em `A:\UNAPI\` no boot automático:

| Ferramenta | Descrição |
|-----------|-----------|
| **HGET.COM** | Cliente HTTP para download de arquivos |
| **TCPIP.COM** | Utilitário de controle e status TCP/IP (Konamiman) |
| **WAITWIFI.COM** | Aguarda conexão WiFi na inicialização (`AUTOEXEC.BAT`) |
| **TELNET.COM** | Cliente Telnet |
| **TELNETF.COM** | Cliente Telnet para hardware BadCat (não funciona no emulador) |
| **TELNET.ROM** | Carregador de ROM para Telnet (conflita com extensões) |
| **SNTP.COM** | Cliente NTP para sincronizar hora |
| **HUB.COM** | Gerenciador de interfaces UNAPI |
| **HUBG.COM** | Versão gráfica do HUB (requer gráficos) |
| **INSTAGR8.COM** | Utilitário Insta-Gram (Instagram-like) |
| **SSH.COM** | Cliente SSH (requer implementação SSH UNAPI não disponível) |
| **CHKSSH.COM** | Verificação de chaves SSH |
| **TFTP.COM** | Cliente TFTP |

### 4. Navegador File-Hunter

- **Localização**: `A:\FILEHUNT\`
- **Descrição**: Navegador web básico para MSX
- **Requisitos**: MSX2+, Nextor/MSX-DOS 2, TCP/IP UNAPI
- **Uso**: `CD \FILEHUNT` → `FH`

### 5. Documentação

Todas as ferramentas incluem documentação em `A:\UNAPI\DOCS\`:

```
UNAPI.TXT       - Documentação do protocolo UNAPI
HGET.TXT        - Cliente HTTP
TCPIP.TXT       - Utilitário TCP/IP
WAITWIFI.TXT    - Aguardador de WiFi
TELNET.TXT      - Cliente Telnet
SNTP.TXT        - Cliente NTP
TFTP.TXT        - Cliente TFTP
SSH.TXT         - Cliente SSH
HUB.TXT         - Gerenciador UNAPI
HUBG.TXT        - Gerenciador gráfico
INSTAGR8.TXT    - Insta-Gram
CHKSSH.TXT      - Verificador SSH
TELNROM.TXT     - Telnet ROM
```

## Instalação e Configuração

### Verificar Instalação

```bash
cd /path/to/msx-air
./src/check-unapi-install.sh
```

Este script verifica:
- ✓ ROM UNAPI no repositório (válido)
- ✓ ROM UNAPI no diretório do usuário
- ✓ Ferramentas UNAPI no HDD
- ✓ Configuração de `smxwifi` em `msxair.conf`

### Ativar UNAPI WiFi

```bash
./src/setup-unapi.sh enable
```

**Ações executadas**:
1. Valida a ROM UNAPI
2. Copia para `~/.openMSX/share/systemroms/ESPUNAPI_IO.rom`
3. Verifica integridade com SHA256
4. Adiciona `"smxwifi"` às extensões em `msxair.conf` (se não estiver)

### Desativar UNAPI WiFi

```bash
./src/setup-unapi.sh disable
```

**Ações executadas**:
1. Remove `"smxwifi"` de `msxair.conf`
2. **Não remove** arquivos do HDD (podem ser usados manualmente)
3. **Não remove** a ROM do usuário (ainda pode ser usada em outras configurações)

### Informações sobre UNAPI

```bash
./src/setup-unapi.sh info
```

Exibe status, caminhos dos arquivos, ferramentas disponíveis e exemplos de uso.

## Uso no Emulador

### 1. Iniciar o Emulador

```bash
# Docker
./src/docker-run.sh

# Nativo
./src/launch-msxair.sh
```

O `AUTOEXEC.BAT` executa automaticamente:
```
SET PATH=A:\TOOLS;A:\TED;A:\SOFARUN;A:\UNAPI;A:\FILEHUNT
WAITWIFI /T
```

Isso adiciona as ferramentas ao PATH e aguarda a conexão WiFi (~10 segundos no emulador).

### 2. Verificar Status de Rede

No prompt do MSX:

```
A:> TCPIP S
```

**Saída esperada** (exemplo):
```
TCP/IP UNAPI Control Program v1.0
...
IP:  192.168.1.100
Netmask: 255.255.255.0
Gateway: 192.168.1.1
DNS1: 8.8.8.8
DNS2: 8.8.4.4
```

### 3. Listar Capacidades UNAPI

```
A:> TCPIP F
```

Mostra quais funções TCP/IP estão disponíveis (DNS, DHCP, etc).

### 4. Baixar Arquivo via HTTP

```
A:> HGET https://example.com/ /l:ARQUIVO.TXT
```

**Parâmetros**:
- Primeira URL: origem
- `/l:ARQUIVO.TXT`: salvar em arquivo local (formato 8.3)
- Sem `/l`: exibe conteúdo no terminal

**Exemplo real**:
```
A:> HGET https://raw.githubusercontent.com/konamiman/UNAPI/main/README.md /l:README.TXT
```

### 5. Usar o Navegador File-Hunter

```
A:> CD \FILEHUNT
A:\FILEHUNT> FH
```

Interface gráfica básica de navegação. Use as setas para navegar e Enter para abrir links.

### 6. Sincronizar Hora via NTP

```
A:> SNTP
```

Sincroniza a hora do MSX com servidor NTP (requer conexão).

## Configuração de Rede no Host

### Docker

A rede bridge padrão do Docker automaticamente roteia tráfego de saída através do host. Nenhuma configuração adicional necessária na maioria dos casos.

**Regras de firewall**: Se a rede não funciona, verifique as regras de firewall do host (host → container).

### Linux Nativo

A extensão `smxwifi` usa os sockets padrão da máquina. A rede WiFi do host é automaticamente usada.

```bash
# Verificar conectividade do host
ping -c 1 8.8.8.8

# Verificar DNS
nslookup example.com

# O emulador usará a mesma rede
```

### Controlar Conexão WiFi (Opcional)

Você pode executar um comando para preparar a conexão antes de iniciar:

```bash
# Em msxair.conf
WIFI_PRE_START_CMD="nmcli connection up 'Minha WiFi'"
```

## Limitações

1. **Sem SSH UNAPI**: A emulação `smxwifi` do openMSX não fornece driver SSH
   - SSH.COM e CHKSSH.COM não funcionam no emulador
   - Use para máquinas com ESP32 físico

2. **Sem Hardware Dedicado**: O ESP32 é virtual
   - Não há configuração de SSID/senha no MSX (apenas no host)
   - Scan de redes não funciona (retorna vazio)

3. **TELNETF.COM**: Requer hardware BadCat (não emulado)
   - TELNET.COM funciona
   - TELNET.ROM pode conflitar com outras extensões

4. **Clientes Externos**: Dependem de serviços disponíveis
   - Se um servidor deixar de existir, o cliente falhará
   - Exemplo: INSTAGR8.COM depende da API do Instagram

5. **Sem Entrada Publicada**: Sem configuração especial, conexões de entrada não funcionam
   - Requer `--publish` no Docker ou regras de firewall no Linux

## Referências

- **UNAPI Specification**: `A:\UNAPI\DOCS\UNAPI.TXT`
- **openMSX smxwifi**: https://github.com/openMSX/openMSX/blob/RELEASE_22_0/doc/smxwifi.md
- **Repositório UNAPI**: https://github.com/ducasp/MSX-Development/tree/main/UNAPI
- **TCPIP.COM**: https://www.konamiman.com/msx/networking/tcpip.com
- **File-Hunter**: https://github.com/nataliapc/msx_filehunterbrowser

## Troubleshooting

### ROM UNAPI Ausente

```bash
# Verificar disponibilidade
./src/check-unapi-install.sh

# Instalar
./src/setup-unapi.sh enable
```

### WAITWIFI Trava no Boot

- Normal em conexão lenta (~10 segundos)
- Use `/T` para timeout automático
- Pressione Ctrl+C para pular (se necessário)

### TCPIP S Mostra Apenas Zeros

- Extensão `smxwifi` pode não estar carregada
- Verifique `msxair.conf`: `EXTENSIONS=("smxwifi" ...)`
- Reinicie o emulador

### HGET Falha com "Connection Refused"

1. Verifique conectividade do host: `ping 8.8.8.8`
2. Verifique URL está correta (use `http://` ou `https://`)
3. Tente URL com IP em vez de hostname: `http://8.8.8.8/`

### File-Hunter Não Lista Arquivos

- Versão 1.0.4 tem problemas de compatibilidade com openMSX
- Use HGET para downloads diretos em vez disso
- Ou use versão 1.0.2 (incluída no MSX Air)

## Scripts Auxiliares

### `setup-unapi.sh`

Gerencia ativação/desativação de UNAPI:

```bash
./src/setup-unapi.sh enable    # Ativa
./src/setup-unapi.sh disable   # Desativa
./src/setup-unapi.sh info      # Mostra info
./src/setup-unapi.sh --help    # Ajuda
```

### `check-unapi-install.sh`

Valida instalação completa:

```bash
./src/check-unapi-install.sh
```

Retorna código 0 se tudo está OK, 1 se houver problemas.

## Próximos Passos

1. **Iniciar o emulador**:
   ```bash
   ./src/launch-msxair.sh
   ```

2. **Aguardar WAITWIFI**:
   - Boot automático (~10 segundos)

3. **Verificar status**:
   ```
   A:> TCPIP S
   ```

4. **Testar download**:
   ```
   A:> HGET https://raw.githubusercontent.com/konamiman/UNAPI/main/README.md /l:README.TXT
   ```

5. **Visualizar resultado**:
   ```
   A:> TYPE README.TXT
   ```

---

**Configurado em**: 2026-12-27
**Versão UNAPI**: ESPUNAPI_IO (Oduvaldo Pavan)
**Versão TCPIP**: Konamiman v1.0+
