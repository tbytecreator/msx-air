# Guia de Desenvolvimento - MSX Air

Este guia descreve como configurar o ambiente de desenvolvimento para modificar o MSX Air.

## Estrutura de Desenvolvimento

```
msx-air/
├── src/
│   ├── autoexec.bat              ← Editar aqui (boot script do Nextor)
│   ├── update-autoexec.sh        ← Copia alterações para o disco
│   ├── launch-msxair.sh          ← Launcher principal (auto-atualiza autoexec)
│   ├── msxair.conf               ← Configuração do emulador
│   └── ...
├── docs/
│   ├── DESENVOLVIMENTO.md        ← Este arquivo
│   ├── AUTOEXEC.md               ← Documentação do AUTOEXEC.BAT
│   ├── MANUAL-USO.md             ← Como usar o MSX Air
│   ├── UNAPI-WIFI.md             ← Documentação de WiFi
│   └── outros...
└── README.md
```

## Workflow de Desenvolvimento

### 1. Editar AUTOEXEC.BAT

O arquivo `src/autoexec.bat` controla o que acontece quando o MSX inicia.

**Abrir no VSCode:**
```bash
code src/autoexec.bat
```

**Exemplos de customizações:**

```batch
ECHO Meu projeto MSX Air
SET PATH=A:\TOOLS;A:\TED;A:\SOFARUN;A:\UNAPI;A:\FILEHUNT;A:\MEUAPP
A:\MEUAPP\startup.com
```

### 2. Iniciar o Emulador (com auto-atualização)

```bash
./src/launch-msxair.sh
```

O script automaticamente:
1. ✅ Detecta mudanças em `src/autoexec.bat`
2. ✅ Atualiza o arquivo no disco Nextor
3. ✅ Inicia o openMSX com a configuração
4. ✅ O novo autoexec.bat executa automaticamente no boot

### 3. Testar Mudanças

As mudanças aparecem imediatamente no próximo boot do emulador.

**Reiniciar o MSX dentro do emulador:**
- Pressione `Ctrl+M` dentro da janela do openMSX
- Use menu -> Reset

## Tarefas Comuns

### Modificar variáveis de ambiente PATH

Edite `src/autoexec.bat`:
```batch
SET PATH=A:\TOOLS;A:\UNAPI;A:\MEUDIRETORIO
```

### Desabilitar componentes

Comente linhas no `src/autoexec.bat`:
```batch
REM IF EXIST A:\UNAPI\WAITWIFI.COM A:\UNAPI\WAITWIFI.COM /T
```

### Adicionar código customizado

```batch
ECHO Inicializando aplicação customizada...
A:\MEUAPP\setup.com
IF ERRORLEVEL 1 GOTO error
GOTO fim

:error
ECHO Erro na inicialização!

:fim
```

### Atualizar manualmente (sem iniciar emulador)

```bash
./src/update-autoexec.sh
```

## Scripts Disponíveis

| Script | Função |
|--------|--------|
| `launch-msxair.sh` | Inicia o emulador (atualiza autoexec automaticamente) |
| `update-autoexec.sh` | Copia `src/autoexec.bat` para o disco Nextor |
| `create-hdd-image.sh` | Cria/recria a imagem de disco completa |
| `download-nextor-latest.sh` | Baixa versão mais recente do Nextor |
| `download-hdd-software.sh` | Baixa ferramentas para o HD |
| `create-nextor-hdd.py --install-sofarun <imagem>` | Repara a instalação do SofaRun em HDD existente |
| `setup-unapi.sh` | Configura ambiente UNAPI/WiFi |

## Troubleshooting

### Alterações não aparecem no boot

1. Verifique se o arquivo foi salvo:
   ```bash
   cat src/autoexec.bat
   ```

2. Teste a cópia manual:
   ```bash
   ./src/update-autoexec.sh
   ```

3. Se ainda não funcionar, verifique permissões:
   ```bash
   ls -la src/autoexec.bat
   ```

### Erro: "Falha ao montar disco"

A imagem pode estar em uso. Feche o emulador e aguarde:
```bash
sleep 2
./src/update-autoexec.sh
```

### Erro: "sudo: comando não encontrado"

O script precisa de sudo para acessar o disco. Se estiver em um ambiente sem sudo:
```bash
# Recrie a imagem de disco
./src/create-hdd-image.sh
```

## Arquivo de Configuração Global

Editar `src/msxair.conf` para configurações persistentes:

```bash
# Máquina padrão
MACHINE="Panasonic_FS-A1GT"

# Extensões
EXTENSIONS=("slotexpander" "nextor-ide" "smxwifi" "msxair-flash8mb" "gfx9000")

# Caminho de mídia
MEDIA_DIR="${HOME}/MSX/media"

# UNAPI ativa?
MSXAIR_UNAPI=1
```

## Validação de Mudanças

Checklist antes de fazer commit:

- [ ] `src/autoexec.bat` tem sintaxe válida MS-DOS batch
- [ ] Arquivo salvo sem erros BOM (usar UTF-8 simples)
- [ ] Testado com `./src/launch-msxair.sh`
- [ ] Verificado mensagem de boot no emulador
- [ ] Sem quebra de compatibilidade com ferramentas existentes

## Próximas Melhorias Planejadas

- [ ] Interface gráfica VSCode para editar AUTOEXEC.BAT
- [ ] Validação de sintaxe batch em tempo real
- [ ] Debug remoto de scripts batch
- [ ] Profiler de boot para otimizar velocidade
- [ ] Versionamento de snapshots da configuração

## Mais Informações

- [AUTOEXEC.md](AUTOEXEC.md) - Documentação detalhada do boot script
- [MANUAL-USO.md](MANUAL-USO.md) - Manual de uso
- [UNAPI-WIFI.md](UNAPI-WIFI.md) - Documentação de WiFi
