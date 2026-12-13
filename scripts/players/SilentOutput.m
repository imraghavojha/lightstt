// Disposable VirtualMac only. The generator contains no audio source.
// No device settings, volume, default selections or permissions are changed.
#import <CoreAudio/CoreAudio.h>
#import <Foundation/Foundation.h>
#import <stdatomic.h>
#import <sys/sysctl.h>
#import <unistd.h>

#define CHECK(condition) do { if (!(condition)) { printf("FAULT %d\n",__LINE__);fflush(stdout);exit(4); } } while (0)
static _Atomic unsigned callbacks, faults;
static AudioDeviceID output;

static UInt32 streams(AudioDeviceID device,AudioObjectPropertyScope scope) {
    AudioObjectPropertyAddress addr={kAudioDevicePropertyStreams,scope,kAudioObjectPropertyElementMain};
    UInt32 size=0;
    CHECK(AudioObjectGetPropertyDataSize(device,&addr,0,NULL,&size)==noErr);
    return size/sizeof(AudioStreamID);
}
static UInt32 number(AudioDeviceID device,AudioObjectPropertySelector selector) {
    AudioObjectPropertyAddress addr={selector,kAudioObjectPropertyScopeGlobal,kAudioObjectPropertyElementMain};
    UInt32 value=0,size=4;
    CHECK(AudioObjectGetPropertyData(device,&addr,0,NULL,&size,&value)==noErr && size==4);
    return value;
}
static BOOL virtualLabel(AudioObjectPropertySelector selector) {
    AudioObjectPropertyAddress addr={selector,kAudioObjectPropertyScopeGlobal,kAudioObjectPropertyElementMain};
    CFStringRef result=NULL;
    UInt32 size=sizeof(result);
    if(AudioObjectGetPropertyData(output,&addr,0,NULL,&size,&result)!=noErr || !result)return NO;
    NSString *label=CFBridgingRelease(result);
    return [label rangeOfString:@"virt" options:NSCaseInsensitiveSearch].location!=NSNotFound;
}

static OSStatus silence(AudioDeviceID device,const AudioTimeStamp *now,const AudioBufferList *unused,
                        const AudioTimeStamp *inputTime,AudioBufferList *sink,
                        const AudioTimeStamp *outputTime,void *context) {
    if(device!=output || !sink || sink->mNumberBuffers==0){atomic_fetch_add(&faults,1);return noErr;}
    for(UInt32 i=0;i<sink->mNumberBuffers;i++){
        AudioBuffer buf=sink->mBuffers[i];
        if(!buf.mData || !buf.mDataByteSize){atomic_fetch_add(&faults,1);continue;}
        memset(buf.mData,0,buf.mDataByteSize);
    }
    atomic_fetch_add(&callbacks,1);
    return noErr;
}

int main(void) { @autoreleasepool {
    CHECK(getenv("GITHUB_ACTIONS") && !strcmp(getenv("GITHUB_ACTIONS"),"true"));
    CHECK(getenv("RUNNER_ENVIRONMENT") && !strcmp(getenv("RUNNER_ENVIRONMENT"),"github-hosted"));
    char model[256]={0}; size_t bytes=sizeof(model);
    CHECK(sysctlbyname("hw.model",model,&bytes,NULL,0)==0 && !strncmp(model,"VirtualMac",10));
    output=number(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice);
    CHECK(output!=0);
    UInt32 in=streams(output,kAudioDevicePropertyScopeInput),out=streams(output,kAudioDevicePropertyScopeOutput);
    UInt32 type=number(output,kAudioDevicePropertyTransportType);
    BOOL isVM=virtualLabel(kAudioObjectPropertyName) || virtualLabel(kAudioDevicePropertyDeviceUID) || virtualLabel(kAudioObjectPropertyModelName);
    printf("ROUTE %u %u %d %d %d\n",in,out,type==kAudioDeviceTransportTypeBuiltIn,type==kAudioDeviceTransportTypeVirtual,isVM);fflush(stdout);
    CHECK(in==0 && out==1);
    CHECK((isVM && type==kAudioDeviceTransportTypeBuiltIn) || type==kAudioDeviceTransportTypeVirtual);
    AudioDeviceIOProcID callback=NULL;
    CHECK(AudioDeviceCreateIOProcID(output,&silence,NULL,&callback)==noErr && callback);
    puts("READY");fflush(stdout);
    for(;;){
        int key=getchar();
        if(key=='Q')break;
        CHECK(key=='S');
        callbacks=0;
        CHECK(AudioDeviceStart(output,callback)==noErr);
        for(int i=0;i<100 && callbacks<4;i++)usleep(10000);
        CHECK(callbacks>=4 && !faults);
        CHECK(number(output,kAudioDevicePropertyDeviceIsRunningSomewhere));
        puts("RUNNING");fflush(stdout);
        CHECK(getchar()=='T');
        CHECK(AudioDeviceStop(output,callback)==noErr && !faults);
        printf("STOPPED %u\n",callbacks);fflush(stdout);
    }
    CHECK(AudioDeviceDestroyIOProcID(output,callback)==noErr);
    return 0;
}}
