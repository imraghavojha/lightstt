// Disposable GitHub-hosted VM fixture. No outputs, networking or disk access.
// Each input has a stable signature and shares a display name with another.
#include <aspl/Driver.hpp>
#include <atomic>
#include <dispatch/dispatch.h>
#include <cmath>
#include <memory>
#include <string>

namespace {
class Input final : public aspl::IORequestHandler, public aspl::ControlRequestHandler {
    const double scale;
    const UInt32 channels;
#if LIGHTTTS_RAW
    std::atomic_uint32_t starts{0}, reads{0}, jumps{0}, framesRead{0};
    std::atomic_int64_t first{0}, next{0}, lastJump{0}, lastDelta{0};
#endif

public:
    Input(UInt32 hz, UInt32 rate, UInt32 count)
        : scale(2 * M_PI * hz / rate), channels(count) {}
#if LIGHTTTS_RAW
    OSStatus OnStartIO() override {
        ++starts;
        reads.store(0);
        jumps.store(0);
        framesRead.store(0);
        first.store(0);
        next.store(0);
        lastJump.store(0);
        lastDelta.store(0);
        return kAudioHardwareNoError;
    }
    CFStringRef evidence() const {
        return CFStringCreateWithFormat(kCFAllocatorDefault, nullptr,
            CFSTR("%u %u %u %u %lld %lld %lld %lld"),
            starts.load(), reads.load(), framesRead.load(), jumps.load(),
            (long long)first.load(), (long long)next.load(),
            (long long)lastJump.load(), (long long)lastDelta.load());
    }
#endif

    void OnReadClientInput(const std::shared_ptr<aspl::Client>&,
        const std::shared_ptr<aspl::Stream>&, Float64, Float64 timestamp,
        void* data, UInt32 length) override {
        auto* samples = static_cast<SInt16*>(data);
        const UInt32 frames = length / sizeof(SInt16) / channels;
#if LIGHTTTS_RAW
        // Before writing any samples, record the exact position requested
        // by the server. The generated tone still uses the unmodified clock.
        auto clock = static_cast<int64_t>(timestamp);
        auto expected = next.exchange(clock + frames);
        if (reads++ == 0) first.store(clock);
        else if (clock != expected) {
            jumps++;
            lastJump.store(clock);
            lastDelta.store(clock - expected);
        }
        framesRead.fetch_add(frames);
#endif
        for (UInt32 n = 0; n < frames; n++) {
            auto x = static_cast<SInt16>(std::sin((timestamp + n) * scale) * 8192);
            for (UInt32 c = 0; c < channels; ++c) *samples++ = x;
        }
    }
};

#if __has_include("TestUtterance.inc")
#include "TestUtterance.inc"

// The generated sentence exists only in the temporary build directory.
// The driver has no output streams and never opens a file.
class Speech final : public aspl::IORequestHandler, public aspl::ControlRequestHandler {
    std::atomic_uint32_t position{0}, opens{0}, reads{0}, gaps{0};
    std::atomic_int64_t next{0}, delta{0};

public:
    OSStatus OnStartIO() override {
        opens++;
        position.store(0);
        reads.store(0);
        gaps.store(0);
        next.store(0);
        delta.store(0);
        return kAudioHardwareNoError;
    }

