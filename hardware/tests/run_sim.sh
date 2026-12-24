#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT="${2:-$ROOT/build/sim}"
TOOL="${1:-xsim}"
mkdir -p "$OUT"
cd "$OUT"
sources=("$ROOT/hardware/rtl/video_timing_1080p60.sv"
         "$ROOT/hardware/rtl/color_bars.sv"
         "$ROOT/hardware/rtl/hdmi_test_pattern.sv"
         "$ROOT/hardware/tests/tb_hdmi_test_pattern.sv")
case "$TOOL" in
  xsim)
    xvlog -sv "${sources[@]}"
    xelab tb_hdmi_test_pattern -s hdmi_pattern_sim
    xsim hdmi_pattern_sim -runall
    ;;
  iverilog)
    iverilog -g2012 -s tb_hdmi_test_pattern -o hdmi_pattern_sim "${sources[@]}"
    vvp hdmi_pattern_sim
    ;;
  *) echo "Usage: bash hardware/tests/run_sim.sh [xsim|iverilog] [output-dir]" >&2; exit 2 ;;
esac
