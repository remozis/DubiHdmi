# JTAG-only SiI9022A transmitter bench

This is NOT a signed application, Golden release, FSBL replacement or SD
image. It uses the already implemented fixed raster and 7-bit transmitter
address 0x3B. Compose the reusable DubiHardware I2C controller over the
DubiZynq short-transfer PS adapter; the portable transmitter takes the
existing II2cMasterBus and IExecutor. CPU0 owns the I2C service loop.

## Register policy

- Enter TPI at 0xC7, verify device ID at 0x1B equals 0xB0.
- Disable TMDS; select DVI (video only, no HDMI infoframes or audio).
- Set power state D0, then timing words and RGB format. The earlier MYIR
  RGB565 board reference used 0x08=0x70: the physical bus carries the
  wired high RGB bits of the 24-bit transmitter input, with rising-edge
  sampling of the forwarded clock. 0x09=0 and 0x0A=0 specify RGB.
- Keep transmitter interrupts disabled, since this bench polls and has no
  IRQ handler. Do not replay unexplained reference writes (0x60), HDCP,
  or shared MIO51 reset writes. The original reference selected HDMI;
  this deliberately selects DVI for the first video-only experiment.
- Verify timing and input/output format register readback before enabling
  TMDS, then verify the power/mode bits. If anything fails after the
  identity check, attempt and verify TMDS off; report original error and
  shutdown result separately. A successful readback is not proof of a
  working link, PLL lock, or actual monitor picture.
- 1080p60 timing fields: `02 3a 70 17 98 08 65 04`.
  1920x1200: `28 3c 6b 17 20 08 d3 04`
  (154 MHz / (2080 x 1235) ~= 59.95 Hz; round only the centi-Hz
  metadata). Follow the earlier MYIR convention of total horizontal
  and vertical sizes, not an alternative upstream Linux mode convention.

The public [Linux sii902x driver](https://github.com/torvalds/linux/blob/master/drivers/gpu/drm/bridge/sii902x.c)
corroborates TPI request, power, identity, DVI mode, interrupt and
input-format field meanings. The timing word convention and rising
edge are from the board reference. The precise new sequence is still
to be validated on hardware. No EDID/hot-plug handling or automatic
mode selection; use a connected monitor with support for the selected mode.

## Build

Use the existing successful Vivado hardware output folders. From DubiHdmi,
after pulling the updated DubiZynq as a sibling:

```bash
cmake -S . -B build/native
cmake --build build/native
ctest --test-dir build/native --output-on-failure
python3 -B -m unittest discover -s software/zturn_v1/tests -v

TC="$HOME/FPGA/2026.2/Vitis/gnu/aarch32/lin/gcc-arm-none-eabi/bin"
for mode in 1200 1080; do
    export DUBIHDMI_HARDWARE="$PWD/build/zturn_hdmi_${mode}_fixed"
    export DUBIHDMI_VITIS_WORKSPACE="$PWD/build/vitis_hdmi_${mode}"
    vitis -s software/zturn_v1/build_platform.py || break
    python3 software/zturn_v1/build_bench.py \
        --platform "$DUBIHDMI_VITIS_WORKSPACE/zturn_hdmi_platform" \
        --toolchain-bin "$TC" \
        --zynq-root "$PWD/../DubiZynq" \
        --core-include "$PWD/../DubiCore/include" \
        --hardware-include "$PWD/../DubiHardware/include" \
        --output "$PWD/build/jtag_hdmi_${mode}" || break
done
```

Do not rerun into existing Vitis/output directories. The standalone
platform uses the implemented HDMI XSA, and the builder checks that its
embedded bitstream and mode report match the hardware artifacts. The
mode is compiled into the ELF from the verified handoff manifest.
The SDT BSP uses XilTimer (`xiltimer.h`) and the generated Cortex-A9
CPU frequency (`xcortexa9_config.h`); legacy `xtime_l.h` is not required.
The exclusive JTAG bench starts the shared global timer and verifies that
it advances before using it for I2C timeouts.
The build reuses the DubiZynq OCM-only ELF placement verifier; if the
C++ ELF does not fit, the build fails rather than silently using DDR.
Nothing is flashed. The new Vitis/ARM build has not run outside the
native/mock environment yet.

## Physical test (first 1920x1200)

1. Shut off the board, **remove the known-good SD card**, select JTAG boot,
   disconnect USB OTG (the UART bridge can remain connected), connect the
   monitor and power on. Do not run this over a Golden session. Use a
   fresh isolated session for each mode.
2. From the repo root check `(cd build/jtag_hdmi_1200 && sha256sum -c SHA256SUMS)`.
3. Run `xsdb`, connect, inspect targets and select actual CPU IDs.
   The previously observed IDs were CPU1=3, CPU0=2. Halt both CPUs,
   verify boot mode register low nibble is zero, and use matching
   generated PS initialization and bitstream, not the PS-only platform.

```tcl
connect
targets
# IDs from prior board session; inspect and adjust as needed.
targets 3
stop
targets 2
stop
mrd 0xF800025C
source build/jtag_hdmi_1200/ps7_init.tcl
ps7_init
mrd 0xF8006054
# Verify boot mode 0 and DDR status low 3 bits = 1 before continuing.
fpga -file build/jtag_hdmi_1200/zturn_hdmi.bit
targets 2
ps7_post_config
after 1000
dow build/jtag_hdmi_1200/hdmi.elf
source build/jtag_hdmi_1200/mailbox.tcl
con
after 2000
stop
mrd $dubi_mailbox 10
```

The mailbox must contain the correct magic and version. The application
parks after finishing I2C; FPGA raster continues independently of CPU.
The serial bridge uses 115200 baud (8N1) if you want UART output.

| Word | Meaning | Success |
|---|---|---|
| 0 | Magic | 0x48444D49 |
| 1 | Version | 1 |
| 2 | State | 2 (Ready); 1 running, 3 failed |
| 3 | Vertical mode | 1200 or 1080 decimal |
| 4 | SCL rate | <=100000 Hz |
| 5 | Driver error | 0 |
| 6 | Failed register | 0 on success |
| 7 | Expected byte in bits 15:8, actual in 7:0 | 0 |
| 8 | First I2C hardware error | 0 |
| 9 | Failure-cleanup TMDS-off verified | 0 on success |

Driver error codes: 1 invalid mode, 2 queue rejected, 3 bus failure,
4 wrong identity, 5 readback mismatch, 255 BSP/I2C/timer setup failure.
Hardware codes: 1 not initialized, 2 invalid transfer, 3 bus busy,
4 NACK, 5 arbitration lost, 6 FIFO error, 7 timeout, 8 short receive.
If failure cleanup is not verified, output state is unknown: power off
the isolated board before retrying. Do not pulse reset on MIO51.

Acceptance: photograph the stable eight bars; check the monitor reports
1920x1200 (approximately 60 Hz), then repeat the procedure using the
1080 artifact folder on a compatible sink and verify 1920x1080 at 60 Hz.
If the mailbox shows Ready but there is no picture, inspect forwarded
clock, sync, DE, I2C activity and transmitter hot-plug status; don't
change Golden or start guessing register values.
