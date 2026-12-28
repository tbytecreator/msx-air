#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp=$(mktemp -d)
launcher_pid=""
cleanup() {
  if [[ -n "$launcher_pid" ]]; then
    kill "$launcher_pid" 2>/dev/null || true
    wait "$launcher_pid" 2>/dev/null || true
  fi
  rm -rf -- "$tmp"
}
trap cleanup EXIT
export HOME="$tmp/home"
mkdir -p "$HOME/MSX/media" "$tmp/files" "$tmp/bin"
image="$HOME/MSX/media/msxair-hdd.dsk"

python3 "$ROOT/src/create-nextor-hdd.py" "$image" "$ROOT/src/nextor-boot-files" >/dev/null
offset=$(python3 - "$image" <<'PY'
import struct
import sys
with open(sys.argv[1], "rb") as f:
    f.seek(454)
    print(struct.unpack("<I", f.read(4))[0] * 512)
PY
)
printf 'teste MSX\n' > "$tmp/files/JOGO.ROM"
original=$(sha256sum "$image" | cut -d' ' -f1)
bash "$ROOT/src/importar-hdd.sh" "$tmp/files/JOGO.ROM"
mcopy -i "$image@@$offset" ::/JOGO.ROM "$tmp/export.rom"
cmp "$tmp/files/JOGO.ROM" "$tmp/export.rom"
backups=("$image".backup.*)
[[ ${#backups[@]} -eq 1 ]]
[[ $(sha256sum "${backups[0]}" | cut -d' ' -f1) == "$original" ]]

after=$(sha256sum "$image" | cut -d' ' -f1)
printf 'novo\n' > "$tmp/files/JOGO.ROM"
bash "$ROOT/src/importar-hdd.sh" "$tmp/files/JOGO.ROM"
mcopy -i "$image@@$offset" ::/JOGO.ROM "$tmp/export.rom"
cmp "$tmp/files/JOGO.ROM" "$tmp/export.rom"
backups=("$image".backup.*)
[[ ${#backups[@]} -eq 2 ]]
for backup in "${backups[@]}"; do
  if [[ $(sha256sum "$backup" | cut -d' ' -f1) == "$after" ]]; then
    break
  fi
done
[[ $(sha256sum "$backup" | cut -d' ' -f1) == "$after" ]]

after=$(sha256sum "$image" | cut -d' ' -f1)
printf 'tentativa\n' > "$tmp/files/JOGO.ROM"
printf 'nao deve entrar\n' > "$tmp/files/TOOLS"
if bash "$ROOT/src/importar-hdd.sh" "$tmp/files/JOGO.ROM" "$tmp/files/TOOLS"; then
  echo "Conflito com diretorio deveria falhar" >&2
  exit 1
fi
mdir -i "$image@@$offset" ::/TOOLS/NSYSVER.COM >/dev/null
mcopy -i "$image@@$offset" ::/JOGO.ROM "$tmp/export.rom"
printf 'novo\n' | cmp - "$tmp/export.rom"
[[ $(sha256sum "$image" | cut -d' ' -f1) == "$after" ]]
printf x > "$tmp/files/nome-longo.rom"
if bash "$ROOT/src/importar-hdd.sh" "$tmp/files/nome-longo.rom"; then
  echo "Nome invalido deveria falhar" >&2
  exit 1
fi
printf y > "$tmp/files/NOVO.TXT"
exec 8>"$HOME/MSX/media/.msxair-hdd.lock"
flock -s 8
if bash "$ROOT/src/importar-hdd.sh" "$tmp/files/NOVO.TXT"; then
  echo "Importacao com HDD bloqueado deveria falhar" >&2
  exit 1
fi
flock -u 8
exec 8>&-
[[ $(sha256sum "$image" | cut -d' ' -f1) == "$after" ]]

real_mcopy=$(command -v mcopy)
cat > "$tmp/bin/mcopy" <<'EOF'
#!/usr/bin/env bash
if [[ "${!#}" == "::/JOGO.ROM" ]]; then exit 1; fi
exec "$REAL_MCOPY" "$@"
EOF
chmod +x "$tmp/bin/mcopy"
if REAL_MCOPY="$real_mcopy" PATH="$tmp/bin:$PATH" bash "$ROOT/src/importar-hdd.sh" "$tmp/files/NOVO.TXT" "$tmp/files/JOGO.ROM"; then
  echo "Falha de copia deveria falhar" >&2
  exit 1
fi
[[ $(sha256sum "$image" | cut -d' ' -f1) == "$after" ]]
mcopy -i "$image@@$offset" ::/JOGO.ROM "$tmp/export.rom"
printf 'novo\n' | cmp - "$tmp/export.rom"
if mdir -i "$image@@$offset" ::/NOVO.TXT >/dev/null 2>&1; then
  echo "Arquivo nao deveria existir apos falha" >&2
  exit 1
fi

# addnextor chamado por link no PATH, com caminho relativo
mkdir -p "$tmp/cmd"
ln -s "$ROOT/src/addnextor.sh" "$tmp/cmd/addnextor"
printf 'via addnextor\n' > "$tmp/files/meu.txt"
(cd "$tmp/files" && PATH="$tmp/cmd:$PATH" addnextor meu.txt)
mcopy -i "$image@@$offset" ::/MEU.TXT "$tmp/export.add"
cmp "$tmp/files/meu.txt" "$tmp/export.add"
before_add=$(sha256sum "$image" | cut -d' ' -f1)
printf 'substituido\n' > "$tmp/files/MeU.TxT"
(cd "$tmp/files" && PATH="$tmp/cmd:$PATH" addnextor MeU.TxT)
mcopy -i "$image@@$offset" ::/MEU.TXT "$tmp/export.add"
cmp "$tmp/files/MeU.TxT" "$tmp/export.add"
backups=("$image".backup.*)
for backup in "${backups[@]}"; do
  if [[ $(sha256sum "$backup" | cut -d' ' -f1) == "$before_add" ]]; then
    break
  fi
done
[[ $(sha256sum "$backup" | cut -d' ' -f1) == "$before_add" ]]
if "$tmp/cmd/addnextor" "$tmp/files/NOVO.TXT" "$tmp/files/meu.txt"; then
  echo "addnextor com dois arquivos deveria falhar" >&2
  exit 1
fi

mkdir -p "$tmp/launcher" "$tmp/openmsx-bin"
cp "$ROOT/src/launch-msxair.sh" "$ROOT/src/init-fullscreen.tcl" "$tmp/launcher/"
cat > "$tmp/launcher/msxair.conf" <<'EOF'
MEDIA_DIR="${HOME}/roms/msx"
MACHINE="teste"
EXTENSIONS=("nextor-ide")
WIFI_PRE_START_CMD=""
AUTOSTART_ROM=""
AUTOSTART_DSK=""
EOF
cat > "$tmp/openmsx-bin/openmsx" <<'EOF'
#!/usr/bin/env bash
touch "$TEST_SIGNAL_DIR/started"
while [[ ! -e "$TEST_SIGNAL_DIR/stop" ]]; do sleep 0.1; done
EOF
chmod +x "$tmp/openmsx-bin/openmsx"
export TEST_SIGNAL_DIR="$tmp"
MSXAIR_UNAPI=0 PATH="$tmp/openmsx-bin:$PATH" bash "$tmp/launcher/launch-msxair.sh" >"$tmp/launcher.log" 2>&1 &
launcher_pid=$!
for _ in {1..100}; do
  [[ -e "$tmp/started" ]] && break
  if ! kill -0 "$launcher_pid" 2>/dev/null; then break; fi
  sleep 0.1
done
if [[ ! -e "$tmp/started" ]]; then
  cat "$tmp/launcher.log" >&2
  echo "Launcher nao iniciou" >&2
  exit 1
fi
if bash "$ROOT/src/importar-hdd.sh" "$tmp/files/NOVO.TXT"; then
  echo "Importacao com launcher ativo deveria falhar" >&2
  exit 1
fi
touch "$tmp/stop"
wait "$launcher_pid"
launcher_pid=""
bash "$ROOT/src/importar-hdd.sh" "$tmp/files/NOVO.TXT"
mcopy -i "$image@@$offset" ::/NOVO.TXT "$tmp/export.txt"
cmp "$tmp/files/NOVO.TXT" "$tmp/export.txt"

mkdir -p "$tmp/docker-bin"
cat > "$tmp/docker-bin/dpkg-query" <<'EOF'
#!/usr/bin/env bash
echo "install ok installed"
EOF
cat > "$tmp/docker-bin/xhost" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
cat > "$tmp/docker-bin/docker" <<'EOF'
#!/usr/bin/env bash
touch "$TEST_SIGNAL_DIR/docker-started"
while [[ ! -e "$TEST_SIGNAL_DIR/docker-stop" ]]; do sleep 0.1; done
EOF
chmod +x "$tmp/docker-bin/"*
PATH="$tmp/docker-bin:$PATH" DISPLAY=:123 WAYLAND_DISPLAY= \
  bash "$ROOT/src/docker-run.sh" >"$tmp/docker.log" 2>&1 &
launcher_pid=$!
for _ in {1..100}; do
  [[ -e "$tmp/docker-started" ]] && break
  if ! kill -0 "$launcher_pid" 2>/dev/null; then break; fi
  sleep 0.1
done
if [[ ! -e "$tmp/docker-started" ]]; then
  cat "$tmp/docker.log" >&2
  echo "Launcher Docker nao iniciou" >&2
  exit 1
fi
printf z > "$tmp/files/OUTRO.TXT"
if bash "$ROOT/src/importar-hdd.sh" "$tmp/files/OUTRO.TXT"; then
  echo "Importacao com launcher Docker ativo deveria falhar" >&2
  exit 1
fi
touch "$tmp/docker-stop"
wait "$launcher_pid"
launcher_pid=""

echo "Testes de importacao concluidos."
