# Command-double test of the native orchestration; no vendor tools required.
set here [file normalize [file join [file dirname [info script]] ..]]
set zynq [file normalize [file join $here .. .. .. DubiZynq]]
if {[llength $argv] == 1} { set zynq [file normalize [lindex $argv 0]] }
source [file join $here platform.tcl]
source [file join $zynq hardware zturn_v1 ps_config.tcl]

proc assert {condition message} { if {![uplevel 1 [list expr $condition]]} { error $message } }
set temp [file normalize [file join [pwd] "dubi-hdmi-tcl-test-[pid]-[clock clicks]"]]
set log {}
set ps_properties [dict create]
set clock_properties [dict create]
set interfaces {}
set project_dir {}
set slack 0.5
set period 6.734
set wrong_property 0
proc get_parts {args} { return xc7z020clg400-1 }
proc get_ipdefs {args} { return [lindex $args end] }
proc create_project {name directory args} {
    set ::project_dir $directory
    file mkdir $directory
    lappend ::log project
}
proc current_project {} { return project }
proc current_fileset {} { return sources_1 }
proc create_bd_design {name} { lappend ::log "bd:$name" }
proc create_bd_cell {args} { return [lindex $args end] }
proc list_property {cell} {
    if {$cell eq "processing_system7_0"} {
        return [dict keys [dict merge [::dubi::hdmi::zturn::display_ps_config [::dubi::zturn::ps_config]] \
            [::dubi::zturn::derived_config] {CONFIG.PCW_ACT_FPGA0_PERIPHERAL_FREQMHZ 100 CONFIG.PCW_EN_I2C0 1 CONFIG.PCW_EN_EMIO_I2C0 1}]]
    }
    return [dict keys [::dubi::hdmi::zturn::clock_config]]
}
proc set_property {args} {
    if {[lindex $args 0] eq "-dict"} {
        lassign $args flag values cell
        if {$cell eq "processing_system7_0"} { set ::ps_properties $values } else { set ::clock_properties $values }
    } elseif {[lindex $args 0] eq "generic"} {
        set ::mode_generic [lindex $args 1]
    } elseif {[lindex $args 0] eq "name"} {
        lassign $args property value old
        set i [lsearch -exact $::interfaces $old]
        lset ::interfaces $i $value
    }
}
proc get_bd_intf_pins {args} {return [lindex $args end]}
proc get_bd_intf_ports {args} {
    if {[llength $args] == 1} { return $::interfaces }
    set name [lindex $args end]
    if {$name in $::interfaces} { return $name }
    return {}
}
proc make_bd_intf_pins_external {pin} { lappend ::interfaces "[file tail $pin]_0" }
proc get_bd_pins {name} {return $name}
proc get_bd_ports {name} {return $name}
proc connect_bd_net {args} { lappend ::log "connect:[join $args ,]" }
proc create_bd_port {args} {}
proc validate_bd_design {} {
    set ::ps_properties [dict merge $::ps_properties [::dubi::zturn::derived_config] {
        CONFIG.PCW_ACT_FPGA0_PERIPHERAL_FREQMHZ 100.000000
        CONFIG.PCW_EN_I2C0 1 CONFIG.PCW_EN_EMIO_I2C0 1
    }]
    if {$::wrong_property} { dict set ::ps_properties CONFIG.PCW_UIPARAM_DDR_ENABLE 0 }
    lappend ::log validated
}
proc get_property {property object} {
    switch -- $property {
        PROGRESS {return "100%"}
        STATUS {return "Complete!"}
        PERIOD {return $::period}
        SLACK {return $::slack}
        DIRECTORY {return [file join $::project_dir impl]}
    }
    if {$object eq "processing_system7_0"} { return [dict get $::ps_properties $property] }
    return [dict get $::clock_properties $property]
}
proc save_bd_design {} {}
proc get_files {args} { return hdmi_ps.bd }
proc generate_target {args} { lappend ::log generated }
proc add_files {args} {
    # Reject nonexistent source and XDC paths.
    foreach file [lindex $args end] {
        if {![file isfile $file]} { error "Missing source $file" }
    }
}
proc update_compile_order {args} {}
proc launch_runs {run args} {
    lappend ::log $run
    if {$run eq "impl_1"} {
        file mkdir [file join $::project_dir impl]
        set f [open [file join $::project_dir impl zturn_hdmi.bit] w]
        puts $f "synthetic bitstream"
        close $f
    }
}
proc wait_on_run {args} {}
proc get_runs {name} {return $name}
proc open_run {args} {}
proc report_timing_summary {args} {lappend ::log timing_report}
proc report_drc {args} {}
proc report_route_status {args} {}
proc report_clock_utilization {args} {}
proc get_clocks {args} { return lcd_pclk }
proc get_timing_paths {args} { return timed_path }
proc write_hw_platform {args} {
    lappend ::log export
    set f [open [lindex $args end] w]
    puts $f "synthetic XSA"
    close $f
}
proc reset_doubles {} { set ::interfaces {}; set ::log {} }

