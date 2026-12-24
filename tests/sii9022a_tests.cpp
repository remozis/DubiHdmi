#include "hdmi/implementations/SiI9022a.h"
#include <cassert>
#include <vector>
#include <utility>

using hdmi::implementations::SiI9022a;
struct Executor : exec::interfaces::IExecutor {
    void post(std::function<void()> f) override { f(); }
};
struct Bus : i2c::interfaces::II2cMasterBus {
    struct Transaction { unsigned reg, value; bool read; };
    std::array<std::uint8_t, 256> regs{};
    std::vector<Transaction> log;
    int failAt=-1, rejectAt=-1, corruptRead=-1;
    bool failShutdown=false;
    Bus() { regs[0x1b]=0xb0; }
    bool transfer(std::uint8_t addr,const std::uint8_t* tx,std::size_t txLen,
                  std::uint8_t* rx,std::size_t rxLen, TransferCallback cb,
                  exec::interfaces::IExecutor& ex) override {
        assert(addr==0x3b && !pending && tx && ((txLen==1 && rxLen==1 && rx) ||
               (txLen==2 && rxLen==0 && !rx)));
        unsigned n=log.size();
        log.push_back({tx[0], txLen==2 ? unsigned(tx[1]) : 0u, rxLen!=0});
        if (int(n)==rejectAt) return false;
        pending=[=,this,&ex] {
            bool ok=int(n)!=failAt && !(failShutdown && tx[0]==0x1a && txLen==2 && tx[1]==0x10 && n>4);
            if (ok) {
                if (rxLen) *rx = regs[tx[0]] ^ (int(tx[0])==corruptRead ? 1 : 0);
                else regs[tx[0]]=tx[1];
            }
            ex.post([cb,ok]{cb(ok);});
        };
        return true;
    }
    void pump() { if(pending) {auto p=std::move(pending); pending={}; p();} }
    std::function<void()> pending;
};

void drive(SiI9022a& tx,Bus& bus) {
    for(unsigned i=0;i<100 && tx.result().state==SiI9022a::State::Configuring;++i) {
        tx.poll(); tx.poll(); bus.pump();
    }
    assert(tx.result().state!=SiI9022a::State::Configuring);
    assert(!bus.pending);
}
int main() {
    using namespace hdmi::defs;
    using hdmi::implementations::TpiVideoModeBytes;
    using E=SiI9022a::Error;
    using S=SiI9022a::State;
    for (auto mode : {mode1080p60,mode1920x1200}) {
        Executor ex; Bus bus; SiI9022a tx(bus,ex);
        assert(tx.begin(mode)); assert(!tx.begin(mode));
        drive(tx,bus);
        assert(tx.result().state==S::Ready);
        assert(bus.log[0].reg==0xc7 && bus.log[0].value==0);
        assert(bus.log[1].reg==0x1b && bus.log[1].read);
        assert(bus.log[2].reg==0x1a && bus.log[2].value==0x10);
        assert(bus.regs[8]==0x70 && bus.regs[9]==0 && bus.regs[10]==0);
        const auto expected = mode.vActive==1080 ?
            TpiVideoModeBytes{2,0x3a,0x70,0x17,0x98,8,0x65,4} :
            TpiVideoModeBytes{0x28,0x3c,0x6b,0x17,0x20,8,0xd3,4};
        for (std::size_t i=0;i<expected.size();++i) assert(bus.regs[i]==expected[i]);
        assert(bus.log[bus.log.size()-2].reg==0x1a && bus.log[bus.log.size()-2].value==0);
        assert(bus.log.back().read && bus.log.back().reg==0x1a);
        assert(bus.regs[0x1a]==0);
        // Exercise a bus error at every operation, including activation and its readback.
        auto operations=bus.log.size();
        for (unsigned i=0;i<operations;++i) {
            Executor e; Bus b; SiI9022a d(b,e); b.failAt=i;
            assert(d.begin(mode)); drive(d,b);
            assert(d.result().state==S::Failed && d.result().error==E::BusFailure);
            assert(d.result().shutdownVerified==(i>=2));
            if(i>=2) assert(b.regs[0x1a]==0x10);
        }
    }
    { Executor e; Bus b; SiI9022a d(b,e); b.regs[0x1b]=0xab;
      assert(d.begin(mode1080p60)); drive(d,b);
      assert(d.result().error==E::WrongIdentity && d.result().actual==0xab && b.log.size()==2); }
    { Executor e; Bus b; SiI9022a d(b,e); b.corruptRead=0x08;
      assert(d.begin(mode1080p60)); drive(d,b);
      assert(d.result().error==E::ReadbackMismatch && d.result().reg==8 &&
             d.result().shutdownVerified && b.regs[0x1a]==0x10); }
    { Executor e; Bus b; SiI9022a d(b,e); b.rejectAt=5;
      assert(d.begin(mode1080p60)); drive(d,b);
      assert(d.result().error==E::QueueRejected && d.result().shutdownVerified); }
    { Executor e; Bus b; SiI9022a d(b,e); b.failAt=5; b.failShutdown=true;
      assert(d.begin(mode1080p60)); drive(d,b);
      assert(d.result().error==E::BusFailure && !d.result().shutdownVerified); }
    { Executor e; Bus b; SiI9022a d(b,e);
      assert(!d.begin({}) && d.result().error==E::InvalidMode && b.log.empty()); }
}
