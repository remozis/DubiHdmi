# RGB565 and control pins cross-checked against both imported designs.
# Original MYIR Z-turn XC7Z020 CLG400 (confirm installed board revision).
set rgb565_pins {T16 U17 V15 W15 U18 U19 N18 P19 N20 P20 T20 U20 V20 W20 Y18 Y19}
for {set bit 0} {$bit < 16} {incr bit} {
    set_property PACKAGE_PIN [lindex $rgb565_pins $bit] [get_ports [format {LCD_DATA[%d]} $bit]]
}
foreach {port pin} {LCD_VSYNC V16 LCD_HSYNC W16 LCD_DE R16 LCD_PCLK R17 I2C0_SDA P15 I2C0_SCL P16} {
    set_property PACKAGE_PIN $pin [get_ports $port]
}
set video_ports [get_ports {LCD_DATA[*] LCD_HSYNC LCD_VSYNC LCD_DE}]
set_property IOSTANDARD LVCMOS33 [concat $video_ports [get_ports LCD_PCLK]]
set_property IOB TRUE $video_ports

# Preserve the reference project's source-synchronous clock arrangement.
# The setup/hold numbers below are its provisional margins, not new
# transmitter datasheet or board flight-time measurements.
create_generated_clock -name lcd_pclk \
    -source [get_pins u_video_out/u_pclk_oddr/C] \
    -divide_by 1 -invert [get_ports LCD_PCLK]
set_output_delay -clock [get_clocks lcd_pclk] -max 0.500 $video_ports
set_output_delay -clock [get_clocks lcd_pclk] -min -2.500 $video_ports

set_property IOSTANDARD LVCMOS33 [get_ports {I2C0_SDA I2C0_SCL}]
set_property DRIVE 4 [get_ports {I2C0_SDA I2C0_SCL}]
set_property SLEW SLOW [get_ports {I2C0_SDA I2C0_SCL}]
