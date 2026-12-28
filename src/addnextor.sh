#!/usr/bin/env bash

# Copia ou sobrescreve um arquivo na raiz do HD Nextor: addnextor <nomedoarquivo>

set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Uso: addnextor <nomedoarquivo>" >&2
  exit 1
fi

# readlink -f permite chamar o comando por um link simbolico no PATH
SCRIPT_DIR="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"

exec bash "${SCRIPT_DIR}/importar-hdd.sh" "$1"
