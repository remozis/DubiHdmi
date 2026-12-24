#pragma once

#include <cstdint>

namespace hdmi::defs {
struct VideoMode {
    std::uint32_t pixelClockHz;
    std::uint16_t hActive, hFrontPorch, hSyncWidth, hBackPorch;
    std::uint16_t vActive, vFrontPorch, vSyncWidth, vBackPorch;
    bool hSyncPositive, vSyncPositive;

    constexpr std::uint32_t hTotal() const noexcept {
        return std::uint32_t(hActive) + hFrontPorch + hSyncWidth + hBackPorch;
    }
    constexpr std::uint32_t vTotal() const noexcept {
        return std::uint32_t(vActive) + vFrontPorch + vSyncWidth + vBackPorch;
    }
    constexpr bool hasExactFrameRate(std::uint32_t hz) const noexcept {
        return hz != 0 && hActive != 0 && vActive != 0 && hSyncWidth != 0 &&
               vSyncWidth != 0 && pixelClockHz != 0 &&
               std::uint64_t(hTotal()) * vTotal() <= pixelClockHz &&
               pixelClockHz % (std::uint64_t(hTotal()) * vTotal()) == 0 &&
               pixelClockHz / (std::uint64_t(hTotal()) * vTotal()) == hz;
    }
};

inline constexpr VideoMode mode1080p60 {
    148500000, 1920, 88, 44, 148, 1080, 4, 5, 36, true, true
};
inline constexpr VideoMode mode1920x1200 {
    154000000, 1920, 48, 32, 80, 1200, 3, 6, 26, true, false
};
}
