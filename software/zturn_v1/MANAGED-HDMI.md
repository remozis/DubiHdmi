# Managed HDMI development bench

This path uses the tested PS-only Golden supervisor and the routed DubiHdmi
bitstream. The signed standalone DAPP v2 application owns the PL and the
transmitter and links Golden's management factory/library. It does not replace
BOOT.BIN, run a second FSBL, run ps7_init, or use JTAG to program the fabric.
Keep the confirmed cooperative Slot A as the recovery application during the
first trial. No production signing keys or VID/PID should be used here.

## Build (after merging the corresponding DubiHardware and DubiZynq changes)

From DubiHdmi, using sibling checkouts and the previously qualified **writable
PS-only** BSP with signed standalone support:

```bash
KEYDIR="$HOME/.config/dubi-signing/bench-v1"
TC="$HOME/FPGA/2026.2/Vitis/gnu/aarch32/lin/gcc-arm-none-eabi/bin"
python3 software/zturn_v1/build_managed.py \
    --hardware "$PWD/build/zturn_hdmi_1200_fixed" \
    --platform "$PWD/../DubiZynq/build/vitis_sd_journal_bench/zturn_v1_platform" \
    --toolchain-bin "$TC" \
    --zynq-root "$PWD/../DubiZynq" \
    --core-include "$PWD/../DubiCore/include" \
    --hardware-include "$PWD/../DubiHardware/include" \
    --protocol-root "$PWD/../DubiProtocol" \
    --nanopb-source "$PWD/../nanopb" \
    --golden-root "$PWD/../DubiGolden" \
    --managed-public-key "$KEYDIR/bench-public.raw" \
    --monocypher-source "$PWD/../Monocypher" \
    --output "$PWD/build/managed-hdmi-1200"

cat build/managed-hdmi-1200/hdmi-managed.json
cat build/managed-hdmi-1200/image/manifest.json
diff -s build/managed-hdmi-1200/managed-public-key.json \
    ../DubiZynq/build/golden-usb-reconnect/managed-public-key.json
(cd build/managed-hdmi-1200/image && sha256sum -c application.dapp.sha256)
```

The XSA must contain the exact exported .bit file and a matching pixel-clock
profile. The tool extracts full XC7Z020 configuration words (no .bit header),
packs lossless word runs and checks a round trip. An image that exceeds the
640 KiB compression budget or the existing linker/packer bounds is rejected.
There is no change to DAPP v2 layout or to its authorization. The expanded
bitstream uses the existing 4 MiB staging area **before** USB/updater startup;
the word SHA256 is embedded in the authenticated application. The target
accepts only the qualified 100 MHz FCLK0 / EMIO I2C0 clock profile. No PLL
reprogramming, DDR reinitialization or unrelated PS clock changes are allowed.

Inspect the reports before signing. Once the build is verified, explicitly
boot A and check that it is active and confirmed, then sign with the bench
key as a standalone application and upload to inactive B using the existing
host updater. Reboot separately. The DAPP hash (not the signed package hash)
should be listed for B. Confirm the displayed bars and status before testing
USB detach/reattach and a return to Golden or A.

## Startup and health

The existing signed handoff/armed startup watchdog is adopted first.
The USB PHY probe pulses MIO51, the board-wide reset shared by HDMI, USB
and Ethernet. Therefore it must run exactly once **before** display setup.
Version 1.1.0 ran this probe after the transmitter readback; the later
reset could clear the verified HDMI configuration while the trial still
confirmed. Version 1.1.1 fixes that ordering. USB enumeration/reconnect
uses controller-local reset only; it must not pulse MIO51.
The application sets up the display-specific PS clocks, expands and hashes
the data, programs PCAP with PL isolated, waits for DMA and configuration
completion, then releases PL and initializes the existing SiI9022A driver.
After the transmitter reports Ready and USB initialization succeeds, the
library confirms the trial and disarms the watchdog. The raster remains
independent of USB. The actual monitor lock/picture is not sensed by this
first application; visual verification is still required.

For startup debugging, `application-mailbox.tcl` gives the extra 13-word
mailbox address. An optional XSDB memory read (not a JTAG download) may help
while the application is active. The mailbox is not retained across reset.
Words: magic (HDMI), version 2, stage, mode, PCAP error/status/interrupts,
I2C frequency, TX error/register/expected-actual, first I2C error, shutdown
verified. Stages: 1 adopt handoff/shared reset and USB PHY probe, 2 display clocks, 3 expand/hash, 4 PCAP,
5 I2C/TX, 6 management/USB, 7 confirmed. Failure sets the high bit of stage
and requests reset. The existing unconfirmed trial policy limits attempts
and preserves the confirmed fallback.

Native tests exercise the compression, bounded expansion, display clock
writes and PCAP state machine with fake MMIO. Target hardware and the actual
Vivado/Vitis artifacts must still be verified on the bench.
