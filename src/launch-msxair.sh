#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/msxair.conf"

if [[ ! -f "${CONFIG_FILE}" ]]; then
  echo "[ERROR] Arquivo de configuracao nao encontrado: ${CONFIG_FILE}" >&2
  exit 1
fi

# shellcheck source=/dev/null
source "${CONFIG_FILE}"

case "${MSXAIR_UNAPI:-1}" in
  0) ;;
  1)
    if [[ -n "${AUTOSTART_ROM}" ]]; then
      echo "[ERROR] UNAPI pode ocupar o slot de AUTOSTART_ROM. Desative UNAPI com MSXAIR_UNAPI=0 para carregar a ROM." >&2
      exit 1
    fi
    unapi_added=0
    for ext in "${EXTENSIONS[@]}"; do
      if [[ "${ext}" == "smxwifi" ]]; then
        unapi_added=1
        break
      fi
    done
    if [[ "${unapi_added}" == 0 ]]; then
      EXTENSIONS+=("smxwifi")
    fi
    ;;
  *)
    echo "[ERROR] MSXAIR_UNAPI deve ser 0 ou 1." >&2
    exit 1
    ;;
esac

if [[ "${MSXAIR_UNAPI:-1}" == 1 && ! -f /.dockerenv && ! -f /run/.containerenv ]]; then
  unapi_rom="${SCRIPT_DIR}/systemroms/extensions/ESPUNAPI_IO.rom"
  unapi_rom_dest="${HOME}/.openMSX/share/systemroms/ESPUNAPI_IO.rom"
  unapi_sha256="233ef8d636ae8e34038fc281972cd15b194c6affdca453d82339c2e125b73332"
  if [[ ! -f "${unapi_rom}" ]] || ! echo "${unapi_sha256}  ${unapi_rom}" | sha256sum -c --status; then
    echo "[ERROR] BIOS UNAPI ausente ou invalida: ${unapi_rom}" >&2
    exit 1
  fi
  mkdir -p "$(dirname "${unapi_rom_dest}")"
  if [[ -L "${unapi_rom_dest}" ]]; then
    echo "[ERROR] BIOS UNAPI de destino e um link simbolico: ${unapi_rom_dest}" >&2
    exit 1
  fi
  cp -n -- "${unapi_rom}" "${unapi_rom_dest}"
  if ! echo "${unapi_sha256}  ${unapi_rom_dest}" | sha256sum -c --status; then
    echo "[ERROR] BIOS UNAPI existente difere da versao esperada: ${unapi_rom_dest}" >&2
    exit 1
  fi
fi

# Garante que as system ROMs estão acessíveis (especialmente importante em container)
if [[ -f "${SCRIPT_DIR}/ensure-systemroms.sh" ]]; then
  bash "${SCRIPT_DIR}/ensure-systemroms.sh" || true
fi

# Valida disponibilidade de ROMs do sistema
validate_system_roms() {
  echo "[INFO] Validando disponibilidade de system ROMs..."
  
  # Procura pelos diretórios de ROMs em ordem de preferência
  local roms_dir=""
  
  if [[ -d "/usr/share/openmsx/systemroms" ]]; then
    roms_dir="/usr/share/openmsx/systemroms"
  elif [[ -d "${HOME}/.local/share/openmsx/systemroms" ]]; then
    roms_dir="${HOME}/.local/share/openmsx/systemroms"
  elif [[ -d "${HOME}/.var/app/org.openmsx.openMSX/data/share/openmsx/systemroms" ]]; then
    roms_dir="${HOME}/.var/app/org.openmsx.openMSX/data/share/openmsx/systemroms"
  else
    echo "[WARN] Nenhum diretório de system ROMs encontrado"
    return 1
  fi
  
  if [[ ! -d "${roms_dir}" ]]; then
    return 1
  fi
  
  # Extrai o name da máquina (ex: Panasonic_FS-A1GT -> panasonic)
  local machine_vendor
  machine_vendor=$(echo "${MACHINE}" | cut -d'_' -f1 | tr '[:upper:]' '[:lower:]')
  
  # Verifica se há ROMs para o fabricante da máquina
  if ! find "${roms_dir}/machines" -type d -iname "${machine_vendor}" >/dev/null 2>&1; then
    echo "[WARN] Diretório de ROMs para '${machine_vendor}' nao encontrado em ${roms_dir}/machines"
    echo "[WARN] ROMs disponíveis: $(ls -1 ${roms_dir}/machines 2>/dev/null | tr '\n' ',' | sed 's/,$//')"
    return 1
  fi
  
  local rom_count
  rom_count=$(find "${roms_dir}/machines" -type d -iname "${machine_vendor}" -exec find {} -maxdepth 1 -name "*.rom" \; 2>/dev/null | wc -l)
  echo "[INFO] ✓ Encontrado $rom_count arquivo(s) ROM para ${machine_vendor}"
  return 0
}

# Valida ROMs, mas continua mesmo se falhar (openMSX pode ter fallback)
if ! validate_system_roms; then
  echo "[WARN] Verificacao de ROMs inconclusa. O openMSX pode nao conseguir iniciar."
  echo "[WARN] Execute: ${SCRIPT_DIR}/copy-systemroms.sh"
