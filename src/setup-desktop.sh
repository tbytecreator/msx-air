#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE="${SCRIPT_DIR}/msxair.desktop"
LAUNCHER="${SCRIPT_DIR}/launch-msxair.sh"
ICON="${SCRIPT_DIR}/icon-msxair.png"
APPS_DIR="${XDG_DATA_HOME:-${HOME}/.local/share}/applications"
TARGET="${APPS_DIR}/msxair.desktop"

for file in "${TEMPLATE}" "${LAUNCHER}" "${ICON}"; do
  if [[ ! -f "${file}" ]]; then
    echo "[ERROR] Arquivo nao encontrado: ${file}" >&2
    exit 1
  fi
done

chmod +x "${LAUNCHER}"
mkdir -p "${APPS_DIR}"

# Os caminhos do modelo sao substituidos pelos deste clone do projeto
while IFS= read -r line || [[ -n "${line}" ]]; do
  case "${line}" in
    Exec=*) printf 'Exec="%s"\n' "${LAUNCHER}" ;;
    Icon=*) printf 'Icon=%s\n' "${ICON}" ;;
    *) printf '%s\n' "${line}" ;;
  esac
done < "${TEMPLATE}" > "${TARGET}"

echo "[INFO] Atalho do MSX Air instalado em ${TARGET}"
