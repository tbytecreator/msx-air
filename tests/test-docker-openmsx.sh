#!/usr/bin/env bash
set -euo pipefail

image="${1:-msxair:bookworm}"
unapi="${2:-1}"
preconfigured="${3:-0}"

docker run --rm -i \
  -e SDL_VIDEODRIVER=offscreen \
  -e SDL_AUDIODRIVER=dummy \
  -e MSXAIR_UNAPI="$unapi" \
  -e TEST_PRECONFIGURED_SMXWIFI="$preconfigured" \
  "$image" bash -s <<'SH'
set -euo pipefail

if [[ "$TEST_PRECONFIGURED_SMXWIFI" == 1 ]]; then
  printf '\nEXTENSIONS=("nextor-ide" "smxwifi")\n' >> /opt/msxair/src/msxair.conf
fi

openmsx -v | grep -Fx 'openMSX 22.0'
if ldd /usr/bin/openmsx | grep -q 'not found'; then
  echo "Bibliotecas do openMSX ausentes" >&2
  exit 1
fi
for extension in programmabledevice smxwifi nextor-ide slotexpander msxair-flash8mb gfx9000; do
  test -f "/usr/share/openmsx/extensions/${extension}.xml"
done

cat >> /opt/msxair/src/init-fullscreen.tcl <<'TCL'
after time 8 {
    set f [open /tmp/msxair-boot-check w]
    puts $f "machine=[machine_info config_name]"
    puts $f "extensions=[list_extensions]"
    puts $f "hdd=[hda]"
    puts $f "floppy=[diska]"
    close $f
    exit
}
TCL

timeout 90 /opt/msxair/src/launch-msxair.sh
grep -Fx 'machine=Panasonic_FS-A1GT' /tmp/msxair-boot-check
if [[ "$TEST_PRECONFIGURED_SMXWIFI" == 1 ]]; then
  expected='nextor-ide smxwifi'
else
  expected='slotexpander nextor-ide smxwifi msxair-flash8mb gfx9000'
fi
if [[ "$MSXAIR_UNAPI" != 1 ]]; then
  expected="${expected/ smxwifi/}"
fi
grep -Fx "extensions=$expected" /tmp/msxair-boot-check
grep -Fx 'hdd=hda: /root/MSX/media/msxair-hdd.dsk' /tmp/msxair-boot-check
grep -Fx 'floppy=diska: /root/MSX/media/msxair-empty-floppy.dsk' /tmp/msxair-boot-check
SH
