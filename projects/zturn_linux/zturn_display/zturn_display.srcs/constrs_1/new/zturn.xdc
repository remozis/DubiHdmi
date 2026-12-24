# DIP switches
set_property PACKAGE_PIN R19 [get_ports {sw_n[0]}]
set_property PACKAGE_PIN T19 [get_ports {sw_n[1]}]
set_property PACKAGE_PIN G14 [get_ports {sw_n[2]}]
set_property PACKAGE_PIN J15 [get_ports {sw_n[3]}]

set_property IOSTANDARD LVCMOS33 [get_ports {sw_n[*]}]

# RGB LED (D34)
set_property PACKAGE_PIN R14 [get_ports led_red_n]
set_property PACKAGE_PIN Y16 [get_ports led_green_n]
set_property PACKAGE_PIN Y17 [get_ports led_blue_n]

set_property IOSTANDARD LVCMOS33 [get_ports {led_*}]
set_property DRIVE 4 [get_ports {led_*}]
set_property SLEW SLOW [get_ports {led_*}]
# HDMI transmitter - RGB565 data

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

# HDMI transmitter - clock and control

set_property PACKAGE_PIN V16 [get_ports LCD_VSYNC]
set_property PACKAGE_PIN W16 [get_ports LCD_HSYNC]
set_property PACKAGE_PIN R16 [get_ports LCD_DE]
set_property PACKAGE_PIN R17 [get_ports LCD_PCLK]

# Electrical standards

set_property IOSTANDARD LVCMOS33 [get_ports {LCD_DATA[*] LCD_HSYNC LCD_VSYNC LCD_DE LCD_PCLK}]

# Pack the output registers into the I/O blocks

set_property IOB TRUE [get_ports {LCD_DATA[*] LCD_HSYNC LCD_VSYNC LCD_DE}]

# Forwarded pixel clock

create_generated_clock -name lcd_pclk \
    -source [get_pins u_video_out/u_pclk_oddr/C] \
    -divide_by 1 -invert \
    [get_ports LCD_PCLK]

# Transmitter setup and hold requirements
# Including a preliminary 0.5 ns board-level margin

set_output_delay -clock [get_clocks lcd_pclk] \
    -max 0.500 \
    [get_ports {LCD_DATA[*] LCD_HSYNC LCD_VSYNC LCD_DE}]

set_output_delay -clock [get_clocks lcd_pclk] \
    -min -2.500 \
    [get_ports {LCD_DATA[*] LCD_HSYNC LCD_VSYNC LCD_DE}]
    
# SiI9022A I2C control interface

set_property PACKAGE_PIN P15 [get_ports I2C0_SDA]
set_property PACKAGE_PIN P16 [get_ports I2C0_SCL]

set_property IOSTANDARD LVCMOS33 \
    [get_ports {I2C0_SDA I2C0_SCL}]
    
set_property DRIVE 4 \
    [get_ports {I2C0_SDA I2C0_SCL}]

set_property SLEW SLOW \
    [get_ports {I2C0_SDA I2C0_SCL}]