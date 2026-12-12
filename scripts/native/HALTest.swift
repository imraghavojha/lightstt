import AVFoundation
import AudioToolbox
import CoreAudio
import Darwin

// Pre-authorized input-only inspection on a disposable hosted VM. Never expose
// sample contents, object identifiers, device names or unique IDs.
struct DeviceError: Error {
    let step: Int
    let status: OSStatus
}
func checked(_ status: OSStatus, _ step: Int) throws {
    if status != noErr { throw DeviceError(step: step, status: status) }
}
func inputs() throws -> [AudioDeviceID] {
    var a = AudioObjectPropertyAddress(mSelector:kAudioHardwarePropertyDevices,mScope:kAudioObjectPropertyScopeGlobal,mElement:kAudioObjectPropertyElementMain)
    var n: UInt32 = 0
    try checked(AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &a,0,nil,&n),1)
    var ids = [AudioDeviceID](repeating:0,count:Int(n)/4)
    try checked(AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject),&a,0,nil,&n,&ids),2)
    return ids.filter { device in
        var property=AudioObjectPropertyAddress(mSelector:kAudioDevicePropertyStreams,mScope:kAudioDevicePropertyScopeInput,mElement:kAudioObjectPropertyElementMain)
        var len: UInt32=0
        return AudioObjectGetPropertyDataSize(device,&property,0,nil,&len)==noErr && len>0
    }
}
func systemDefault() throws -> AudioDeviceID {
    var a=AudioObjectPropertyAddress(mSelector:kAudioHardwarePropertyDefaultInputDevice,mScope:kAudioObjectPropertyScopeGlobal,mElement:kAudioObjectPropertyElementMain)
    var id: AudioDeviceID = 0
    var n: UInt32 = 4
    try checked(AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject),&a,0,nil,&n,&id),3)
    return id
}
final class Read {
    let unit: AudioUnit
    let pcm: AVAudioPCMBuffer
    let first = DispatchSemaphore(value:0)
    var frames: Int = 0
    var calls = 0
    var error: OSStatus = 0
    var start: UInt64 = 0
    init(_ unit:AudioUnit, _ buffer:AVAudioPCMBuffer) { self.unit=unit; pcm=buffer }
    func pull(_ flags: UnsafeMutablePointer<AudioUnitRenderActionFlags>, _ time: UnsafePointer<AudioTimeStamp>, _ bus: UInt32, _ count: UInt32) -> OSStatus {
        guard count <= pcm.frameCapacity else {
            error = -100001
            return kAudioUnitErr_TooManyFramesToProcess
        }
        pcm.frameLength = count
        let result = AudioUnitRender(unit,flags,time,bus,count,pcm.mutableAudioBufferList)
        if result != 0 { error = result; return result }
        if let buffers = pcm.floatChannelData, pcm.frameLength > 0, buffers[0][0].isFinite {
            frames += Int(pcm.frameLength)
            calls += 1
            if calls == 1 { start = DispatchTime.now().uptimeNanoseconds; first.signal() }
        }
        return 0
    }
}

