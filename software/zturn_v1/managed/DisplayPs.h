#pragma once
#include "diagnostics/interfaces/IMemoryAccess.h"
#include "diagnostics/interfaces/IDelay.h"
#include <cstdint>

namespace hdmi::managed {
// Only the display-specific clocks. PS7 init was already performed by
// the PS-only FSBL; no DDR/PLL/MIO/SD/USB/watchdog writes are permitted.
class DisplayPs {
public:
    DisplayPs(diagnostics::interfaces::IMemoryAccess& memory,
              diagnostics::interfaces::IDelay& delay):m_(memory),delay_(delay){}
    bool prepare(std::uint32_t divider0,std::uint32_t divider1,std::uint32_t ioMultiplier) {
        constexpr std::uint32_t mask=0x03f03f30u;
        if (!divider0 || divider0>63 || !divider1 || divider1>63 ||
            ioMultiplier!=3u*divider0*divider1) return false; // 33.333 MHz reference -> 100 MHz
        const auto pll=read(0x108);
        if (((pll>>12)&127u)!=ioMultiplier || (pll&0x11u) || !(read(0x10c)&4u)) return false;
        // FCLK must not be throttled. The generated HDMI hardware uses the
        // default zero throttle control. Fail rather than changing it.
        if (read(0x174)!=0) return false;
        const auto cfg=(divider1<<20)|(divider0<<8);
        put(8,0xdf0d);
        put(0x170,(read(0x170)&~mask)|cfg);
        put(0x12c,read(0x12c)|(1u<<18)); // I2C0 CPU_1x APB clock
        const bool ok=(read(0x170)&mask)==cfg && (read(0x12c)&(1u<<18));
        put(4,0x767b);
        return ok;
    }
    bool resetI2c0() {
        if (!(read(0x12c)&(1u<<18))) return false;
        put(8,0xdf0d);
        put(0x224,read(0x224)|1u);
        const bool asserted=read(0x224)&1u;
        delay_.microseconds(10);
        put(0x224,read(0x224)&~1u);
        const bool released=!(read(0x224)&1u);
        put(4,0x767b);
        return asserted&&released;
    }
private:
    std::uint32_t read(unsigned off){return m_.read32(0xf8000000u+off);}
    void put(unsigned off,std::uint32_t v){m_.write32(0xf8000000u+off,v);m_.synchronize();}
    diagnostics::interfaces::IMemoryAccess& m_;
    diagnostics::interfaces::IDelay& delay_;
};
}
