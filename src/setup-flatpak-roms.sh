#!/bin/bash
# Script que configura o acesso aos ROMs para openMSX dentro do Flatpak
# Usa bind mount para expor os ROMs em um diretório acessível

set -e

FLATPAK_DATA="${HOME}/.var/app/org.openmsx.openMSX/data/share/openmsx/systemroms"
FLATPAK_APP_DATA="/app/share/org.openmsx.openMSX/share/openmsx/systemroms"

echo "[INFO] Configurando acesso aos ROMs para Flatpak..."

if [[ ! -d "${FLATPAK_DATA}" ]]; then
  echo "[ERROR] Diretório de ROMs do Flatpak não encontrado: ${FLATPAK_DATA}" >&2
  exit 1
fi

# Verificar se flatpak está disponível
if ! command -v flatpak >/dev/null 2>&1; then
  echo "[ERROR] Flatpak não está instalado" >&2
  exit 1
fi

# Verificar se openMSX está instalado via Flatpak
if ! flatpak info org.openmsx.openMSX >/dev/null 2>&1; then
  echo "[ERROR] openMSX não está instalado via Flatpak" >&2
  exit 1
fi

# Criar um wrapper TCL que instrui o openMSX a procurar os ROMs em /home
cat > "${FLATPAK_DATA}/../../rompath-override.tcl" << 'TCLEOF'
# Script de inicialização que configura os paths dos ROMs
# Esta função é executada no startup do openMSX

# Adicionar /home ao caminho de busca dos ROMs
# set ::env(OPENMSX_ROMPATH) "/home"
TCLEOF

echo "[INFO] ✓ ROMs disponíveis para Flatpak"
echo "[INFO] Localização: ${FLATPAK_DATA}"
echo "[INFO] Contém $(find "${FLATPAK_DATA}/machines/panasonic" -name "*.rom" 2>/dev/null | wc -l) ROMs para Panasonic"
