# Run with tclsh without Vivado. Test the extension against the PS-only profile.
set here [file dirname [file normalize [info script]]]
set zynq [file normalize [file join $here .. .. .. .. DubiZynq]]
if {[llength $argv] == 1} { set zynq [file normalize [lindex $argv 0]] }
source [file join $zynq hardware zturn_v1 ps_config.tcl]
source [file join $here .. profile.tcl]

proc assert {condition message} {
    if {![uplevel 1 [list expr $condition]]} { error $message }
}
set base [::dubi::zturn::ps_config]
set profile [::dubi::hdmi::zturn::display_ps_config $base]
set allowed [dict keys [::dubi::hdmi::zturn::display_overrides]]
foreach key [dict keys $base] {
    if {$key ni $allowed} {
        assert {[dict get $profile $key] eq [dict get $base $key]} "Unexpected PS change: $key"
    }
}
foreach key [dict keys $profile] {
    assert {[dict exists $base $key] || $key in $allowed} "Unexpected new PS property: $key"
}
foreach {key value} {
    CONFIG.PCW_UIPARAM_DDR_ENABLE 1
    CONFIG.PCW_USB0_PERIPHERAL_ENABLE 1
    CONFIG.PCW_USB0_RESET_IO {MIO 51}
    CONFIG.PCW_SD0_PERIPHERAL_ENABLE 1
    CONFIG.PCW_SDIO_PERIPHERAL_FREQMHZ 50
    CONFIG.PCW_FPGA_FCLK0_ENABLE 1
    CONFIG.PCW_EN_CLK0_PORT 1
    CONFIG.PCW_EN_RST0_PORT 1
    CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ 100
    CONFIG.PCW_I2C0_PERIPHERAL_ENABLE 1
    CONFIG.PCW_I2C0_I2C0_IO EMIO
    CONFIG.PCW_I2C0_RESET_ENABLE 0
    CONFIG.PCW_USE_M_AXI_GP0 0
    CONFIG.PCW_USE_S_AXI_HP0 0
} {
    assert {[dict get $profile $key] eq $value} "Incorrect $key"
}
set clock [::dubi::hdmi::zturn::clock_config]
assert {[dict get $clock CONFIG.PRIM_IN_FREQ] == 100.0} "Incorrect input clock"
assert {[dict get $clock CONFIG.CLKOUT1_REQUESTED_OUT_FREQ] == 148.5} "Incorrect pixel clock"
assert {[dict get $clock CONFIG.RESET_TYPE] eq "ACTIVE_LOW"} "Incorrect reset polarity"
set old_clock [::dubi::hdmi::zturn::clock_config 1920x1200]
assert {[dict get $old_clock CONFIG.CLKOUT1_REQUESTED_OUT_FREQ] == 154.0} "Incorrect reference mode clock"
assert {[catch {::dubi::hdmi::zturn::clock_config unsupported}]} "Accepted unsupported display mode"
puts "PASS: display-only PS delta and both pixel-clock profiles"
