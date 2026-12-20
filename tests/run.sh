#!/usr/bin/env bash
# Kullanım: GODOT=/yol/godot tests/run.sh [smoke]
#   (argümansız)  birim + fizik testleri, ekran gerekmez
#   smoke         tüm mini oyunları başlatıp bitiş akışını dener (xvfb gerekir)
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --import >/dev/null 2>&1 || true
if [ "$1" = "smoke" ]; then
  OUT="$(mktemp -d)"
  xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 -- --shot="$OUT" --mode=smoke | tee "$OUT/log.txt"
  ! grep -q "SMOKE FAIL" "$OUT/log.txt"
else
  "$GODOT" --headless --script res://tests/run_tests.gd
  "$GODOT" --headless --fixed-fps 60 --script res://tests/physics_tests.gd
  "$GODOT" --headless --script res://tests/run_ui.gd
  NET_N=2 NET_ONLY=futbol,mizrak,ponpon "$GODOT" --headless --fixed-fps 60 --script res://tests/net_tests.gd
fi
