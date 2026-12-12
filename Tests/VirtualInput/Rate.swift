// Added to Profile.swift only in the forced-notification-delay build.
@MainActor extension Profile {
    static func rateTest(_ app: AppController) async {
        guard let id = direct(key) else { exit(15) }
        let witness = SignalWitness.shared
        let board = NSPasteboard.general.changeCount
        let baseline = app.history.count
        var missed = 0
        let mode = ProcessInfo.processInfo.environment["RATE_MODE"] == "direct" ? 1 : 0
        func matches(_ rate: Double) -> Bool {
            guard direct(key) == id else { return false }
            var address = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyNominalSampleRate,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain)
            var value: Double = 0
            var size: UInt32 = 8
            guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr,
                size == 8, value == rate
            else { return false }
            address.mScope = kAudioDevicePropertyScopeInput
            address.mSelector = kAudioDevicePropertyStreamFormat
            var format = AudioStreamBasicDescription()
            size = UInt32(MemoryLayout.size(ofValue: format))
            return AudioObjectGetPropertyData(id, &address, 0, nil, &size, &format) == noErr
                && format.mSampleRate == rate && format.mChannelsPerFrame == 2
        }
        func begin() async {
            await SignalExercise.wait { matches(44100) }
            witness.arm(3)
            app.start()
            await SignalExercise.wait { app.observedSignal == .receiving || app.state == "error" }
            check(app.state == "recording" && app.observedDevice == id && witness.device == id)
            try! await Task.sleep(nanoseconds: 950_000_000)
        }
        check(InputSelection.current == key && matches(44100))
        for i in 0..<4 {
            await begin()
            let t = ProcessInfo.processInfo.systemUptime
            change("fast")
            await SignalExercise.wait { matches(48000) }
            let delay = Int((ProcessInfo.processInfo.systemUptime - t) * 1000)
            let sealedByUser = app.state == "recording"
            app.stop()
            await SignalExercise.wait { app.state == "error" && !witness.measurements.isEmpty }
            check(app.history.count == baseline + i + 1)
            let item = app.history[0]
            check(item.text.isEmpty && app.observedDevice == nil && app.observedSignal == nil)
            let interrupted = item.mode == "Interrupted recording"
            if !interrupted { missed += 1 }
            await SignalExercise.wait { app.historyAudioURL(item) != nil }
            let audio = try! AudioFileReader.read(app.historyAudioURL(item)!)
            check(
                audio.count > 12000
                    && audio.withUnsafeBufferPointer { Data(buffer: $0) } == witness.captured)
            record(
                "ratecut", [mode, i, delay, sealedByUser ? 1 : 0, interrupted ? 1 : 0, audio.count])
            app.cancel()
            change("restore")
            await begin()
            app.cancel()
            await SignalExercise.wait { !witness.measurements.isEmpty }
            check(witness.measurements[8] == 1 && app.state == "idle")
            check(InputSelection.current == key && app.history.count == baseline + i + 1)
            check(NSPasteboard.general.changeCount == board)
        }
        record("rate", [mode, 4, missed])
        check(missed == 0)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
