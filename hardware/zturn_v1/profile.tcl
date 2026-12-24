# Explicit additive display-bench profile. No generated legacy PS init.
namespace eval ::dubi::hdmi::zturn {
    proc display_overrides {} {
        return {
            CONFIG.PCW_FPGA_FCLK0_ENABLE         1
            CONFIG.PCW_EN_CLK0_PORT             1
            CONFIG.PCW_EN_RST0_PORT             1
            CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ  100
            CONFIG.PCW_FCLK0_PERIPHERAL_CLKSRC   {IO PLL}
            CONFIG.PCW_I2C0_PERIPHERAL_ENABLE    1
            CONFIG.PCW_I2C0_I2C0_IO              EMIO
            CONFIG.PCW_I2C0_RESET_ENABLE         0
        }
    }

    proc display_ps_config {base} {
        set config $base
        # dict replacement retains all DDR/SD/USB settings except the
        # explicitly enumerated display-only overrides.
        foreach {name value} [display_overrides] {
            dict set config $name $value
        }
        return $config
    }

    proc pixel_clock_mhz {mode} {
        switch -- $mode {
            1080p60 { return 148.500 }
            1920x1200 { return 154.000 }
            default { error "Unsupported display mode: $mode" }
        }
    }

    proc clock_config {{mode 1080p60}} {
        set config {
            CONFIG.PRIM_SOURCE                 No_buffer
            CONFIG.PRIM_IN_FREQ                100.000
            CONFIG.RESET_TYPE                  ACTIVE_LOW
            CONFIG.RESET_PORT                  resetn
            CONFIG.USE_RESET                   1
            CONFIG.USE_LOCKED                  1
        }
        dict set config CONFIG.CLKOUT1_REQUESTED_OUT_FREQ [pixel_clock_mhz $mode]
        return $config
    }
}
