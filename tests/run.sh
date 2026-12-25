#!/bin/bash
# Menjalankan semua uji main bersamaan (di bawah satu menit).
# Lokasi Godot: variabel G, atau tests/godot_lokal.sh (tidak ikut git), atau "godot" di PATH.
[ -z "$G" ] && [ -f "$(dirname "$0")/godot_lokal.sh" ] && . "$(dirname "$0")/godot_lokal.sh"
export G="${G:-godot}"
command -v "$G" >/dev/null || { echo "Godot tidak ditemukan. Jalankan: G=/jalur/ke/godot bash $0"; exit 1; }
cd "$(dirname "$0")/.." || exit 1
bash tests/check.sh || exit 1
timeout 50 "$G" --headless --path . res://tests/bahasa.tscn 2>&1 | grep -E "bahasa:|GAGAL|SCRIPT"; [ ${PIPESTATUS[0]} = 0 ] || exit 1
d=$(mktemp -d); f=0
for t in nav patrol hide exit edit bad good secret; do timeout 50 "$G" --headless --path . res://tests/play.tscn -- $t > "$d/$t" 2>&1 & done; wait
for t in nav patrol hide exit edit bad good secret; do
  grep -E "GAGAL|SCRIPT|gd:|patroli:" "$d/$t" | head -12
  grep -q "$t: LULUS" "$d/$t" && echo "$t LULUS" || { echo "$t TIDAK LULUS"; f=1; }
done; exit $f
