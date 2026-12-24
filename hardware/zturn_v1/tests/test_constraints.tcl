# Tcl doubles evaluate the real XDC and verify the reference board mapping.
set here [file dirname [file normalize [info script]]]
set assignments [dict create]
set all_bus {}
for {set i 0} {$i < 16} {incr i} {
    lappend all_bus [format {LCD_DATA[%d]} $i]
}
proc get_ports {names} {
    set ports {}
    foreach name $names {
        if {$name eq {LCD_DATA[*]}} {
            lappend ports {*}$::all_bus
        } else {
            lappend ports $name
        }
    }
    return $ports
}
proc set_property {property value ports} {
    foreach port $ports {
        dict set ::assignments $port $property $value
    }
}
proc get_pins {name} { return $name }
proc get_clocks {name} { return $name }
proc create_generated_clock {args} { set ::generated_clock $args }
proc set_output_delay {args} { lappend ::output_delays $args }
source [file join $here .. zturn_hdmi.xdc]
set expected {
    LCD_DATA[0] T16 LCD_DATA[1] U17 LCD_DATA[2] V15 LCD_DATA[3] W15
    LCD_DATA[4] U18 LCD_DATA[5] U19 LCD_DATA[6] N18 LCD_DATA[7] P19
    LCD_DATA[8] N20 LCD_DATA[9] P20 LCD_DATA[10] T20 LCD_DATA[11] U20
    LCD_DATA[12] V20 LCD_DATA[13] W20 LCD_DATA[14] Y18 LCD_DATA[15] Y19
    LCD_HSYNC W16 LCD_VSYNC V16 LCD_DE R16 LCD_PCLK R17 I2C0_SDA P15 I2C0_SCL P16
}
foreach {port pin} $expected {
    if {[dict get $assignments $port PACKAGE_PIN] ne $pin ||
        [dict get $assignments $port IOSTANDARD] ne "LVCMOS33"} {
        error "Incorrect physical assignment $port"
    }
}
if {[llength [dict keys $assignments]] != [llength $expected] / 2} {
    error "Unexpected constrained ports"
}
foreach port [concat $all_bus {LCD_HSYNC LCD_VSYNC LCD_DE}] {
    if {[dict get $assignments $port IOB] ne "TRUE"} { error "Missing IOB constraint $port" }
}
if {$generated_clock ne {-name lcd_pclk -source u_video_out/u_pclk_oddr/C -divide_by 1 -invert LCD_PCLK}} {
    error "Unexpected forwarded clock"
}
if {[llength $output_delays] != 2} { error "Expected min and max delays" }
puts "PASS: 22 physical HDMI/I2C pins, IOBs, forwarded clock and delays"
