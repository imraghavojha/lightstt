// Disposable GitHub-hosted VM fixture. No outputs, networking or disk access.
// Each input has a stable signature and shares a display name with another.
#include <aspl/Driver.hpp>
#include <cmath>
#include <memory>
#include <string>

namespace {
class Input final : public aspl::IORequestHandler {
    const double scale;
    const UInt32 channels;

public:
    Input(UInt32 hz, UInt32 rate, UInt32 count)
        : scale(2 * M_PI * hz / rate), channels(count) {}

    void OnReadClientInput(const std::shared_ptr<aspl::Client>&,
        const std::shared_ptr<aspl::Stream>&, Float64, Float64 timestamp,
        void* data, UInt32 length) override {
        auto* samples = static_cast<SInt16*>(data);
        const UInt32 frames = length / sizeof(SInt16) / channels;
        for (UInt32 n = 0; n < frames; n++) {
            auto x = static_cast<SInt16>(std::sin((timestamp + n) * scale) * 8192);
            for (UInt32 c = 0; c < channels; ++c) *samples++ = x;
        }
    }
};

std::shared_ptr<aspl::Driver> makeFixture() {
    auto context = std::make_shared<aspl::Context>();
    auto plugin = std::make_shared<aspl::Plugin>(context);

    auto add = [&](int index, UInt32 hz, UInt32 rate, UInt32 count) {
        aspl::DeviceParameters params;
        params.DeviceUID = "org.lighttts.ci.signal." + std::to_string(index);
        params.Name = index < 2 ? "Test input" : "Virtual input";
        params.CanBeDefault = false;
        params.CanBeDefaultForSystemSounds = false;
        params.SampleRate = rate;
        params.ChannelCount = count;
        auto device = std::make_shared<aspl::Device>(context, params);
        device->AddStreamAsync(aspl::Direction::Input);
        device->SetIOHandler(std::make_shared<Input>(hz, rate, count));
        plugin->AddDevice(device);
    };
    add(0, 500, 16000, 1);
    add(1, 1250, 48000, 2);
    add(2, 750, 8000, 1);
    add(3, 875, 44100, 2);
    add(4, 0, 32000, 1);
    return std::make_shared<aspl::Driver>(context, plugin);
}
} // namespace

extern "C" void* CreateSignal(CFAllocatorRef, CFUUIDRef type) {
    if (!CFEqual(type, kAudioServerPlugInTypeUUID)) return nullptr;
    static auto driver = makeFixture();
    return driver->GetReference();
}
