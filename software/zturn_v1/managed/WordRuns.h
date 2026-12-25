#pragma once
#include <cstdint>
#include <span>
#include <algorithm>
namespace hdmi::managed {
// Each control word encodes a count in bits 30:0. Top bit selects a
// repeated word (one payload word) rather than count literal words.
inline bool expand(std::span<const std::uint32_t> in,std::span<std::uint32_t> out) {
    while (!in.empty()) {
        const auto control=in.front(); in=in.subspan(1);
        const auto count=control&0x7fffffffu;
        if (!count || count>out.size()) return false;
        if (control&0x80000000u) {
            if (in.empty()) return false;
            std::fill_n(out.begin(),count,in.front()); in=in.subspan(1);
        } else {
            if (count>in.size()) return false;
            std::copy_n(in.begin(),count,out.begin()); in=in.subspan(count);
        }
        out=out.subspan(count);
    }
    return out.empty();
}
}
