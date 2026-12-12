// A synthetic headset profile with a stable device UID. Its input stream
// can disappear while the device itself is still connected.
class ProfileDevice final : public aspl::Device {
    std::atomic_bool renamed{false};

public:
    using aspl::Device::Device;

    std::string GetName() const override {
        return renamed.load() ? "Updated profile" : aspl::Device::GetName();
    }

#if LIGHTTTS_RATE
    std::vector<AudioValueRange> GetAvailableSampleRates() const override {
        if (GetNominalSampleRate() == 44100 || GetNominalSampleRate() == 48000)
            return {{44100,44100}, {48000,48000}};
        return aspl::Device::GetAvailableSampleRates();
    }
#endif

    void switchTo(CFStringRef value) {
        if (!value || CFGetTypeID(value) != CFStringGetTypeID()) return;
#if LIGHTTTS_RATE
        if (CFEqual(value, CFSTR("fast"))) SetNominalSampleRateAsync(48000);
        if (CFEqual(value, CFSTR("restore"))) SetNominalSampleRateAsync(44100);
#endif
        const auto input = aspl::Direction::Input;
        if (CFEqual(value, CFSTR("remove"))) {
            if (auto stream = GetStreamByIndex(input, 0)) RemoveStreamAsync(stream);
        } else if (CFEqual(value, CFSTR("add"))) {
            if (!GetStreamByIndex(input, 0)) AddStreamAsync(input);
        } else if (CFEqual(value, CFSTR("sleep"))) {
            SetIsAlive(false);
        } else if (CFEqual(value, CFSTR("wake"))) {
            SetIsAlive(true);
        } else if (CFEqual(value, CFSTR("rename")) || CFEqual(value, CFSTR("reset"))) {
            renamed = CFEqual(value, CFSTR("rename"));
            NotifyPropertyChanged(kAudioObjectPropertyName);
        }
    }
};