try {
    set pass [file join $temp pass]
    reset_doubles
    ::dubi::hdmi::zturn::build $here $zynq $pass
    assert {[file exists [file join $pass zturn_hdmi.bit]]} "Missing bench bitstream"
    assert {[file exists [file join $pass zturn_hdmi.xsa]]} "Missing bench handoff"
    assert {$interfaces eq {DDR FIXED_IO IIC0}} "Incorrect exported interfaces"
    assert {$mode_generic eq {MODE_1200=0}} "Incorrect default top parameter"
    foreach stage {validated generated synth_1 impl_1 timing_report export} {
        assert {$stage in $log} "Missing $stage"
    }
    assert {[lsearch $log synth_1] < [lsearch $log impl_1]} "Implementation before synthesis"
    assert {[lsearch $log timing_report] < [lsearch $log export]} "Export before timing"
    assert {[catch {::dubi::hdmi::zturn::build $here $zynq $pass} reason]} "Reused output"
    assert {[string match "*fresh output*" $reason]} "Wrong reuse error"

    set reference [file join $temp reference]
    set period 6.4935
    reset_doubles
    ::dubi::hdmi::zturn::build $here $zynq $reference 1920x1200
    assert {$mode_generic eq {MODE_1200=1}} "Incorrect reference mode parameter"
    assert {[dict get $clock_properties CONFIG.CLKOUT1_REQUESTED_OUT_FREQ] == 154.0} "Incorrect reference mode clock"
    assert {[file exists [file join $reference zturn_hdmi.xsa]]} "Missing reference-mode XSA"
    set period 6.734

    set bad_clock [file join $temp clock]
    set period 6.493
    reset_doubles
    assert {[catch {::dubi::hdmi::zturn::build $here $zynq $bad_clock} reason]} "Accepted wrong clock"
    assert {[string match "*pixel-clock period*" $reason]} "Wrong clock error"
    assert {![file exists [file join $bad_clock zturn_hdmi.xsa]]} "Published bad clock XSA"
    set period 6.734

    set bad_timing [file join $temp timing]
    set slack -0.1
    reset_doubles
    assert {[catch {::dubi::hdmi::zturn::build $here $zynq $bad_timing} reason]} "Accepted failed timing"
    assert {[string match "*timing path*" $reason]} "Wrong timing error"
    assert {![file exists [file join $bad_timing zturn_hdmi.bit]]} "Published failed timing bitstream"
    set slack 0.5

    set bad_ps [file join $temp ps]
    set wrong_property 1
    reset_doubles
    assert {[catch {::dubi::hdmi::zturn::build $here $zynq $bad_ps} reason]} "Accepted changed DDR configuration"
    assert {[string match "*PCW_UIPARAM_DDR_ENABLE*" $reason]} "Wrong PS drift error"
    assert {"synth_1" ni $log} "Built despite bad PS"
    puts "PASS: bench orchestration, wrong PS/clock/timing and stale-output rejection"
} finally {
    file delete -force $temp
}
