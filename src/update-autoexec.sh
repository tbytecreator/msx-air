#!/bin/bash
# Script para atualizar o AUTOEXEC.BAT no disco Nextor do MSX Air
# Permite editar o arquivo no VSCode e copiar para o disco durante desenvolvimento

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
AUTOEXEC_SRC="${SCRIPT_DIR}/autoexec.bat"
HDD_IMAGE="${HOME}/MSX/media/msxair-hdd.dsk"
MOUNT_POINT="/tmp/msx-disk-$$"

# Validar arquivo de origem
if [[ ! -f "${AUTOEXEC_SRC}" ]]; then
  echo "[ERROR] Arquivo não encontrado: ${AUTOEXEC_SRC}" >&2
  exit 1
fi

# Validar imagem de disco
if [[ ! -f "${HDD_IMAGE}" ]]; then
  echo "[ERROR] Imagem de disco não encontrada: ${HDD_IMAGE}" >&2
  exit 1
fi

# Criar ponto de montagem
mkdir -p "${MOUNT_POINT}"

# Calcular offset da primeira partição (Nextor)
# Setor 1008, 512 bytes por setor
OFFSET=$((1008 * 512))

# Montar a partição
echo "[INFO] Montando partição Nextor..."
if ! sudo -A mount -o loop,offset=${OFFSET} "${HDD_IMAGE}" "${MOUNT_POINT}" 2>/dev/null; then
  echo "[ERROR] Falha ao montar disco. Talvez já esteja montado?" >&2
  rm -rf "${MOUNT_POINT}"
  exit 1
fi

# Copiar arquivo
echo "[INFO] Copiando AUTOEXEC.BAT..."
if ! sudo -A cp "${AUTOEXEC_SRC}" "${MOUNT_POINT}/AUTOEXEC.BAT"; then
  echo "[ERROR] Falha ao copiar arquivo" >&2
  sudo -A umount "${MOUNT_POINT}" 2>/dev/null || true
  rm -rf "${MOUNT_POINT}"
  exit 1
fi

# Desmontar
echo "[INFO] Desmontando disco..."
sudo -A umount "${MOUNT_POINT}"
rm -rf "${MOUNT_POINT}"

echo "[INFO] ✓ AUTOEXEC.BAT atualizado com sucesso!"
echo "[INFO] Arquivo: ${AUTOEXEC_SRC}"
echo "[INFO] Disco: ${HDD_IMAGE}"
