# Z-turn V1 HDMI hardware bench

Target: original MYIR Z-turn V1 XC7Z020-CLG400-1, on-board SiI9022A
HDMI transmitter. Check the PCB revision before programming; do not apply
these constraints to another board. The I/O Cape is not the source of
the on-board HDMI transmitter.

## Earlier hardware results and the imported references

The original DIY Display 1080p experiments reached a visible color-bar
image on the Dell 2405FPW at **1920x1200, approximately 59.95 Hz**,
with a 154 MHz clock. The earlier hardware transcript recorded the
transmitter at 7-bit I2C address `0x3B`, register `0x1B = 0xB0`.
The other ACKs at 0x49 and 0x53 were not the HDMI transmitter.
These observations are from the earlier experiment, not measurements of
this new bench.

The uploaded `projects/zturn_display` design confirms a registered RGB565
parallel bus, inverted-phase ODDR-forwarded clock, positive HSYNC,
negative VSYNC, and 100 MHz PS FCLK0 feeding the clock wizard.
Its routed report recorded WNS +0.751 ns, WHS +0.122 ns, zero DRC
violations; one methodology warning concerned the LED output delay.
Those values apply only to that prior 154 MHz design.

The independent `projects/z-turn-board-hdmi-out/vhdl_example/hdmi.xdc`
agrees with every RGB565 and HDMI control pin in the earlier custom
project. The original I2C EMIO constraints are P15 (SDA) and P16 (SCL).
The legacy Linux example brings up a 1080p60 transmitter and uses
VTC/VDMA for display data; its timing words for registers 0x00-0x07
match the native `encodeTpiVideoMode` test. The imported projects are
reference inputs, not dependencies or generated build outputs.

**Do not reuse the legacy PS7 init or FSBL hooks:** the original custom
display profile disabled DDR; the old Linux initialization writes GPIO
registers for MIO51 and waits unboundedly for I2C. MIO51 is shared with
the USB PHY in the validated Golden platform. The new ARM driver must
not pulse it when Golden manages USB.

## Build: separate from Golden

The hardware bench reads the existing DubiZynq PS config (same DDR, USB
and SD settings), and explicitly enables FCLK0 (100 MHz), FCLK reset
and I2C0 EMIO. No AXI master/slave ports or DMA are added. The custom
top uses open-drain IOBUFs, lock-synchronized reset, registered 16-bit
RGB565 output and the original forwarded clock phase. The legacy
output-delay numbers are carried forward as *provisional* timing
assumptions, not a claim of electrical margin at 148.5 or 154 MHz.

From DubiHdmi with DubiZynq in a sibling checkout and Vivado 2026.2 on PATH:

```bash
tclsh hardware/zturn_v1/tests/test_profile.tcl ../DubiZynq
tclsh hardware/zturn_v1/tests/test_constraints.tcl
tclsh hardware/zturn_v1/tests/test_build.tcl ../DubiZynq
bash hardware/tests/run_sim.sh xsim

# First reproduce the mode previously demonstrated on the Dell:
vivado -mode batch -source hardware/zturn_v1/build.tcl \
    -tclargs "$PWD/../DubiZynq" "$PWD/build/zturn_hdmi_1200" 1920x1200

# Then build the 1080p60 target:
vivado -mode batch -source hardware/zturn_v1/build.tcl \
    -tclargs "$PWD/../DubiZynq" "$PWD/build/zturn_hdmi_1080" 1080p60
```

Mode is a **compile-time choice**, not switched dynamically:

| Mode | Pixel clock | H total | V total | H/V sync |
|---|---:|---:|---:|---|
| 1920x1200 | 154 MHz | 2080 | 1235 | + / - |
| 1080p60 (default) | 148.5 MHz | 2200 | 1125 | + / + |

The build creates a fresh Vivado project and checks the PS property
readback, synthesis and implementation status, the routed forwarded
clock period, and worst constrained setup/hold slack before publishing
a bitstream and XSA. Inspect the generated timing, clock, DRC and route
reports, including unconstrained paths and pulse-width checks, before
programming the actual device. Command-double Tcl tests check the
build contract and rejection of stale output, incorrect DDR, incorrect
clock and failed timing; they are not a substitute for Vivado. No
system-level timing or electrical validation is implied.

## Physical acceptance sequence

1. First produce both bitstreams and inspect the reports. Do not replace
   the proven SD card BOOT.BIN in this milestone.
2. Use the separate JTAG boot mode with the known-good SD card removed
   and no active Golden USB session. Initialize only from the new
   matching XSA in this isolated bench; never run the legacy PS init
   over a running Golden.
3. Verify the 100 MHz FCLK, clock-wizard lock and the appropriate pixel
   clock; confirm the HDMI transmitter identity at 0x3B.
4. Implement a bounded, injected I2C register interface and explicit
   transmitter initialization application (including power-up/mute,
   input format and mode-dependent timing). Validate against the
   earlier reference and actual device readback; do not use the old
   shared-reset GPIO writes or unbounded polling loop.
5. Reproduce the displayed 1920x1200 color bars, then test 1080p60.
6. Only after the JTAG bench passes, extend the generic Golden/DubiZynq
   deployment to authenticate and configure PL with a compatible PS
   profile and verified rollback, before launching a signed HDMI app.

This change supplies the **hardware bench and pure 1080p60 timing word
encoder**. There is no ARM transmitter driver, framebuffer, managed
bitstream package, SD boot change, or automatic board programming.