fi

if ! command -v openmsx >/dev/null 2>&1; then
  if ! command -v flatpak >/dev/null 2>&1; then
    echo "[ERROR] openMSX nao encontrado e Flatpak nao esta instalado." >&2
    exit 1
  fi
  
  if ! flatpak info org.openmsx.openMSX >/dev/null 2>&1; then
    echo "[ERROR] openMSX nao esta instalado via Flatpak. Execute: ./openmsx-install.sh" >&2
    exit 1
  fi
  
  # Para Flatpak, garantir que os ROMs estejam acessíveis
  # Usar um bind mount via Flatpak --filesystem para expor /home
  OPENMSX_CMD="flatpak run --filesystem=home org.openmsx.openMSX"
else
  OPENMSX_CMD="openmsx"
fi

mkdir -p "${MEDIA_DIR}"


# Preparacao da imagem de disco para Sunrise IDE
setup_sunrise_ide() {
  local hdd_image="${HOME}/MSX/media/msxair-hdd.dsk"
  local nextor_dir="${SCRIPT_DIR}/nextor-boot-files"
  mkdir -p "$(dirname "${hdd_image}")"
  
  if [[ ! -f "${hdd_image}" ]]; then
    echo "[INFO] Preparando imagem de disco para Sunrise IDE..."

    # Garante arquivos Nextor mais recentes antes de criar a imagem
    if [[ -f "${SCRIPT_DIR}/download-nextor-latest.sh" ]]; then
      echo "[INFO] Verificando/baixando Nextor mais recente (2.1.4)..."
      bash "${SCRIPT_DIR}/download-nextor-latest.sh" || \
        echo "[WARN] Falha ao baixar Nextor mais recente, usando arquivos existentes."
    fi

    if [[ -f "${SCRIPT_DIR}/download-hdd-software.sh" ]]; then
      echo "[INFO] Verificando/baixando TED e SofaRun para o HD..."
      bash "${SCRIPT_DIR}/download-hdd-software.sh" || \
        echo "[WARN] Falha ao baixar TED/SofaRun, o HD sera criado sem eles."
    fi

    if [[ -f "${SCRIPT_DIR}/create-nextor-hdd.py" ]]; then
      echo "[INFO] Criando imagem HDD com Nextor via create-nextor-hdd.py"
      python3 "${SCRIPT_DIR}/create-nextor-hdd.py" "${hdd_image}" "${nextor_dir}" "${MEDIA_DIR}" "${SCRIPT_DIR}/hdd-software" <<< "s"
    else
      echo "[ERROR] Script create-nextor-hdd.py nao encontrado em ${SCRIPT_DIR}" >&2
      echo "[ERROR] Execute a partir do diretorio src/ do projeto MSX Air." >&2
      return 1
    fi
  else
    echo "[INFO] Imagem de disco ja existe: ${hdd_image}"
    if [[ -f "${SCRIPT_DIR}/create-nextor-hdd.py" ]]; then
      if ! python3 "${SCRIPT_DIR}/create-nextor-hdd.py" --install-sofarun "${hdd_image}" --locked; then
        echo "[WARN] Nao foi possivel reparar SofaRun no HDD existente; execute: python3 ${SCRIPT_DIR}/create-nextor-hdd.py --install-sofarun ${hdd_image}" >&2
      fi
    fi
  fi
}

if [[ -n "${WIFI_PRE_START_CMD}" ]]; then
  echo "[INFO] Executando preparacao de rede no host"
  eval "${WIFI_PRE_START_CMD}"
fi

# Configura Sunrise IDE se extensao estiver ativa
if [[ "${EXTENSIONS[*]}" =~ "ide" ]] || [[ "${EXTENSIONS[*]}" =~ "IDE" ]]; then
  mkdir -p "${HOME}/MSX/media"
  if ! command -v flock >/dev/null 2>&1; then
    echo "[ERROR] flock nao encontrado; nao e possivel proteger o acesso ao HDD." >&2
    exit 1
  fi
  exec 9>"${HOME}/MSX/media/.msxair-hdd.lock"
  if ! flock -n -s 9; then
    echo "[ERROR] HDD em uso por uma importacao. Tente novamente depois." >&2
    exit 1
  fi
  setup_sunrise_ide
fi

# Cria floppy FAT12 vazio no host para evitar "not ready reading drive A:" do Nextor.
# O FS-A1GT tem drive de disquete interno; sem disco em A:, o Nextor trava.
# Criamos aqui (antes do sandbox Flatpak) e passamos via -diska na linha de comando.
EMPTY_FLOPPY="${HOME}/MSX/media/msxair-empty-floppy.dsk"
if [[ ! -f "${EMPTY_FLOPPY}" ]]; then
  mkdir -p "$(dirname "${EMPTY_FLOPPY}")"
  python3 - "${EMPTY_FLOPPY}" <<'PYEOF'
