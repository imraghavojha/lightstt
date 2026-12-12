// Standalone VM control to separate Core Audio's work from application work.
// Input-only. No changes to sample rate, global device size, gain or route.
#import <AVFoundation/AVFoundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <CoreAudio/CoreAudio.h>
#import <stdatomic.h>

#define CHECK(value) do { if (!(value)) { printf("FAIL %d\n",__LINE__); fflush(stdout); exit(4); } } while(0)
#define OK(value) CHECK((value)==noErr)
static AudioUnit unit;
static AudioBufferList *sink;
static dispatch_source_t source;
static _Atomic unsigned delivered;
static unsigned calls,frames,errors,remaining;
static unsigned channels,slice,cadence;
static bool nonzero = false;
static void receive(const AudioBufferList *input) {
    unsigned total = 0;
    for (unsigned i=0; i<input->mNumberBuffers; i++) {
        const AudioBuffer *b = &input->mBuffers[i];
        if (!b->mData) { errors++; continue; }
        unsigned length = b->mDataByteSize / sizeof(Float32);
        total += length;
        const float *p = b->mData;
        for (unsigned j=0;j<length;++j) nonzero |= p[j]!=0;
    }
    if (!total || total % channels) { errors++; return; }
    calls++;
    total /= channels;
    frames += total;
    remaining += total;
    if (source && remaining >= cadence) {
        dispatch_source_merge_data(source,1);
        remaining = 0;
    }
}
static OSStatus capture(void *ctx, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *stamp, UInt32 bus, UInt32 count, AudioBufferList *out) {
    if(count>slice) {errors++; return noErr;}
    for(unsigned i=0;i<channels;++i) sink->mBuffers[i].mDataByteSize=count*sizeof(float);
    OSStatus s=AudioUnitRender(unit,flags,stamp,bus,count,sink);
    if(s!=noErr) errors++; else receive(sink);
    return noErr;
}
static OSStatus direct(AudioDeviceID id,const AudioTimeStamp *current, const AudioBufferList *input, const AudioTimeStamp *inTime, AudioBufferList *out, const AudioTimeStamp *outTime, void *ctx){
    if(out)for (unsigned i=0;i<out->mNumberBuffers;i++) if(out->mBuffers[i].mData) errors++;
    if(input)receive(input); else errors++;
    return noErr;
}
static unsigned get(AudioObjectID obj, UInt32 property, UInt32 scope){
    UInt32 v=0,bytes=4;
    AudioObjectPropertyAddress address={property,scope,kAudioObjectPropertyElementMain};
    OK(AudioObjectGetPropertyData(obj,&address,0,NULL,&bytes,&v));
    CHECK(bytes==4);
    return v;
}
static UInt32 streams(AudioDeviceID obj,UInt32 scope){
    AudioObjectPropertyAddress addr={kAudioDevicePropertyStreams,scope,kAudioObjectPropertyElementMain};
    UInt32 size=0;
    OK(AudioObjectGetPropertyDataSize(obj,&addr,0,NULL,&size));
    return size/sizeof(AudioStreamID);
}
static AudioDeviceIOProcID start(AudioDeviceID obj) {
    AudioDeviceIOProcID token=NULL;
    OK(AudioDeviceCreateIOProcID(obj,direct,NULL,&token));
    CHECK(token);
    // Disable outputs only for our own private IOProc before starting it.
    UInt32 count=streams(obj,kAudioDevicePropertyScopeOutput);
    if(count) {
        UInt32 size=offsetof(AudioHardwareIOProcStreamUsage,mStreamIsOn)+count*sizeof(UInt32);
        AudioHardwareIOProcStreamUsage *use=calloc(1,size);
        use->mIOProc=(void*)token;
        use->mNumberStreams=count;
        AudioObjectPropertyAddress addr={kAudioDevicePropertyIOProcStreamUsage,kAudioDevicePropertyScopeOutput,kAudioObjectPropertyElementMain};
        OK(AudioObjectSetPropertyData(obj,&addr,0,NULL,size,use));
        for(unsigned i=0;i<count;i++) use->mStreamIsOn[i]=1;
        OK(AudioObjectGetPropertyData(obj,&addr,0,NULL,&size,use));
        CHECK(use->mNumberStreams==count);
        for(unsigned i=0;i<count;i++) CHECK(!use->mStreamIsOn[i]);
        free(use);
    }
    OK(AudioDeviceStart(obj,token));
    return token;
}
static void au(AudioDeviceID obj) {
    AudioComponentDescription desc = {kAudioUnitType_Output,kAudioUnitSubType_HALOutput,kAudioUnitManufacturer_Apple,0,0};
    AudioComponent c=AudioComponentFindNext(NULL,&desc);
    CHECK(c);
    OK(AudioComponentInstanceNew(c,&unit));
    UInt32 on=1,off=0,bytes=4;
    OK(AudioUnitSetProperty(unit,kAudioOutputUnitProperty_EnableIO,kAudioUnitScope_Input,1,&on,4));
    OK(AudioUnitSetProperty(unit,kAudioOutputUnitProperty_EnableIO,kAudioUnitScope_Output,0,&off,4));
    OK(AudioUnitGetProperty(unit,kAudioOutputUnitProperty_EnableIO,kAudioUnitScope_Output,0,&on,&bytes));
    CHECK(on==0);
    OK(AudioUnitSetProperty(unit,kAudioOutputUnitProperty_CurrentDevice,kAudioUnitScope_Global,0,&obj,4));
    AudioDeviceID actual=0;
    OK(AudioUnitGetProperty(unit,kAudioOutputUnitProperty_CurrentDevice,kAudioUnitScope_Global,0,&actual,&bytes));
    CHECK(actual==obj);
    AudioStreamBasicDescription format={0};
    bytes=sizeof(format);
    OK(AudioUnitGetProperty(unit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,1,&format,&bytes));
    CHECK(format.mChannelsPerFrame==channels && format.mSampleRate*0.06==cadence);
    format.mFormatID=kAudioFormatLinearPCM;
    format.mFormatFlags=kAudioFormatFlagsNativeFloatPacked|kAudioFormatFlagIsNonInterleaved;
    format.mBytesPerPacket=format.mBytesPerFrame=4;
    format.mBitsPerChannel=32;
    format.mFramesPerPacket=1;
    OK(AudioUnitSetProperty(unit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Output,1,&format,sizeof(format)));
    bytes=4;
    OK(AudioUnitGetProperty(unit,kAudioUnitProperty_MaximumFramesPerSlice,kAudioUnitScope_Global,0,&slice,&bytes));
    slice=MAX(slice,4096);
    CHECK(slice<65536);
    sink=calloc(1,offsetof(AudioBufferList,mBuffers)+sizeof(AudioBuffer)*channels);
    sink->mNumberBuffers=channels;
    for(unsigned i=0;i<channels;++i) {
        sink->mBuffers[i].mNumberChannels=1;
        sink->mBuffers[i].mData=calloc(slice,sizeof(float));
    }
    AURenderCallbackStruct callback = {capture,NULL};
    OK(AudioUnitSetProperty(unit,kAudioOutputUnitProperty_SetInputCallback,kAudioUnitScope_Global,0,&callback,sizeof(callback)));
    OK(AudioUnitInitialize(unit));
    OK(AudioOutputUnitStart(unit));
}
int main(int argc,char **argv) { @autoreleasepool {
    CHECK(argc==2 && getenv("RUNNER_ENVIRONMENT") && !strcmp(getenv("RUNNER_ENVIRONMENT"),"github-hosted"));
    CHECK(getenv("VIRTUAL_RUNNER") && !strcmp(getenv("VIRTUAL_RUNNER"),"yes"));
    CHECK([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio]==AVAuthorizationStatusAuthorized);
    int mode=atoi(argv[1]);
    AudioDeviceID obj=get(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultInputDevice,kAudioObjectPropertyScopeGlobal);
    CHECK(obj && streams(obj,kAudioDevicePropertyScopeInput)==1);
    AudioObjectPropertyAddress addr={kAudioDevicePropertyStreamFormat,kAudioDevicePropertyScopeInput,kAudioObjectPropertyElementMain};
    AudioStreamBasicDescription format={0};
    UInt32 bytes=sizeof(format);
    OK(AudioObjectGetPropertyData(obj,&addr,0,NULL,&bytes,&format));
    CHECK(format.mFormatID==kAudioFormatLinearPCM && (format.mFormatFlags&kAudioFormatFlagIsFloat) && format.mBitsPerChannel==32);
    channels=format.mChannelsPerFrame;
    CHECK(channels>0 && channels<=8 && format.mSampleRate==48000);
    cadence=(int)(format.mSampleRate*0.06);
    printf("READY %u %u %u\n",channels,(int)format.mSampleRate,streams(obj,kAudioDevicePropertyScopeOutput)); fflush(stdout);
    CHECK(getchar()=='S');
    if(mode>=3) {
        dispatch_queue_t q=dispatch_queue_create("test.signal",dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_USER_INITIATED,0));
        source=dispatch_source_create(DISPATCH_SOURCE_TYPE_DATA_OR,0,0,q);
        dispatch_source_set_event_handler(source,^{ atomic_fetch_add(&delivered,1); });
        dispatch_activate(source);
    }
    AudioDeviceIOProcID proc=NULL;
    if(mode==1||mode==3) au(obj);
    if(mode==2||mode==4) proc=start(obj);
    printf("ACTIVE\n"); fflush(stdout);
    CHECK(getchar()=='T');
    if(proc){
        OK(AudioDeviceStop(obj,proc));
        OK(AudioDeviceDestroyIOProcID(obj,proc));
    }
    if(unit) {
        OK(AudioOutputUnitStop(unit));
        OK(AudioUnitUninitialize(unit));
        OK(AudioComponentInstanceDispose(unit));
        for(unsigned i=0;i<channels;++i) free(sink->mBuffers[i].mData);
        free(sink);
    }
    if(source) dispatch_source_cancel(source);
    printf("END %u %u %u %u %u\n",calls,frames,errors,delivered,nonzero); fflush(stdout);
    CHECK(getchar()=='Q');
    return errors || nonzero;
} }