    CFStringRef frames() const {
        return CFStringCreateWithFormat(kCFAllocatorDefault, nullptr, CFSTR("%u %u %u %u %lld"),
            opens.load(), reads.load(), position.load(), gaps.load(), (long long)delta.load());
    }
    void OnReadClientInput(const std::shared_ptr<aspl::Client>&,
        const std::shared_ptr<aspl::Stream>&, Float64, Float64 timestamp, void* data,
        UInt32 length) override {
        auto* samples = static_cast<SInt16*>(data);
        const UInt32 n = length / sizeof(SInt16);
        const auto base = position.fetch_add(n);
        const auto clock = static_cast<int64_t>(timestamp);
        const auto expected = next.exchange(clock + n);
        if (reads++ != 0 && clock != expected) {
            gaps++;
            delta.fetch_add(clock - expected);
        }
        for (UInt32 i = 0; i < n; ++i) {
            auto offset = base + i;
            samples[i] = offset >= 8000 && offset - 8000 < sentenceRepeats * std::size(sentence)
                ? sentence[(offset - 8000) % std::size(sentence)] : 0;
        }
    }
};
#endif

#if LIGHTTTS_PROFILE
#include "Profile.hpp"
#if LIGHTTTS_RATE
#include "Rate.hpp"
#endif
#endif

std::shared_ptr<aspl::Driver> makeFixture() {
    auto context = std::make_shared<aspl::Context>();
    auto plugin = std::make_shared<aspl::Plugin>(context);

    auto add = [&](int index, UInt32 hz, UInt32 rate, UInt32 count) {
        aspl::DeviceParameters params;
        params.DeviceUID = "org.lighttts.ci.signal." + std::to_string(index);
        params.Name = index == 5 ? "Fixture speech" : index < 2 ? "Test input" : "Virtual input";
        params.CanBeDefault = false;
        params.CanBeDefaultForSystemSounds = false;
        params.SampleRate = rate;
        params.ChannelCount = count;
#if LIGHTTTS_PROFILE
        auto device = std::make_shared<ProfileDevice>(context, params);
#else
        auto device = std::make_shared<aspl::Device>(context, params);
#endif
#if LIGHTTTS_RATE
        if (index == 3) {
            aspl::StreamParameters spec;
            spec.Direction = aspl::Direction::Input;
            device->AddStreamAsync(std::make_shared<RateStream>(context, device, spec));
        } else
#endif
        {
            device->AddStreamAsync(aspl::Direction::Input);
        }
#if LIGHTTTS_LEVELS
        // Input-only, non-default and unattached to sample processing.
        // HAL performs the same quantization and notifications as a device.
        if (index == 4) device->AddVolumeControlAsync(kAudioObjectPropertyScopeInput);
#endif
#if __has_include("TestUtterance.inc")
        if (index == 5) {
            auto speech = std::make_shared<Speech>();
            device->RegisterCustomProperty(0x6c746672, [speech](){return speech->frames();});
            device->SetControlHandler(speech);
            device->SetIOHandler(speech);
        } else
#endif
        {
            auto input = std::make_shared<Input>(hz, rate, count);
#if LIGHTTTS_RAW
            device->RegisterCustomProperty(0x6c747261, [input]() { return input->evidence(); });
            device->SetControlHandler(input);
#endif
            device->SetIOHandler(input);
        }
        plugin->AddDevice(device);
        return device;
    };
    auto control = add(0, 500, 16000, 1);
    add(1, 1250, 48000, 2);
    add(2, 750, 8000, 1);
    auto profile = add(3, 875, 44100, 2);
    add(4, 0, 32000, 1);
#if LIGHTTTS_PROFILE
    std::weak_ptr<aspl::Plugin> publisher = plugin;
    control->RegisterCustomProperty(0x6c747370,
        [profile]() { return CFStringCreateCopy(kCFAllocatorDefault, profile->GetIsAlive() ? CFSTR("alive") : CFSTR("gone")); },
        [profile, publisher](CFStringRef value) {
            if (!value || CFGetTypeID(value) != CFStringGetTypeID()) return;
            auto owner = profile;
            auto service = publisher.lock();
            if (!service) return;
            auto command = CFStringCreateCopy(kCFAllocatorDefault, value);
            // The HAL setter must return before notifying clients of an
            // independent device change. Avoid reentering the host in SetProperty.
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
                // IsAlive is a driver property. The host still reports the
                // device as alive until the plugin also withdraws it.
                owner->switchTo(command);
                if (CFEqual(command, CFSTR("sleep"))) service->RemoveDevice(owner);
                if (CFEqual(command, CFSTR("wake"))) service->AddDevice(owner);
                CFRelease(command);
            });
        });
#endif
#if __has_include("TestUtterance.inc")
    add(5, 0, 16000, 1);
#endif
    return std::make_shared<aspl::Driver>(context, plugin);
}
} // namespace

extern "C" void* CreateSignal(CFAllocatorRef, CFUUIDRef type) {
    if (!CFEqual(type, kAudioServerPlugInTypeUUID)) return nullptr;
    static auto driver = makeFixture();
    return driver->GetReference();
}
