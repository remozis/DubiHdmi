// DubiHdmi composition root. Golden is linked as a library; no live
// Golden object or USB session is inherited.
#include "golden/Factory.h"
#include "boot/implementations/MonocypherEd25519Verifier.h"
#include "boot/implementations/ApplicationImageValidator.h"
#include "boot/implementations/CachedApplicationCatalog.h"
#include "boot/implementations/Sha256.h"
#include "recovery/implementations/ReadOnlyRecoveryService.h"
#include "recovery/defs/ManagedUpdateWire.h"
#include "zynq/storage/implementations/SdManagedImageStore.h"
#include "zynq/storage/implementations/SdBenchJournalStorage.h"
#include "zynq/storage/implementations/SdImageMetadataSource.h"
#include "zynq/platform/implementations/ZynqSystemWatchdog.h"
#include "zynq/platform/implementations/ZturnUsbStartup.h"
#include "zynq/platform/defs/ZturnUsbPower.h"
#include "zynq/platform/implementations/ZturnSystemStatus.h"
#include "zynq/usb/defs/ProtocolResult.h"
#include "zynq/usb/implementations/CooperativeExecutor.h"
#include "zynq/usb/implementations/ProtocolSessionOwner.h"
#include "zynq/usb/implementations/UsbConnectionSupervisor.h"
#include "zynq/usb/implementations/UsbDeviceLink.h"
#include "zynq/usb/implementations/ZynqUsbDeviceTransport.h"
#include "diagnostics/implementations/UsbEnumeration.h"
#include "diagnostics/implementations/ZynqMemoryAccess.h"
#include "buffer/implementations/StaticBufferPool.h"
#include "discovery/implementations/DeviceDiscovery.h"
#include "event/implementations/StaticEventQueue.h"
#include "request/implementations/RequestManager.h"
#include "service/implementations/StaticServiceRegistry.h"
#include "service/implementations/StaticCommandService.h"
#include "session/implementations/SessionCoordinator.h"
#include "transport/implementations/AsyncDeviceTransport.h"
#include "wire/implementations/BulkStreamAdapter.h"
#include "wire/implementations/InterruptEventAdapter.h"
#include "wire/implementations/ProtocolDispatcher.h"
#include "wire/implementations/TypedEventPublisher.h"
#include "managed_public_key.h"
#include <algorithm>
#include "DisplayPs.h"
#include "WordRuns.h"
#include "managed_bitstream.h"
#include "zynq/fpga/implementations/ZynqPcapProgrammer.h"
#include "zynq/fpga/implementations/IdentityPcapDmaSource.h"
#include "zynq/i2c/implementations/ZynqI2cMasterHw.h"
#include "hdmi/implementations/SiI9022a.h"
#include "i2c/implementations/I2cMasterController.hpp"

extern "C" {
volatile zynq::usb::defs::ProtocolResult dubi_diagnostic_result{};
using Initializer=void(*)();
extern Initializer __preinit_array_start[],__preinit_array_end[];
extern Initializer __init_array_start[],__init_array_end[];
// No vendor CRT startup: this executable never returns to the launcher.
void* __dso_handle=&__dso_handle;

}

namespace {
struct DisplayResult {
    std::uint32_t magic,version,stage,mode,pcapError,pcapStatus,pcapInterrupts,
        sclHz,txError,txRegister,txExpectedActual,i2cError,shutdownVerified;
};
static_assert(sizeof(DisplayResult)==52);
struct PsI2cRegisters {
    diagnostics::interfaces::IMemoryAccess& memory;
    std::uint32_t read(unsigned offset){return memory.read32(0xe0004000u+offset);}
    void write(unsigned offset,std::uint32_t value){memory.write32(0xe0004000u+offset,value);}
    std::uint64_t nowMicros(){
        // The qualified PS-only profile runs the global timer at CPU/2.
        // Read it coherently without resetting the supervisor's timebase.
        constexpr std::uint64_t hz=333333333;
        std::uint32_t hi,lo;
        do {
            hi=memory.read32(0xf8f00204u);
            lo=memory.read32(0xf8f00200u);
        } while (hi!=memory.read32(0xf8f00204u));
        const auto t=(std::uint64_t(hi)<<32)|lo;
        return (t/hz)*1000000ull+(t%hz)*1000000ull/hz;
    }
};
struct InlineExecutor final : exec::interfaces::IExecutor {
    void post(std::function<void()> fn) override {fn();}
};
class JournalObserver final : public zynq::storage::interfaces::IJournalWriteObserver {
public:
    void stageChanged(zynq::storage::defs::JournalWriteStage) override {}
};
}

