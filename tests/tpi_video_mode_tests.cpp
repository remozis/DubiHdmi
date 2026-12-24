#include "hdmi/implementations/TpiVideoMode.h"

using namespace hdmi::defs;
using namespace hdmi::implementations;

constexpr bool matches1080p60() {
    TpiVideoModeBytes encoded{};
    return encodeTpiVideoMode(mode1080p60, 6000, encoded) &&
           encoded == TpiVideoModeBytes{0x02, 0x3a, 0x70, 0x17, 0x98, 0x08, 0x65, 0x04};
}
static_assert(matches1080p60());

constexpr bool rejectsInvalid() {
    const TpiVideoModeBytes sentinel{1, 2, 3, 4, 5, 6, 7, 8};
    auto output = sentinel;
    auto invalidClock = mode1080p60;
    ++invalidClock.pixelClockHz;
    return !encodeTpiVideoMode(mode1080p60, 5994, output) &&
           !encodeTpiVideoMode(invalidClock, 6000, output) &&
           !encodeTpiVideoMode({}, 0, output) &&
           !encodeTpiVideoMode(mode1080p60, 65536, output) &&
           output == sentinel;
}
static_assert(rejectsInvalid());
constexpr bool matches1200() {
    TpiVideoModeBytes encoded{};
    return !encodeTpiVideoMode(mode1920x1200, 5995, encoded) &&
           encodeTpiVideoModeRounded(mode1920x1200, encoded) &&
           encoded == TpiVideoModeBytes{0x28, 0x3c, 0x6b, 0x17, 0x20, 0x08, 0xd3, 0x04};
}
static_assert(matches1200());
int main() { return 0; }
