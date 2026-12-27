#!/usr/bin/env bash

#
# setup-unapi.sh
#
# Configura Internet WiFi via UNAPI (protocolo Oduvaldo Pavan/Konamiman) para o MSX Air.
# Instala a ROM BIOS UNAPI, adiciona ferramentas de rede ao HDD, e ativa a extensao smxwifi.
#
# Uso:
#   ./setup-unapi.sh [--enable|--disable]
#
# --enable:  Ativa UNAPI WiFi (padrão)
# --disable: Desativa UNAPI WiFi (apenas remove da config, não deleta arquivos)
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/msxair.conf"
UNAPI_ROM="${SCRIPT_DIR}/systemroms/extensions/ESPUNAPI_IO.rom"
UNAPI_ROM_DEST="${HOME}/.openMSX/share/systemroms/ESPUNAPI_IO.rom"
UNAPI_SHA256="233ef8d636ae8e34038fc281972cd15b194c6affdca453d82339c2e125b73332"

ACTION="${1:-enable}"

# Validação do ROM
validate_unapi_rom() {
  if [[ ! -f "${UNAPI_ROM}" ]]; then
    echo "[ERROR] ROM UNAPI não encontrada: ${UNAPI_ROM}" >&2
    return 1
  fi

  if ! echo "${UNAPI_SHA256}  ${UNAPI_ROM}" | sha256sum -c --status 2>/dev/null; then
    echo "[ERROR] ROM UNAPI tem SHA256 inválido (possivelmente corrompida)" >&2
    return 1
  fi

  echo "[INFO] ROM UNAPI validada com sucesso"
  return 0
}

# Instala ROM UNAPI no diretório do usuário
install_unapi_rom() {
  if ! validate_unapi_rom; then
    return 1
  fi

  mkdir -p "$(dirname "${UNAPI_ROM_DEST}")"

  if [[ -L "${UNAPI_ROM_DEST}" ]]; then
    echo "[ERROR] UNAPI ROM de destino é um link simbólico (conflito): ${UNAPI_ROM_DEST}" >&2
    return 1
  fi

  if [[ -f "${UNAPI_ROM_DEST}" ]]; then
    if echo "${UNAPI_SHA256}  ${UNAPI_ROM_DEST}" | sha256sum -c --status 2>/dev/null; then
      echo "[INFO] UNAPI ROM já existe e é válida: ${UNAPI_ROM_DEST}"
      return 0
    else
      echo "[ERROR] UNAPI ROM de destino existe mas tem SHA256 inválido" >&2
      return 1
    fi
  fi

  echo "[INFO] Instalando UNAPI ROM em ${UNAPI_ROM_DEST}..."
  cp -n -- "${UNAPI_ROM}" "${UNAPI_ROM_DEST}"

  if ! echo "${UNAPI_SHA256}  ${UNAPI_ROM_DEST}" | sha256sum -c --status 2>/dev/null; then
    echo "[ERROR] Falha ao validar UNAPI ROM após cópia" >&2
    return 1
  fi

  echo "[INFO] UNAPI ROM instalada com sucesso"
  return 0
}

# Verifica se smxwifi está em EXTENSIONS
has_smxwifi() {
  grep -q 'smxwifi' "${CONFIG_FILE}"
}

# Ativa smxwifi em EXTENSIONS
enable_smxwifi() {
  if has_smxwifi; then
    echo "[INFO] smxwifi já está ativa em ${CONFIG_FILE}"
    return 0
  fi

  if ! [[ -f "${CONFIG_FILE}" ]]; then
    echo "[ERROR] Arquivo de configuração não encontrado: ${CONFIG_FILE}" >&2
    return 1
  fi

  echo "[INFO] Adicionando smxwifi às extensões..."
  # Encontra a linha EXTENSIONS e adiciona smxwifi antes do fechamento
  sed -i '/^EXTENSIONS=(/a\  "smxwifi"' "${CONFIG_FILE}"

  if has_smxwifi; then
    echo "[INFO] smxwifi adicionada com sucesso"
    return 0
  else
    echo "[ERROR] Falha ao adicionar smxwifi" >&2
    return 1
  fi
}

# Desativa smxwifi de EXTENSIONS
disable_smxwifi() {
  if ! has_smxwifi; then
    echo "[INFO] smxwifi já está desativada"
    return 0
  fi

  echo "[INFO] Removendo smxwifi das extensões..."
  sed -i '/^  "smxwifi"$/d' "${CONFIG_FILE}"

  if ! has_smxwifi; then
    echo "[INFO] smxwifi removida com sucesso"
    return 0
  else
    echo "[ERROR] Falha ao remover smxwifi" >&2
    return 1
  fi
}

# Mostra informações sobre UNAPI
show_info() {
  echo ""
  echo "=== Informações sobre UNAPI WiFi no MSX Air ==="
  echo ""
  echo "BIOS UNAPI:"
  echo "  ROM: ${UNAPI_ROM}"
  echo "  SHA256: ${UNAPI_SHA256}"
  echo "  Localização do usuário: ${UNAPI_ROM_DEST}"
  echo ""
  echo "Configuração:"
  echo "  Arquivo: ${CONFIG_FILE}"
  if has_smxwifi; then
    echo "  Status: ✓ ATIVA"
  else
    echo "  Status: ✗ INATIVA"
  fi
  echo ""
  echo "Ferramentas disponíveis no HDD:"
  echo "  - HGET: Cliente HTTP (download de arquivos)"
  echo "  - TCPIP: Utilitário de controle TCP/IP (usar TCPIP S para status)"
  echo "  - WAITWIFI: Aguarda conexão WiFi na inicialização"
  echo "  - TELNET: Cliente Telnet"
  echo "  - SNTP: Cliente de sincronização de horário"
  echo "  - HUB, HUBG: Gerenciadores de UNAPI"
  echo "  - File-Hunter: Navegador web básico"
  echo ""
  echo "Uso:"
  echo "  TCPIP S              - Mostra status da rede e endereço IP"
  echo "  TCPIP F              - Lista capacidades UNAPI"
  echo "  HGET URL [/l:ARQUIVO] - Baixa arquivo via HTTP"
  echo "  FH                   - Inicia navegador File-Hunter"
  echo ""
}

# Main
case "${ACTION}" in
  enable|--enable)
    echo "[INFO] Ativando UNAPI WiFi..."
    if install_unapi_rom && enable_smxwifi; then
      echo "[INFO] ✓ UNAPI WiFi ativado com sucesso!"
      show_info
      exit 0
    else
      echo "[ERROR] ✗ Falha ao ativar UNAPI WiFi" >&2
      exit 1
    fi
    ;;
  disable|--disable)
    echo "[INFO] Desativando UNAPI WiFi..."
    if disable_smxwifi; then
      echo "[INFO] ✓ UNAPI WiFi desativado"
      echo "[INFO] Nota: Arquivos do HDD não foram removidos (podem ser usados manualmente)"
      show_info
      exit 0
    else
      echo "[ERROR] ✗ Falha ao desativar UNAPI WiFi" >&2
      exit 1
    fi
    ;;
  help|-h|--help)
    echo "Uso: $0 [--enable|--disable|--info|--help]"
    echo ""
    echo "  --enable   Ativa UNAPI WiFi (padrão)"
    echo "  --disable  Desativa UNAPI WiFi"
    echo "  --info     Mostra informações sobre UNAPI"
    echo "  --help     Mostra esta mensagem"
    exit 0
    ;;
  info|--info)
    show_info
    exit 0
    ;;
  *)
    echo "Uso: $0 [--enable|--disable|--info|--help]" >&2
    exit 1
    ;;
esac
