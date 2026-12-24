#include "hdmi/defs/VideoMode.h"

using namespace hdmi::defs;
static_assert(mode1080p60.hTotal() == 2200);
static_assert(mode1080p60.vTotal() == 1125);
static_assert(mode1080p60.hasExactFrameRate(60));
static_assert(mode1080p60.hSyncPositive && mode1080p60.vSyncPositive);
static_assert(!mode1080p60.hasExactFrameRate(59));
static_assert(!mode1080p60.hasExactFrameRate(0));
static_assert(!VideoMode{}.hasExactFrameRate(60));
static_assert(!VideoMode{148500001, 1920, 88, 44, 148, 1080, 4, 5, 36, true, true}.hasExactFrameRate(60));

static_assert(mode1920x1200.hTotal() == 2080);
static_assert(mode1920x1200.vTotal() == 1235);
static_assert(mode1920x1200.hSyncPositive && !mode1920x1200.vSyncPositive);
static_assert(!mode1920x1200.hasExactFrameRate(60));

int main() { return 0; }