extern "C" { volatile DisplayResult dubi_hdmi_result{}; }

extern "C" [[noreturn]] void dubi_standalone_main(const std::uint8_t* bytes) {
    using namespace boot::defs;
    using namespace boot::implementations;
    using namespace zynq::platform::implementations;
    using namespace zynq::usb::implementations;
    using Error=diagnostics::defs::UsbEnumerationError;
    using State=diagnostics::defs::UsbEnumerationState;
    // Assembly has copied and consumed the fixed 64-byte handoff frame.
    static_assert(standaloneHandoffBytes==64);
    StandaloneHandoffFrame frame{};
    std::copy_n(bytes,frame.size(),frame.begin());
    for (auto* p=__preinit_array_start;p!=__preinit_array_end;++p) (*p)();
    for (auto* p=__init_array_start;p!=__init_array_end;++p) (*p)();

    diagnostics::implementations::ZynqMemoryAccess memory;
    ZynqSystemWatchdog watchdog(memory);
    auto& mailbox=dubi_diagnostic_result;
    auto& result=mailbox.enumeration;
    auto& display=dubi_hdmi_result;
    display.magic=0x48444d49; display.version=2;
    display.mode=hdmi::managed::bitstream::mode1200?1200:1080;
    const auto stage=[&](std::uint32_t value){memory.synchronize();display.stage=value;memory.synchronize();};
    const auto fail=[&] {
        stage(0x80000000u|display.stage);
        result.error=static_cast<std::uint32_t>(Error::TransferError);
        result.state=static_cast<std::uint32_t>(State::Failed);
        memory.synchronize();
        watchdog.reset();
        park();
    };
    stage(1);
    if (!watchdog.armed()) fail();
    constexpr diagnostics::defs::UsbIdentity usbIdentity{DUBI_USB_VID,DUBI_USB_PID};
    if (!prepareUsb(result,0x44554247u,usbIdentity)) fail();

    // Explicit runtime assembly. Only the factory implementation knows the
    // concrete managed boot, updater, policy, and command implementations.
    const auto* factory=golden::factory();
    static JournalObserver journalObserver;
    static zynq::storage::implementations::SdManagedJournalStorage journalStorage(journalObserver);
    auto journal=factory->createBootJournal(journalStorage);
    if (!journal) fail();
    auto policy=factory->createBootPolicy(*journal);
    if (!policy) fail();
    auto managedBoot=factory->createStandaloneManagedBoot(*journal,*policy,watchdog);
    if (!managedBoot || !managedBoot->adopt(frame)) fail();
    frame.fill(0);
    // The watchdog remains armed throughout PCAP and transmitter startup.
    // The authenticated embedded stream is expanded into the app-only
    // staging area BEFORE any USB transport or updater can own that memory.
    using namespace hdmi::managed::bitstream;
    BspDelay delay;
    // MIO51 is a BOARD-wide reset shared by USB, HDMI and Ethernet.
    // Probe the USB PHY (including that reset) before either PL or
    // transmitter startup. Subsequent USB enumeration/reconnect does
    // not pulse MIO51 and must not invalidate configured video.
    diagnostics::implementations::UsbPhyProbe phy(memory,delay);
    if (!probeUsbPhy(phy,memory,result)) fail();
    hdmi::managed::DisplayPs displayPs(memory,delay);
    stage(2);
    if (!displayPs.prepare(div0,div1,ioMultiplier)) fail();
    stage(3);
    static_assert(wordCount*4ull<=standaloneStagingEnd-standaloneStaging);
    std::span<std::uint32_t> words(reinterpret_cast<std::uint32_t*>(standaloneStaging),wordCount);
    if (!hdmi::managed::expand(encoded,words)) fail();
    // Check the expanded stream against the digest embedded in signed RX.
    Sha256 bitHash;bitHash.reset();
    bitHash.update({reinterpret_cast<const std::uint8_t*>(words.data()),words.size_bytes()});
    if (bitHash.finish()!=pcapDigest) fail();
    stage(4);
    zynq::fpga::implementations::IdentityPcapDmaSource dma(memory,standaloneStaging,standaloneStagingEnd);
    zynq::fpga::implementations::ZynqPcapProgrammer programmer(memory,delay,dma);
    const auto programmed=programmer.program(words);
    display.pcapError=static_cast<std::uint32_t>(programmed.error);
    display.pcapStatus=programmed.controllerStatus;
    display.pcapInterrupts=programmed.controllerInterrupts;
    if (!programmed.ok()) fail(); // retain DMA source until system reset
    std::fill(words.begin(),words.end(),0u);
    memory.synchronize();
    stage(5);
    if (!displayPs.resetI2c0()) fail();
    delay.microseconds(100000); // allow fixed MMCM/transmitter clock settle
    PsI2cRegisters registers{memory};
    zynq::i2c::implementations::ZynqI2cMasterHw i2cHardware(registers);
    if (!i2cHardware.initialize(i2cClockHz)) fail();
    display.sclHz=i2cHardware.frequencyHz();
    InlineExecutor txExecutor;
    i2c::implementations::I2cMasterController bus(i2cHardware);
    hdmi::implementations::SiI9022a transmitter(bus,txExecutor);
    const auto& mode=mode1200?hdmi::defs::mode1920x1200:hdmi::defs::mode1080p60;
    using TxState=hdmi::implementations::SiI9022a::State;
    if (!transmitter.begin(mode)) fail();
    for (unsigned i=0;transmitter.result().state==TxState::Configuring && i<1000000;++i) {
        transmitter.poll();bus.mainDrain();
        if (!display.i2cError) display.i2cError=static_cast<std::uint32_t>(i2cHardware.lastError());
    }
    const auto tx=transmitter.result();
    display.txError=static_cast<std::uint32_t>(tx.error);display.txRegister=tx.reg;
    display.txExpectedActual=(unsigned(tx.expected)<<8)|tx.actual;
    display.shutdownVerified=tx.shutdownVerified;
    if (tx.state!=TxState::Ready) fail();
    stage(6);

    static MonocypherEd25519Verifier signatures(dubiManagedPublicKey);
    auto verifier=factory->createManagedImageVerifier(signatures,ImageFormats::Both);
    if (!verifier) fail();
    static zynq::storage::implementations::SdManagedImageStore store(*verifier);
    static_assert(maxSignedImageBytes<=standaloneStagingEnd-standaloneStaging);
    std::span<std::uint8_t> staging(reinterpret_cast<std::uint8_t*>(standaloneStaging),maxSignedImageBytes);
    auto updater=factory->createManagedUpdater(*journal,store,*managedBoot,*verifier,staging);
    if (!updater) fail();
    auto bootControl=factory->createManagedBootControl(*policy,store);
    if (!bootControl) fail();
    auto commands=factory->createManagedUpdateCommands(*updater,*managedBoot,*bootControl);
    if (!commands) fail();
    service::implementations::StaticCommandService<8> managedService(
        recovery::managed::serviceId,recovery::managed::serviceVersion,recovery::managed::serviceName);
    if (commands->registerCommands(managedService)!=service::defs::CommandRegistrationStatus::Success) fail();
    managedService.seal();

    ZturnSystemStatus system(memory,false);
    diagnostics::implementations::UsbControlRequests control(usbIdentity,zynq::platform::defs::zturnV1UsbPower,true,true);
    CooperativeExecutor executor;
    ZynqUsbDeviceTransport usbTransport(memory,mailbox.transport);
    UsbDeviceLink link(usbTransport);
    diagnostics::implementations::UsbEnumeration device(memory,delay,control,result,&usbTransport);
    CachedApplicationCatalog catalog;
    LoadProbeReport loadProbe{};
    recovery::implementations::ReadOnlyRecoveryService recoveryService(system,catalog,loadProbe,true);
    service::implementations::StaticServiceRegistry<2> registry;
    if (registry.registerService(recoveryService)!=service::defs::RegistrationStatus::Success ||
        registry.registerService(managedService)!=service::defs::RegistrationStatus::Success) fail();
    registry.seal();
    static buffer::implementations::StaticBufferPool<128,16,4,2> privatePool,hostPool;
    static event::implementations::StaticEventQueue<16,24> events;
    wire::implementations::TypedEventPublisher publisher(events,24);
    static request::implementations::RequestManager<2,512,512,128> manager(registry,privatePool,publisher);
    const auto kind=managedBoot->status().active==JournalSlot::A ?
        discovery::defs::ApplicationKind::ApplicationA : discovery::defs::ApplicationKind::ApplicationB;
    discovery::implementations::DeviceDiscovery discovery(
        {"zturn-v1-standalone","MYIR Z-turn V1","1.1.1",kind},{1,0,512,128,24,2},registry,system);
    session::implementations::SessionCoordinator sessions(manager,events,hostPool,link);
    wire::implementations::ProtocolDispatcher dispatcher(manager,manager,discovery,events);
    static wire::implementations::BulkStreamAdapter bulk(sessions,dispatcher);
    wire::implementations::InterruptEventAdapter interrupt(events);
    static transport::implementations::AsyncDeviceTransport<512,512> pump(link,sessions,bulk,interrupt);
    ProtocolSessionOwner owner(link,sessions,pump);
    if (!usbTransport.start(link,executor)) fail();
    // No command polling before durable confirmation. PCAP, transmitter
    // and USB startup have to succeed; monitor picture itself is not sensed.
    UsbConnectionSupervisor connection(device,executor,owner,
        diagnostics::implementations::UsbEnumeration::Startup::AllowAttachedBDevice);
    if (connection.initialize()!=Error::None || !managedBoot->confirmReady() || !watchdog.disarm()) fail();
    stage(7);

    static Sha256 hash;
    static ApplicationImageValidator validator(hash,
        {zturnV1Target,benchEntry,benchStackBottom},verifier->trailerBytes(),ImageFormats::Both);
    static zynq::storage::implementations::SdImageMetadataSource metadata(validator);
    (void)catalog.capture(metadata);
    bool catalogRefreshed=false;
    for (;;) {
        const auto previous=sessions.snapshot();
        const auto status=connection.tick();
        const auto snap=sessions.snapshot();
        if (previous.state!=session::defs::SessionState::Closed &&
            snap.state==session::defs::SessionState::Closed) commands->sessionClosed();
        if (updater->activationPending() && !catalogRefreshed) {
            catalogRefreshed=true;
            (void)catalog.capture(metadata);
        }
        if (commands->rebootRequested() && snap.state==session::defs::SessionState::Closed &&
            status==transport::defs::PollStatus::Closed) watchdog.reset();
        mailbox.sessionState=static_cast<std::uint32_t>(snap.state);
        mailbox.generation=static_cast<std::uint32_t>(snap.token.generation);
        mailbox.transportFault=static_cast<std::uint32_t>(pump.lastFault());
        mailbox.pollStatus=static_cast<std::uint32_t>(status);
        memory.synchronize();
        // Application-specific work can continue here, even when USB is
        // detached, draining, or permanently faulted. Raster runs in PL.
        if (device.state()==State::WaitingForCable || device.state()==State::Failed)
            delay.microseconds(1000);
    }
}
