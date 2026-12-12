// One driver-level configuration change updates the device and this input's
// two format properties atomically from Core Audio's perspective.
class RateStream final : public aspl::Stream {
    std::weak_ptr<aspl::Device> parent;
public:
    RateStream(std::shared_ptr<const aspl::Context> context,
               std::shared_ptr<aspl::Device> device, const aspl::StreamParameters& params)
        : aspl::Stream(context, device, params), parent(device) {}

    AudioStreamBasicDescription GetPhysicalFormat() const override {
        auto result = aspl::Stream::GetPhysicalFormat();
        if (auto owner = parent.lock()) result.mSampleRate = owner->GetNominalSampleRate();
        return result;
    }
    AudioStreamBasicDescription GetVirtualFormat() const override {
        return GetPhysicalFormat();
    }
};
