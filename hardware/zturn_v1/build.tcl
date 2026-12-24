# vivado -mode batch -source hardware/zturn_v1/build.tcl \
#   -tclargs /path/to/DubiZynq /path/to/new-output ?1080p60|1920x1200?
set here [file dirname [file normalize [info script]]]
source [file join $here platform.tcl]

if {[llength $argv] < 1 || [llength $argv] > 3} {
    puts stderr "Usage: vivado -mode batch -source build.tcl -tclargs DubiZynq-root ?new-output? ?1080p60|1920x1200?"
    exit 1
}
set zynq [file normalize [lindex $argv 0]]
set out [file normalize [file join $here .. .. build zturn_hdmi]]
if {[llength $argv] >= 2} { set out [file normalize [lindex $argv 1]] }
set mode 1080p60
if {[llength $argv] == 3} { set mode [lindex $argv 2] }
if {[catch {::dubi::hdmi::zturn::build $here $zynq $out $mode} message options]} {
    puts stderr "Z-turn HDMI build failed: $message"
    puts stderr [dict get $options -errorinfo]
    exit 1
}
exit 0
