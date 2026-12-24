#pragma once

#include <array>
#include <cstdint>
#include <cstddef>
#include "hdmi/implementations/TpiVideoMode.h"
#include "i2c/interfaces/II2cMasterBus.h"

namespace hdmi::implementations {

// Fixed RGB, DVI-compatible video only. Caller supplies the matching raster
// and owns the board reset, power and I2C service. No EDID, audio or HDCP.
// All calls (including the completion executor) run on the same serialized
// context. This object and its member transfer buffers must outlive callbacks.
class SiI9022a {
public:
    enum class State { Idle, Configuring, Ready, Failed };
    enum class Error { None, InvalidMode, QueueRejected, BusFailure, WrongIdentity, ReadbackMismatch };

    struct Result {
        State state = State::Idle;
        Error error = Error::None;
        std::uint8_t reg = 0;
        std::uint8_t expected = 0;
        std::uint8_t actual = 0;
        bool shutdownVerified = false;
    };

    explicit SiI9022a(i2c::interfaces::II2cMasterBus& bus,
                      exec::interfaces::IExecutor& executor, std::uint8_t address = 0x3b)
        : bus_(bus), executor_(executor), address_(address) {}
    SiI9022a(const SiI9022a&) = delete;
    SiI9022a& operator=(const SiI9022a&) = delete;

    // Single-use instance: successful reconfiguration is a later feature.
    bool begin(const defs::VideoMode& mode) {
        if (result_.state != State::Idle) return false;
        TpiVideoModeBytes timing{};
        if (mode.pixelClockHz < 25000000 || mode.pixelClockHz > 165000000 ||
            !encodeTpiVideoModeRounded(mode, timing)) {
            result_ = {State::Failed, Error::InvalidMode};
            return false;
        }
        result_.state = State::Configuring;
        addWrite(0xc7, 0x00);                // enter TPI
        addRead(0x1b, 0xb0);                // device identity before configuration
        addWrite(0x1a, 0x10);               // TMDS off, DVI mode
        addRead(0x1a, 0x10, 0x11);
        addWrite(0x1e, 0x00);               // D0
        addRead(0x1e, 0x00, 0x03);
        for (std::size_t i = 0; i < timing.size(); ++i)
            addWrite(static_cast<std::uint8_t>(i), timing[i]);
        addWrite(0x08, 0x70);               // 1x, 24-bit RGB input, rising PCLK
        addWrite(0x09, 0x00);               // RGB, automatic range
        addWrite(0x0a, 0x00);               // RGB output, automatic range
        addWrite(0x3c, 0x00);               // interrupt sources disabled (no ISR)
        for (std::size_t i = 0; i < timing.size(); ++i)
            addRead(static_cast<std::uint8_t>(i), timing[i]);
        addRead(0x08, 0x70);
        addRead(0x09, 0x00);
        addRead(0x0a, 0x00);
        addWrite(0x1a, 0x00);               // enable TMDS only after verification
        addRead(0x1a, 0x00, 0x11);
        return true;
    }

    // One outstanding transaction at a time. Never recursively submit from
    // a callback; the owner's cooperative loop pumps the bus separately.
    void poll() {
        if (result_.state != State::Configuring) return;
        if (pending_) return;
        if (completed_) {
            completed_ = false;
            const Step& current = cleaning_ ? cleanup_[index_] : steps_[index_];
            if (!ok_) { fail(Error::BusFailure, current); return; }
            if (current.read && (rx_ & current.mask) != (current.value & current.mask)) {
                fail(current.reg == 0x1b ? Error::WrongIdentity : Error::ReadbackMismatch, current);
                return;
            }
            if (!cleaning_ && current.reg == 0x1b && current.read) identified_ = true;
            ++index_;
            if (cleaning_ && index_ == cleanup_.size()) {
                result_.shutdownVerified = true;
                result_.state = State::Failed;
                return;
            }
            if (!cleaning_ && index_ == count_) {
                result_.state = State::Ready;
                return;
            }
        }
        const Step& next = cleaning_ ? cleanup_[index_] : steps_[index_];
        tx_ = {next.reg, next.value};
        rx_ = 0;
        pending_ = true;
        if (!bus_.transfer(address_, tx_.data(), next.read ? 1 : 2,
                           next.read ? &rx_ : nullptr, next.read ? 1 : 0,
                           [this](bool success) {
                               ok_ = success;
                               completed_ = true;
                               pending_ = false;
                           }, executor_)) {
            pending_ = false;
            fail(Error::QueueRejected, next);
        }
    }

    [[nodiscard]] Result result() const noexcept { return result_; }

private:
    struct Step { std::uint8_t reg, value, mask; bool read; };
    void addWrite(std::uint8_t reg, std::uint8_t value) { steps_[count_++] = {reg,value,0,false}; }
    void addRead(std::uint8_t reg, std::uint8_t value, std::uint8_t mask = 0xff) {
        steps_[count_++] = {reg,value,mask,true};
    }
    void fail(Error error, const Step& step) {
        if (cleaning_) {
            result_.state = State::Failed; // original failure retained
            return;
        }
        result_.error = error;
        result_.reg = step.reg;
        result_.expected = step.value;
        result_.actual = rx_;
        if (identified_) {
            cleaning_ = true;
            index_ = 0;
        } else {
            result_.state = State::Failed; // never write shutdown to an unknown device
        }
    }

    i2c::interfaces::II2cMasterBus& bus_;
    exec::interfaces::IExecutor& executor_;
    std::uint8_t address_;
    Result result_{};
    std::array<Step, 32> steps_{};
    const std::array<Step, 2> cleanup_{{{0x1a,0x10,0,false}, {0x1a,0x10,0x11,true}}};
    std::size_t count_ = 0, index_ = 0;
    std::array<std::uint8_t, 2> tx_{};
    std::uint8_t rx_ = 0;
    bool pending_ = false, completed_ = false, ok_ = false, identified_ = false, cleaning_ = false;
};
}