import sys, struct
p = sys.argv[1]
d = bytearray(1440 * 512)
b = bytearray(512)
b[0:3] = b'\xeb\x3c\x90'; b[3:11] = b'MSXDOS  '
struct.pack_into('<H', b, 11, 512); b[13] = 2
struct.pack_into('<H', b, 14, 1);   b[16] = 2
struct.pack_into('<H', b, 17, 112); struct.pack_into('<H', b, 19, 1440)
b[21] = 0xF9; struct.pack_into('<H', b, 22, 3)
struct.pack_into('<H', b, 24, 9);   struct.pack_into('<H', b, 26, 2)
b[510] = 0x55; b[511] = 0xAA; d[0:512] = b
d[512] = 0xF9; d[513] = 0xFF; d[514] = 0xFF       # FAT1
d[4*512] = 0xF9; d[4*512+1] = 0xFF; d[4*512+2] = 0xFF  # FAT2
open(p, 'wb').write(d)
PYEOF
  echo "[INFO] Floppy vazio criado: ${EMPTY_FLOPPY}"
fi

# Instala as extensoes do projeto no diretorio de usuario do openMSX
mkdir -p "${HOME}/.openMSX/share/extensions"
for ext_xml in nextor-ide.xml msxair-flash8mb.xml; do
  if [[ -f "${SCRIPT_DIR}/${ext_xml}" ]]; then
    cp -f "${SCRIPT_DIR}/${ext_xml}" "${HOME}/.openMSX/share/extensions/${ext_xml}"
  fi
done

# Prepara o script Tcl: para Flatpak, copia para local acessivel
TCL_SCRIPT="${SCRIPT_DIR}/init-fullscreen.tcl"

if [[ "${OPENMSX_CMD}" == *"flatpak"* ]]; then
  FLATPAK_DATA_DIR="${HOME}/.var/app/org.openmsx.openMSX/data"
  mkdir -p "${FLATPAK_DATA_DIR}"

  if [[ -f "${TCL_SCRIPT}" ]]; then
    cp -f "${TCL_SCRIPT}" "${FLATPAK_DATA_DIR}/init-fullscreen.tcl"
    TCL_SCRIPT="${FLATPAK_DATA_DIR}/init-fullscreen.tcl"
    echo "[INFO] Script TCL copiado para sandbox Flatpak: ${TCL_SCRIPT}"
  else
    echo "[ERROR] Script TCL nao encontrado: ${TCL_SCRIPT}." >&2
    exit 1
  fi
else
  if [[ ! -f "${TCL_SCRIPT}" ]]; then
    echo "[ERROR] Script TCL nao encontrado: ${TCL_SCRIPT}." >&2
    exit 1
  fi
fi

# Monta os argumentos do OpenMSX
args=()

# Atualizar AUTOEXEC.BAT no disco Nextor (se arquivo foi editado)
if [[ -f "${SCRIPT_DIR}/autoexec.bat" ]]; then
  if [[ -f "${SCRIPT_DIR}/update-autoexec.sh" ]]; then
    echo "[INFO] Atualizando AUTOEXEC.BAT no disco Nextor..."
    if bash "${SCRIPT_DIR}/update-autoexec.sh" >/dev/null 2>&1; then
      echo "[INFO] ✓ AUTOEXEC.BAT atualizado"
    else
      echo "[WARN] Falha ao atualizar AUTOEXEC.BAT (continuando...)"
    fi
  fi
fi

if [[ -n "${TCL_SCRIPT}" ]]; then
  args+=( -script "${TCL_SCRIPT}" )
fi
args+=( -machine "${MACHINE}" )

for ext in "${EXTENSIONS[@]}"; do
  # Os subslots proprios do flash 8MB exigem um slot primario (slot B).
  if [[ "${ext}" == "msxair-flash8mb" ]]; then
    args+=( -extb "${ext}" )
  else
    args+=( -ext "${ext}" )
  fi
done

# Adiciona disco rígido IDE se extensao estiver ativa
if [[ "${EXTENSIONS[*]}" =~ "ide" ]] || [[ "${EXTENSIONS[*]}" =~ "IDE" ]]; then
  HDD_PATH="${HOME}/MSX/media/msxair-hdd.dsk"
  if [[ -f "${HDD_PATH}" ]]; then
    args+=( -hda "${HDD_PATH}" )
  else
    echo "[WARN] Imagem HDD nao encontrada: ${HDD_PATH}. IDE sem disco."
  fi
fi

if [[ -n "${AUTOSTART_ROM}" ]]; then
  args+=( -cart "${AUTOSTART_ROM}" )
fi

# Usa floppy vazio em A: (apenas se o usuario nao definiu AUTOSTART_DSK)
if [[ -z "${AUTOSTART_DSK}" ]] && [[ -f "${EMPTY_FLOPPY}" ]]; then
  args+=( -diska "${EMPTY_FLOPPY}" )
fi

if [[ -n "${AUTOSTART_DSK}" ]]; then
  args+=( -diska "${AUTOSTART_DSK}" )
fi

echo "[INFO] Iniciando openMSX em tela cheia com maquina ${MACHINE}"
echo "[INFO] Iniciando ${OPENMSX_CMD} ${args[*]}"
exec ${OPENMSX_CMD} "${args[@]}"
