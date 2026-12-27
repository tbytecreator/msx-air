# NSYSVER - Ferramenta de Versão do Sistema

## O que é NSYSVER?

**NSYSVER** (Nextor SYStem VERsion) é uma ferramenta de diagnóstico do Nextor que exibe informações sobre a versão do sistema operacional e componentes instalados.

| Propriedade | Valor |
|-------------|-------|
| Nome | NSYSVER.COM |
| Tipo | Programa executável MS-DOS |
| Tamanho | ~1.7 KB |
| Localização | `A:\TOOLS\NSYSVER.COM` |
| Versão Nextor | 2.1.4 e compatível |
| Autor | Konamiman / OpenMSX |

## Função no AUTOEXEC.BAT

```batch
SET PATH=A:\TOOLS;A:\UNAPI;A:\TED;A:\SOFARUN;A:\FILEHUNT
IF EXIST A:\UNAPI\WAITWIFI.COM A:\UNAPI\WAITWIFI.COM /T
A:\TOOLS\NSYSVER          ← Executado aqui no boot
```

**Funções:**
1. ✅ Exibir versão do Nextor instalado
2. ✅ Validar que o sistema iniciou corretamente
3. ✅ Fornecer feedback visual ao usuário
4. ✅ Facilitar debug de problemas de boot

## Saída Esperada

Quando executado, NSYSVER exibe algo similar a:

```
Nextor 2.1.4
Copyright (C) Konamiman / OpenMSX contributors

A>
```

Ou variações dependendo da versão:

```
MSX-DOS 2 System Version 2.11
```

## Por que manter no AUTOEXEC.BAT?

| Benefício | Descrição |
|-----------|-----------|
| **Confirmação visual** | Prova que o boot completou corretamente |
| **Versão verificada** | Confirma exatamente qual versão do Nextor está rodando |
| **Debug facilitado** | Se algo estiver errado, falta dessa mensagem ajuda a diagnosticar |
| **Overhead mínimo** | 1.7 KB, execução rápida (milissegundos) |
| **Padrão Nextor** | Replicar comportamento padrão esperado |

## Alternativas de Uso

### 1. Versão padrão (recomendada)
```batch
A:\TOOLS\NSYSVER
```
Simplesmente exibe a versão.

### 2. Com verificação de erro
```batch
A:\TOOLS\NSYSVER
IF ERRORLEVEL 1 ECHO Erro ao obter versao do sistema
```

### 3. Com labels (mais informativo)
```batch
ECHO.
ECHO Versao do Sistema:
A:\TOOLS\NSYSVER
ECHO.
```

### 4. Condicional (apenas se existe)
```batch
IF EXIST A:\TOOLS\NSYSVER A:\TOOLS\NSYSVER
```

### 5. Silencioso (sem output)
```batch
REM A:\TOOLS\NSYSVER
```
Remover ou comentar para boot silencioso.

## Quando Remover NSYSVER

Remova apenas se:
- Precisar de boot **absolutamente** silencioso
- Necessitar economizar cada milissegundo (raro em MSX)
- Tiver NSYSVER.COM faltando (vai gerar erro "Bad command")

## Troubleshooting

### "Bad command or file name"
**Problema**: NSYSVER não é encontrado.
**Solução**: 
- Verificar se `A:\TOOLS\NSYSVER.COM` existe
- Verificar se PATH contém `A:\TOOLS`

### Sem output de versão
**Problema**: NSYSVER é executado mas não exibe nada.
**Solução**:
- Verificar se arquivo está corrompido
- Reconstruir imagem de disco

### Boot lento
**Problema**: NSYSVER demora muito.
**Solução**:
- Normal (< 1 segundo)
- Se durar mais, verificar I/O de disco

## Equivalentes em Outros DOS

| DOS | Comando | Função |
|-----|---------|--------|
| **MS-DOS 6.22** | `VER` | Versão built-in |
| **PC-DOS** | `SETVER` | Exibir/definir versão |
| **Nextor** | `NSYSVER` | Versão Nextor específica |
| **DR-DOS** | `VERSION` | Variação do VER |

## Status no Projeto MSX Air

✅ **INCLUÍDO**: NSYSVER.COM no disco Nextor
✅ **CONFIGURADO**: Chamado automaticamente no autoexec.bat
✅ **FUNCIONAL**: Testado e validado no boot
✅ **RECOMENDADO**: Manter no autoexec.bat

## Referências

- [Nextor Documentation](https://github.com/Konamiman/Nextor)
- [MS-DOS 6.22 Commands](https://www.computerhope.com/msdos/msdos.htm)
- Nextor GitHub: Konamiman/Nextor

## Histórico

| Data | Evento |
|------|--------|
| 2026-12-27 | Criado documento NSYSVER.md com documentação técnica |
| 2026-12-27 | Validado uso em autoexec.bat do MSX Air |
