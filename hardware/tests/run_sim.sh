#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT="${2:-$ROOT/build/sim}"
TOOL="${1:-xsim}"
mkdir -p "$OUT"
cd "$OUT"
sources=("$ROOT/hardware/rtl/video_timing.sv"
         "$ROOT/hardware/rtl/video_timing_1080p60.sv"
         "$ROOT/hardware/rtl/color_bars.sv"
         "$ROOT/hardware/rtl/hdmi_test_pattern.sv"
         "$ROOT/hardware/tests/tb_hdmi_test_pattern.sv"
         "$ROOT/hardware/tests/tb_hdmi_test_pattern_1200.sv")
board_sources=("$ROOT/hardware/zturn_v1/rgb565_registers.sv"
               "$ROOT/hardware/zturn_v1/tests/tb_rgb565_registers.sv")
case "$TOOL" in
  xsim)
    xvlog -sv "${sources[@]}"
    xelab tb_hdmi_test_pattern -s hdmi_pattern_sim
    xsim hdmi_pattern_sim -runall
    xelab tb_hdmi_test_pattern_1200 -s hdmi_pattern_1200_sim
    xsim hdmi_pattern_1200_sim -runall
    xvlog -sv "${board_sources[@]}"
    xelab tb_rgb565_registers -s hdmi_rgb565_sim
    xsim hdmi_rgb565_sim -runall
    ;;
  iverilog)
    iverilog -g2012 -s tb_hdmi_test_pattern -o hdmi_pattern_sim "${sources[@]}"
    vvp hdmi_pattern_sim
    iverilog -g2012 -s tb_hdmi_test_pattern_1200 -o hdmi_pattern_1200_sim "${sources[@]}"
    vvp hdmi_pattern_1200_sim
    iverilog -g2012 -s tb_rgb565_registers -o hdmi_rgb565_sim "${board_sources[@]}"
    vvp hdmi_rgb565_sim
    ;;
  *) echo "Usage: bash hardware/tests/run_sim.sh [xsim|iverilog] [output-dir]" >&2; exit 2 ;;
esac
