# DubiHdmi

Independent HDMI display controller application for the Dubi embedded
platform. The first target is the original MYIR Z-turn V1, starting with a
1080p60 color-bar raster. Development version 0.1.0; separate Z-turn hardware
bench, not yet a bootable or deployable HDMI application.

## Layout and ownership

- `include/hdmi/defs` — portable C++ video mode definitions; new interfaces
  and implementations follow the existing Dubi component/namespace layout.
- `hardware/rtl` — reusable SystemVerilog raster and color pattern modules.
- `hardware/tests` — self-checking RTL simulation.
- `hardware/zturn_v1` — board-specific integration and verification notes.
- `tests` — native C++ tests.

DubiHdmi owns video behavior and transmitter configuration; DubiZynq owns
Zynq hardware/platform support and DubiGolden owns authentication, boot
selection, application lifecycle and rollback. ARM composition will remain
explicit in its entry point, using injected hardware abstractions.
Do not put HDMI-specific logic in Golden.

## 1080p60 baseline

| | Active | Front porch | Sync | Back porch | Total |
|---|---:|---:|---:|---:|---:|
| Horizontal (pixels) | 1920 | 88 | 44 | 148 | 2200 |
| Vertical (lines) | 1080 | 4 | 5 | 36 | 1125 |

Pixel clock: 148.5 MHz, progressive scan, positive H/V sync.
The raster produces logical RGB888 eight color bars and data enable.
The Z-turn hardware bench implements RGB565 output and a source-synchronous
pixel clock, with 1080p60 or the previously demonstrated 1920x1200 mode
selected at build time.

## Run tests

```bash
cmake -S . -B build/native
cmake --build build/native
ctest --test-dir build/native --output-on-failure
# With Vivado tools on PATH:
bash hardware/tests/run_sim.sh xsim
# Or with Icarus Verilog:
bash hardware/tests/run_sim.sh iverilog
```

The RTL tests check both modes, including every pixel in a full frame,
frame wrap, color bars, synchronization, RGB565 registration and reset.
Native tests validate both C++ timings, the transmitter timing words,
and the asynchronous SiI9022A configuration/error paths. Run the RTL tests using the simulator on the development workstation. For the full hardware build, see
[Z-turn integration](hardware/zturn_v1/README.md).
The hardware bench is separate from the current Golden release.

## Next milestones

1. Build and verify the reference-cross-checked physical wrapper, clock
   generation and constraints, then test by JTAG.
2. [Isolated transmitter initialization and ARM composition](software/zturn_v1/README.md)
   are implemented; physical JTAG acceptance and EDID are next.
3. Extend managed boot to include a signed bitstream and verify recovery
   from failed FPGA configurations. Only then deploy the combined package
   through Golden.
4. Add framebuffer/DMA and host display configuration.

The existing signed ARM-only Golden deployment does not program PL.
No signed HDMI package is claimed by this development milestone.
