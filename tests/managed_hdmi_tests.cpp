#include "../software/zturn_v1/managed/WordRuns.h"
#include "../software/zturn_v1/managed/DisplayPs.h"
#include <array>
#include <map>
#include <cassert>
using namespace hdmi::managed;
struct Memory final:diagnostics::interfaces::IMemoryAccess {
    std::map<uint32_t,uint32_t> r;
    unsigned writes{};
    uint32_t read32(uint32_t a) override {return r[a];}
    void write32(uint32_t a,uint32_t v) override {r[a]=v;++writes;}
    void synchronize() override {}
};
struct Delay final:diagnostics::interfaces::IDelay {
    unsigned elapsed{};
    void microseconds(uint32_t d) override {elapsed+=d;}
};
int main() {
    std::array<uint32_t,5> out{};
    const std::array<uint32_t,5> encoded{2,1,2,0x80000003,9};
    assert(expand(encoded,out));
    assert((out==std::array<uint32_t,5>{1,2,9,9,9}));
    assert(!expand(std::span(encoded).first(4),out));
    assert(!expand(std::span(encoded).first(3),out));
    assert(!expand(std::span(encoded).first(2),out));
    assert(!expand(encoded,std::span(out).first(4)));
    const std::array<uint32_t,1> zero{0};
    assert(!expand(zero,out));
    const uint32_t base=0xf8000000;
    Memory m;Delay d;DisplayPs ps(m,d);
    m.r[base+0x108]=48<<12;m.r[base+0x10c]=4;
    m.r[base+0x12c]=0x30;m.r[base+0x170]=0x40000030;m.r[base+0x224]=8;
    assert(!ps.prepare(7,2,48) && !m.writes);
    assert(ps.prepare(4,4,48));
    assert(m.r[base+0x12c]==0x40030);
    assert(m.r[base+0x170]==0x40400400);
    assert(ps.resetI2c0() && m.r[base+0x224]==8 && d.elapsed==10);
    assert(m.r[base+4]==0x767b);
}
