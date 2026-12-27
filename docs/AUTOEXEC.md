# AUTOEXEC.BAT - Configuração do Nextor Boot

## O que é?

O arquivo `autoexec.bat` é o script de inicialização do Nextor (MS-DOS moderno para MSX) que é executado automaticamente quando o MSX Air inicia.

## Localização

- **Editar**: `/home/tbytecreator/Dev/tbc/msx-air/src/autoexec.bat`
- **Destino**: Partição 1 (Nextor) da imagem de disco `/home/tbytecreator/MSX/media/msxair-hdd.dsk`

## Como editar

1. Abra o arquivo `src/autoexec.bat` no VSCode
2. Faça as alterações desejadas
3. Salve o arquivo
4. Use um dos métodos abaixo para copiar para o disco:

### Método 1: Atualizar manualmente (antes de iniciar o emulador)

```bash
cd /home/tbytecreator/Dev/tbc/msx-air
./src/update-autoexec.sh
```

### Método 2: Automático ao iniciar (recomendado)

Simplesmente execute o launcher normal:

```bash
./src/launch-msxair.sh
```

O script atualizará o `AUTOEXEC.BAT` automaticamente se o arquivo foi modificado.

## Variáveis de Ambiente

O autoexec.bat padrão define:

```batch
SET PATH=A:\TOOLS;A:\UNAPI;A:\TED;A:\SOFARUN;A:\FILEHUNT
```

**Composição:**
- `A:\TOOLS` - Ferramentas Nextor (utilitários críticos)
- `A:\UNAPI` - Utilitários de rede WiFi  
- `A:\TED` - Editor de texto
- `A:\SOFARUN` - Framework
- `A:\FILEHUNT` - Navegador de arquivos

**Nota**: Para sintaxe completa e validação de comandos Nextor, consulte [NEXTOR-SYNTAX.md](NEXTOR-SYNTAX.md).

Adicione novos diretórios ao PATH conforme necessário.

## Exemplo de Customizações

### Desabilitar WiFi na inicialização

Remova ou comente a linha:
```batch
IF EXIST A:\UNAPI\WAITWIFI.COM A:\UNAPI\WAITWIFI.COM /T
```

### Adicionar comando customizado

```batch
ECHO.
ECHO  MSX Air - Nextor 2.1.4
ECHO.
SET PATH=A:\TOOLS;A:\TED;A:\SOFARUN;A:\UNAPI;A:\FILEHUNT
IF EXIST A:\UNAPI\WAITWIFI.COM A:\UNAPI\WAITWIFI.COM /T
A:\TOOLS\NSYSVER
REM Seu comando aqui
ECHO.
```

## Troubleshooting

### Alterações não aparecem

1. Verifique se o arquivo foi salvo: `cat src/autoexec.bat`
2. Execute manualmente: `./src/update-autoexec.sh`
3. Verifique permissões sudo (o script precisa de acesso privilegiado)

### Erro: "Falha ao montar disco"

A imagem de disco pode estar em uso:
- Feche o emulador se estiver aberto
- Aguarde alguns segundos
- Tente novamente

### Erro: "AUTOEXEC.BAT not found"

A partição Nextor pode estar corrompida. Recrie a imagem:
```bash
./src/create-hdd-image.sh
```

## Nota de Desenvolvimento

Como estamos em desenvolvimento, o autoexec.bat pode ser modificado frequentemente. O sistema está configurado para:

1. Detectar mudanças no arquivo `src/autoexec.bat`
2. Copiar automaticamente para a partição Nextor antes de iniciar o emulador
3. Permitir teste rápido de mudanças sem reconstruir a imagem de disco completa

## Formato do Arquivo

- Deve ser um arquivo de texto simples (ASCII/ANSI)
- Linhas terminadas com `\n` (Unix-style) ou `\r\n` (DOS-style) são ambas aceitas
- O arquivo será copiado como-está; conversão de codificação é feita automaticamente

## Referências

- [Nextor Documentation](https://github.com/Konamiman/Nextor)
- [MS-DOS Batch File Format](https://en.wikipedia.org/wiki/Batch_file)
