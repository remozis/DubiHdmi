# Original Z-turn V1 HDMI integration (pending)

Target: MYIR Z-turn V1 XC7Z020-CLG400 with its HDMI transmitter, not a
generic development board. This directory will hold the board-specific
HDL boundary, constraints and Vivado build script.

Before creating a bitstream, verify the exact board/cape revision,
package-pin mapping, signal voltages, pixel bus width and packing,
clock edge and transmitter input format against the actual schematic
and previous working project. Do not assume a logical 24-bit RGB
interface maps directly onto physical transmitter pins.

The video core accepts a qualified 148.5 MHz pixel clock and synchronous
active-low reset (assert and release relative to pixel clock; reset
must be held through a rising edge). Its outputs describe the current
pixel and must be registered/clock-forwarded appropriately by the
physical wrapper. Do not drive external pins from this core alone.

The board profile must preserve the validated Golden USB/SD/DDR
configuration. In particular, do not independently pulse a shared
peripheral reset while Golden owns USB. I2C/EMIO and FCLK setup require
a coordinated platform change. First prove the board-specific clock,
pin constraints, transmitter identity and video timing via JTAG; then
integrate managed PL programming with Golden.

No package pins, electrical constraints or transmitter register
values have been guessed. No hardware build or deploy target exists yet.
