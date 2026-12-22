#!/bin/bash
# Cek cepat: semua skrip harus bisa dimuat. Ganti lokasi Godot lewat variabel G.
# Lokasi Godot: variabel G, atau tests/godot_lokal.sh (tidak ikut git), atau "godot" di PATH.
[ -z "$G" ] && [ -f "$(dirname "$0")/godot_lokal.sh" ] && . "$(dirname "$0")/godot_lokal.sh"
export G="${G:-godot}"
command -v "$G" >/dev/null || { echo "Godot tidak ditemukan. Jalankan: G=/jalur/ke/godot bash $0"; exit 1; }
cd "$(dirname "$0")/.." || exit 1
o=$(timeout 40 "$G" --headless --path . --import 2>&1)
echo "$o" | grep -q "DONE" || { echo "Godot tidak jalan:"; echo "$o" | head; exit 1; }
e=$(echo "$o" | grep -E "SCRIPT ERROR|Parse Error|Compile Error|SHADER ERROR|gd:[0-9]+")
[ -z "$e" ] && echo "SKRIP OK" || { echo "$e" | head -20; exit 1; }