func take(_ device:AudioDeviceID) throws -> [Int] {
    let start=DispatchTime.now().uptimeNanoseconds
    let scope = kAudioUnitScope_Global
    var description = AudioComponentDescription(componentType:kAudioUnitType_Output,componentSubType:kAudioUnitSubType_HALOutput,componentManufacturer:kAudioUnitManufacturer_Apple,componentFlags:0,componentFlagsMask:0)
    guard let part=AudioComponentFindNext(nil,&description) else { throw DeviceError(step:4,status:-1) }
    var component:AudioUnit?
    try checked(AudioComponentInstanceNew(part,&component),5)
    let unit=component!
    defer { AudioComponentInstanceDispose(unit) }
    var yes:UInt32=1
    var no:UInt32=0
    try checked(AudioUnitSetProperty(unit,kAudioOutputUnitProperty_EnableIO,kAudioUnitScope_Input,1,&yes,4),6)
    try checked(AudioUnitSetProperty(unit,kAudioOutputUnitProperty_EnableIO,kAudioUnitScope_Output,0,&no,4),7)
    var len:UInt32=4
    var actual:UInt32=1
    try checked(AudioUnitGetProperty(unit,kAudioOutputUnitProperty_EnableIO,kAudioUnitScope_Output,0,&actual,&len),8)
    guard actual == 0 else { throw DeviceError(step:9,status:-1) }
    var requested = device
    try checked(AudioUnitSetProperty(unit,kAudioOutputUnitProperty_CurrentDevice,scope,0,&requested,4),10)
    func verify() throws {
        var selected:AudioDeviceID=0
        var size: UInt32=4
        try checked(AudioUnitGetProperty(unit,kAudioOutputUnitProperty_CurrentDevice,scope,0,&selected,&size),11)
        if selected != device { throw DeviceError(step:12,status:-1) }
    }
    try verify()
    var asbd=AudioStreamBasicDescription()
    len = UInt32(MemoryLayout.size(ofValue:asbd))
    try checked(AudioUnitGetProperty(unit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,1,&asbd,&len),13)
    guard asbd.mSampleRate > 0, asbd.mChannelsPerFrame > 0, let format=AVAudioFormat(standardFormatWithSampleRate:asbd.mSampleRate,channels:asbd.mChannelsPerFrame) else { throw DeviceError(step:14,status:-1) }
    var client=format.streamDescription.pointee
    try checked(AudioUnitSetProperty(unit,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Output,1,&client,len),15)
    guard let pcm=AVAudioPCMBuffer(pcmFormat:format,frameCapacity:8192) else { throw DeviceError(step:16,status:-1) }
    let read=Read(unit,pcm)
    defer { withExtendedLifetime(read) {} }
    var callback=AURenderCallbackStruct(inputProc:{ raw, flags, stamp, bus, frames, _ in
        Unmanaged<Read>.fromOpaque(raw).takeUnretainedValue().pull(flags,stamp,bus,frames)
    },inputProcRefCon:Unmanaged.passUnretained(read).toOpaque())
    try checked(AudioUnitSetProperty(unit,kAudioOutputUnitProperty_SetInputCallback,scope,0,&callback,UInt32(MemoryLayout.size(ofValue:callback))),17)
    try checked(AudioUnitInitialize(unit),18)
    defer { AudioUnitUninitialize(unit) }
    try checked(AudioOutputUnitStart(unit),19)
    let running=DispatchTime.now().uptimeNanoseconds
    do {
        defer { AudioOutputUnitStop(unit) }
        try verify()
        _=read.first.wait(timeout:.now()+2)
        Thread.sleep(forTimeInterval:0.4)
        try verify()
    }
    guard read.calls>0, read.frames>0, read.error==0 else { throw DeviceError(step:20,status:read.error) }
    return [Int((running-start)/1000000),Int((read.start-start)/1000000),read.calls,read.frames]
}

@main enum Probe {
    static func main() throws {
        let env = ProcessInfo.processInfo.environment
        precondition(env["GITHUB_ACTIONS"]=="true" && env["RUNNER_ENVIRONMENT"]=="github-hosted" && env["VIRTUAL_RUNNER"]=="yes")
        precondition(AVCaptureDevice.authorizationStatus(for: .audio) == .authorized)
        let devices=try inputs()
        let initial=try systemDefault()
        precondition(devices.count>=2)
        var complete=0
        for i in 0..<12 {
            let index = i%2
            let mode=devices[index] == initial ? 1 : 0
            do {
                let results=try take(devices[index])
                print("LAB hal.opened",[i,index,mode]+results)
                complete += 1
            } catch let e as DeviceError {
                print("LAB hal.failure",[i,index,mode,e.step,Int(e.status)])
            }
            fflush(stdout)
            let current = try systemDefault()
            precondition(initial == current)
        }
        print("LAB hal.complete",complete)
        fflush(stdout)
        if complete != 12 { exit(1) }
    }
}
