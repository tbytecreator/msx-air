#!/usr/bin/env bash

#
# check-unapi-install.sh
#
# Verifica a instalação e disponibilidade do UNAPI WiFi no MSX Air.
# Valida:
#   - ROM UNAPI no repositório
#   - ROM UNAPI no diretório do usuário (se instalada)
#   - Ferramentas UNAPI no hdd-software/
#   - Configuração de smxwifi
#   - Que o HDD será criado com suporte UNAPI
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/msxair.conf"
UNAPI_ROM="${SCRIPT_DIR}/systemroms/extensions/ESPUNAPI_IO.rom"
UNAPI_ROM_USER="${HOME}/.openMSX/share/systemroms/ESPUNAPI_IO.rom"
UNAPI_SHA256="233ef8d636ae8e34038fc281972cd15b194c6affdca453d82339c2e125b73332"
HDD_SOFTWARE="${SCRIPT_DIR}/hdd-software/UNAPI"
REQUIRED_FILES=(
  "HGET.COM"
  "TCPIP.COM"
  "WAITWIFI.COM"
  "TELNET.COM"
  "SNTP.COM"
  "HUB.COM"
  "HUBG.COM"
  "INSTAGR8.COM"
  "SSH.COM"
  "CHKSSH.COM"
  "TFTP.COM"
  "TELNETF.COM"
)

STATUS_OK="✓"
STATUS_WARN="⚠"
STATUS_ERR="✗"
QUIET="${1:-}"

check_file() {
  local file="$1" sha256="$2"
  if [[ ! -f "${file}" ]]; then
    return 1
  fi
  if [[ -n "${sha256}" ]]; then
    echo "${sha256}  ${file}" | sha256sum -c --status 2>/dev/null
  else
    return 0
  fi
}

report_status() {
  local status="$1" section="$2" msg="$3"
  if [[ -z "${QUIET}" ]]; then
    printf "[%s] %s: %s\n" "${status}" "${section}" "${msg}"
  fi
}

check_rom_repo() {
  report_status "" "ROM Repository" "Checking UNAPI ROM..."
  
  if ! check_file "${UNAPI_ROM}" "${UNAPI_SHA256}"; then
    report_status "${STATUS_ERR}" "ROM Repository" "UNAPI ROM not found or invalid: ${UNAPI_ROM}"
    return 1
  fi
  
  report_status "${STATUS_OK}" "ROM Repository" "UNAPI ROM found and valid"
  return 0
}

check_rom_user() {
  if [[ ! -f "${UNAPI_ROM_USER}" ]]; then
    report_status "${STATUS_WARN}" "ROM User" "UNAPI ROM not installed for user (run setup-unapi.sh --enable)"
    return 1
  fi
  
  if ! check_file "${UNAPI_ROM_USER}" "${UNAPI_SHA256}"; then
    report_status "${STATUS_ERR}" "ROM User" "UNAPI ROM exists but SHA256 mismatch: ${UNAPI_ROM_USER}"
    return 1
  fi
  
  report_status "${STATUS_OK}" "ROM User" "UNAPI ROM installed at ${UNAPI_ROM_USER}"
  return 0
}

check_hdd_software() {
  report_status "" "HDD Software" "Checking UNAPI tools..."
  
  if [[ ! -d "${HDD_SOFTWARE}" ]]; then
    report_status "${STATUS_ERR}" "HDD Software" "UNAPI directory not found: ${HDD_SOFTWARE}"
    return 1
  fi
  
  local missing=0
  for file in "${REQUIRED_FILES[@]}"; do
    if [[ ! -f "${HDD_SOFTWARE}/${file}" ]]; then
      report_status "${STATUS_ERR}" "HDD Software" "Missing: ${file}"
      missing=$((missing + 1))
    fi
  done
  
  if [[ ${missing} -gt 0 ]]; then
    report_status "${STATUS_ERR}" "HDD Software" "${missing} file(s) missing"
    return 1
  fi
  
  report_status "${STATUS_OK}" "HDD Software" "All $(echo ${#REQUIRED_FILES[@]}) tools found"
  return 0
}

check_config() {
  report_status "" "Configuration" "Checking msxair.conf..."
  
  if [[ ! -f "${CONFIG_FILE}" ]]; then
    report_status "${STATUS_ERR}" "Configuration" "Config file not found: ${CONFIG_FILE}"
    return 1
  fi
  
  if grep -q '"smxwifi"' "${CONFIG_FILE}"; then
    report_status "${STATUS_OK}" "Configuration" "smxwifi extension enabled"
    return 0
  else
    report_status "${STATUS_WARN}" "Configuration" "smxwifi not in EXTENSIONS (run setup-unapi.sh --enable)"
    return 1
  fi
}

# Main
echo ""
echo "=== MSX Air UNAPI WiFi Installation Check ==="
echo ""

all_ok=0
check_rom_repo || all_ok=$((all_ok + 1))
check_rom_user || all_ok=$((all_ok + 1))
check_hdd_software || all_ok=$((all_ok + 1))
check_config || all_ok=$((all_ok + 1))

echo ""
if [[ ${all_ok} -eq 0 ]]; then
  echo "✓ UNAPI WiFi is fully configured and ready!"
  echo ""
  echo "Next steps:"
  echo "  1. Run: cd /home/tbytecreator/Dev/tbc/msx-air && ./src/docker-run.sh"
  echo "     or: ./src/launch-msxair.sh"
  echo "  2. In MSX: use TCPIP S to check network status"
  echo "  3. Download files with: HGET https://example.com/ /l:FILE.TXT"
  echo ""
  exit 0
else
  echo "✗ UNAPI WiFi configuration incomplete (${all_ok} issue(s) found)"
  echo ""
  echo "To fix:"
  echo "  1. Run: ./src/setup-unapi.sh --enable"
  echo "  2. Run this check again: ./src/check-unapi-install.sh"
  echo ""
  exit 1
fi
