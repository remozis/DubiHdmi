#pragma once

#include <array>
#include <cstddef>
#include <cstdint>

#include "hdmi/defs/VideoMode.h"

namespace hdmi::implementations {
// Encodes only the timing words in the legacy SiI9022 TPI example,
// registers 0x00..0x07. No I2C operations and no transmitter activation.
// Accept only exact, representable clocks and centi-Hz refresh rates;
// Fractional modes use the separate nearest-centi-Hz encoder below.
using TpiVideoModeBytes = std::array<std::uint8_t, 8>;

namespace detail {
constexpr bool encodeTpiVideoModeWithPolicy(const defs::VideoMode& mode,
                                  std::uint32_t refreshCentiHz,
                                  TpiVideoModeBytes& result, bool allowRounded) noexcept {
    constexpr auto wordLimit = 0xffffu;
    const auto pixelClockUnits = mode.pixelClockHz / 10000u;
    const auto h = mode.hTotal();
    const auto v = mode.vTotal();
    if (mode.pixelClockHz == 0 || mode.pixelClockHz % 10000u != 0 ||
        pixelClockUnits > wordLimit || refreshCentiHz == 0 ||
        refreshCentiHz > wordLimit || h > wordLimit || v > wordLimit ||
        mode.hActive == 0 || mode.vActive == 0 ||
        mode.hSyncWidth == 0 || mode.vSyncWidth == 0 ||
        (!allowRounded && std::uint64_t(mode.pixelClockHz) * 100u !=
            std::uint64_t(h) * v * refreshCentiHz)) {
        return false;
    }
    const std::uint32_t words[4] = {pixelClockUnits, refreshCentiHz, h, v};
    for (std::size_t i = 0; i < 4; ++i) {
        result[i * 2] = static_cast<std::uint8_t>(words[i]);
        result[i * 2 + 1] = static_cast<std::uint8_t>(words[i] >> 8);
    }
    return true;
}

} // namespace detail

// Existing strict API retains the exact-frame-rate requirement.
constexpr bool encodeTpiVideoMode(const defs::VideoMode& mode,
                                  std::uint32_t refreshCentiHz,
                                  TpiVideoModeBytes& result) noexcept {
    return detail::encodeTpiVideoModeWithPolicy(mode, refreshCentiHz, result, false);
}

// Round to nearest 0.01 Hz (ties upward); never round the pixel clock.
// The TPI refresh field is metadata, not the actual raster generator.
constexpr bool encodeTpiVideoModeRounded(const defs::VideoMode& mode,
                                         TpiVideoModeBytes& result) noexcept {
    const auto pixels = std::uint64_t(mode.hTotal()) * mode.vTotal();
    if (pixels == 0) return false;
    const auto refresh = (std::uint64_t(mode.pixelClockHz) * 100 + pixels / 2) / pixels;
    if (refresh > 0xffffu) return false;
    return detail::encodeTpiVideoModeWithPolicy(mode, static_cast<std::uint32_t>(refresh),
                                        result, true);
}
}
