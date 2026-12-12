// Minimal in-process HAL subscriber on a preauthorized, input-only VirtualMac.
// Never dereference a sample. Count callbacks and compare the device clock
// to the monotonic clock with no UI, conversion, dispatch, files or helper.
#import <CoreAudio/CoreAudio.h>
#import <AVFoundation/AVFoundation.h>
#import <stdatomic.h>
#import <unistd.h>
#import <math.h>
#import <sys/sysctl.h>

typedef struct { UInt64 when; int jump; UInt32 preceding; UInt64 hostDelta; } Gap;
typedef struct {
    atomic_uint ready;
    unsigned failures, callbacks, gaps;
    uint64_t frames, host;
    double expected;
    UInt32 previous;
    Gap intervals[128];
} Capture;

static OSStatus input(AudioDeviceID device, const AudioTimeStamp *now,
    const AudioBufferList *in, const AudioTimeStamp *stamp, AudioBufferList *out,
    const AudioTimeStamp *outStamp, void *opaque) {
    Capture *p = opaque;
    const UInt32 both = kAudioTimeStampSampleTimeValid | kAudioTimeStampHostTimeValid;
    if (!in || !stamp || in->mNumberBuffers != 1 || in->mBuffers[0].mNumberChannels != 2 ||
        (stamp->mFlags & both) != both || !in->mBuffers[0].mData || !in->mBuffers[0].mDataByteSize ||
        in->mBuffers[0].mDataByteSize%8 || !isfinite(stamp->mSampleTime)) {
        p->failures++;
        return noErr;
    }
    UInt32 n = in->mBuffers[0].mDataByteSize/8;
    if (p->previous && fabs(stamp->mSampleTime - p->expected)>=1) {
        if (p->gaps < 128) {
            p->intervals[p->gaps++] = (Gap){stamp->mHostTime,
                (int)(stamp->mSampleTime - p->expected),
                p->previous, stamp->mHostTime - p->host};
        } else p->failures++;
    }
    p->expected = stamp->mSampleTime+n;
    p->host = stamp->mHostTime;
    p->previous = n;
    p->frames += n;
    if (++p->callbacks == 4) atomic_store_explicit(&p->ready,1,memory_order_release);
    return noErr;
}

static UInt32 streams(AudioDeviceID device, AudioObjectPropertyScope scope) {
    AudioObjectPropertyAddress key = {kAudioDevicePropertyStreams,scope,kAudioObjectPropertyElementMain};
    UInt32 n = 0;
    if (AudioObjectGetPropertyDataSize(device,&key,0,NULL,&n) != noErr) exit(21);
    return n;
}

static AudioDeviceID route(void) {
    AudioObjectPropertyAddress key = {kAudioHardwarePropertyDefaultInputDevice,
        kAudioObjectPropertyScopeGlobal,kAudioObjectPropertyElementMain};
    AudioDeviceID device = 0;
    UInt32 n = sizeof(device);
    if (AudioObjectGetPropertyData(kAudioObjectSystemObject,&key,0,NULL,&n,&device)!=noErr ||
        !device || streams(device,kAudioDevicePropertyScopeInput)!=sizeof(AudioStreamID) ||
        streams(device,kAudioDevicePropertyScopeOutput)!=0) exit(22);
    key.mScope=kAudioDevicePropertyScopeInput;
    key.mSelector=kAudioDevicePropertyStreamFormat;
    AudioStreamBasicDescription format = {0};
    n=sizeof(format);
    if (AudioObjectGetPropertyData(device,&key,0,NULL,&n,&format)!=noErr ||
        format.mSampleRate!=48000 || format.mChannelsPerFrame!=2 || format.mBytesPerFrame!=8)
        exit(23);
    return device;
}

int main(void) {
    @autoreleasepool {
        char model[128] = {0}; size_t bytes=sizeof(model);
        NSDictionary *env = NSProcessInfo.processInfo.environment;
        if (![env[@"RUNNER_ENVIRONMENT"] isEqualToString:@"github-hosted"] ||
            ![env[@"GITHUB_ACTIONS"] isEqualToString:@"true"] ||
            sysctlbyname("hw.model", model, &bytes,NULL,0)!=0 ||
            strncmp(model, "VirtualMac",10) ||
            [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio]!=AVAuthorizationStatusAuthorized)
            return 20;
        static Capture state;
        AudioDeviceID device=route();
        AudioDeviceIOProcID token=NULL;
        if (AudioDeviceCreateIOProcID(device,input,&state,&token)!=noErr || !token ||
            AudioDeviceStart(device,token)!=noErr) return 24;
        for (int n=0;n<200 && !atomic_load_explicit(&state.ready,memory_order_acquire);n++)
            usleep(20000);
        if (!atomic_load(&state.ready) || route()!=device) return 25;
        puts("observed"); fflush(stdout);
        if (getchar()!='T') return 26;
        if (AudioDeviceStop(device,token)!=noErr || AudioDeviceDestroyIOProcID(device,token)!=noErr)
            return 27;
        printf("[%u,%llu,%u,[",state.callbacks,(unsigned long long)state.frames,state.failures);
        for (int n=0;n<state.gaps;n++) {
            Gap gap=state.intervals[n];
            printf("%s[%llu,%d,%u,%llu]",n?",":"",(unsigned long long)gap.when,
                gap.jump,gap.preceding,(unsigned long long)gap.hostDelta);
        }
        puts("]]");
        return state.failures ? 28 : 0;
    }
}
