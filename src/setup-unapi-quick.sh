#!/bin/bash
# UNAPI WiFi Quick Setup - MSX Air
# Autoinstala e valida Internet WiFi no MSX Air

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "╔══════════════════════════════════════════════════════╗"
echo "║   MSX Air - UNAPI WiFi Setup                         ║"
echo "║   Internet WiFi para o emulador MSX                  ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""

# Step 1: Check script availability
if [[ ! -f "${SCRIPT_DIR}/src/setup-unapi.sh" ]]; then
  echo "✗ Script setup-unapi.sh não encontrado"
  exit 1
fi

# Step 2: Validate installation
echo "▶ Validando instalação de UNAPI WiFi..."
if ! "${SCRIPT_DIR}/src/check-unapi-install.sh"; then
  echo ""
  echo "⚠  Instalação incompleta. Continuando com setup..."
fi

# Step 3: Enable UNAPI
echo ""
echo "▶ Ativando UNAPI WiFi..."
if "${SCRIPT_DIR}/src/setup-unapi.sh" enable; then
  echo "✓ UNAPI WiFi ativado com sucesso!"
else
  echo "✗ Erro ao ativar UNAPI WiFi"
  exit 1
fi

# Step 4: Final validation
echo ""
echo "▶ Validando nova configuração..."
if "${SCRIPT_DIR}/src/check-unapi-install.sh"; then
  echo ""
  echo "╔══════════════════════════════════════════════════════╗"
  echo "║   ✓ PRONTO PARA USAR!                               ║"
  echo "╚══════════════════════════════════════════════════════╝"
  echo ""
  echo "📋 Próximas ações:"
  echo ""
  echo "   1️⃣  Iniciar emulador:"
  echo "       cd ${SCRIPT_DIR}"
  echo "       ./src/launch-msxair.sh"
  echo ""
  echo "   2️⃣  No MSX, verificar rede:"
  echo "       A:> TCPIP S"
  echo ""
  echo "   3️⃣  Baixar arquivo via HTTP:"
  echo "       A:> HGET https://example.com/ /l:FILE.TXT"
  echo ""
  echo "   4️⃣  Abrir navegador web:"
  echo "       A:> CD \\FILEHUNT"
  echo "       A:\\FILEHUNT> FH"
  echo ""
  echo "📚 Mais informações:"
  echo "   ${SCRIPT_DIR}/docs/UNAPI-WIFI.md"
  echo ""
else
  echo "✗ Validação final falhou"
  exit 1
fi
