# RGB565 and control pins cross-checked against both imported designs.
# Original MYIR Z-turn XC7Z020 CLG400 (confirm installed board revision).
# Keep this declarative: Vivado's XDC reader does not execute arbitrary Tcl.
set_property PACKAGE_PIN T16 [get_ports {LCD_DATA[0]}]
set_property PACKAGE_PIN U17 [get_ports {LCD_DATA[1]}]
set_property PACKAGE_PIN V15 [get_ports {LCD_DATA[2]}]
set_property PACKAGE_PIN W15 [get_ports {LCD_DATA[3]}]
set_property PACKAGE_PIN U18 [get_ports {LCD_DATA[4]}]
set_property PACKAGE_PIN U19 [get_ports {LCD_DATA[5]}]
set_property PACKAGE_PIN N18 [get_ports {LCD_DATA[6]}]
set_property PACKAGE_PIN P19 [get_ports {LCD_DATA[7]}]
set_property PACKAGE_PIN N20 [get_ports {LCD_DATA[8]}]
set_property PACKAGE_PIN P20 [get_ports {LCD_DATA[9]}]
set_property PACKAGE_PIN T20 [get_ports {LCD_DATA[10]}]
set_property PACKAGE_PIN U20 [get_ports {LCD_DATA[11]}]
set_property PACKAGE_PIN V20 [get_ports {LCD_DATA[12]}]
set_property PACKAGE_PIN W20 [get_ports {LCD_DATA[13]}]
set_property PACKAGE_PIN Y18 [get_ports {LCD_DATA[14]}]
set_property PACKAGE_PIN Y19 [get_ports {LCD_DATA[15]}]
set_property PACKAGE_PIN V16 [get_ports {LCD_VSYNC}]
set_property PACKAGE_PIN W16 [get_ports {LCD_HSYNC}]
set_property PACKAGE_PIN R16 [get_ports {LCD_DE}]
set_property PACKAGE_PIN R17 [get_ports {LCD_PCLK}]
set_property PACKAGE_PIN P15 [get_ports {I2C0_SDA}]
set_property PACKAGE_PIN P16 [get_ports {I2C0_SCL}]

set_property IOSTANDARD LVCMOS33 [get_ports {LCD_DATA[*] LCD_HSYNC LCD_VSYNC LCD_DE LCD_PCLK}]
set_property IOB TRUE [get_ports {LCD_DATA[*] LCD_HSYNC LCD_VSYNC LCD_DE}]

# Preserve the reference project's source-synchronous clock arrangement.
# The setup/hold numbers below are its provisional margins, not new
# transmitter datasheet or board flight-time measurements.
create_generated_clock -name lcd_pclk \
    -source [get_pins u_video_out/u_pclk_oddr/C] \
    -divide_by 1 -invert [get_ports LCD_PCLK]
set_output_delay -clock [get_clocks lcd_pclk] -max 0.500 [get_ports {LCD_DATA[*] LCD_HSYNC LCD_VSYNC LCD_DE}]
set_output_delay -clock [get_clocks lcd_pclk] -min -2.500 [get_ports {LCD_DATA[*] LCD_HSYNC LCD_VSYNC LCD_DE}]

set_property IOSTANDARD LVCMOS33 [get_ports {I2C0_SDA I2C0_SCL}]
set_property DRIVE 4 [get_ports {I2C0_SDA I2C0_SCL}]
set_property SLEW SLOW [get_ports {I2C0_SDA I2C0_SCL}]
