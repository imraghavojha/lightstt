import AppKit
import AVFoundation
import CoreAudio
import LightTTSRuntime

@MainActor
enum PickerExercise {
    static func emit(_ phase: Int, _ index: Int, _ flag: Int = 0) {
        print("LAB picker.prompt", [phase, index, flag])
        fflush(stdout)
    }
    static func check(_ condition: Bool, line: Int = #line) {
        if !condition {
            emit(9, line)
            exit(25)
        }
    }
    static func wait(line: Int = #line, _ condition: () -> Bool) async {
        for _ in 0..<300 {
            if condition() { return }
            try! await Task.sleep(nanoseconds: 20_000_000)
        }
        check(false, line: line)
    }
    static func ready() async {
        let ack = await Task.detached { FileHandle.standardInput.readData(ofLength: 1) }.value
        check(ack == Data([65]))
    }
    static func run(_ controller: AppController, menu: MenuBarController) async {
        let env = ProcessInfo.processInfo.environment
        check(env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["VIRTUAL_RUNNER"] == "yes")
        check(
            env["LIGHTTTS_TEST_AUDIO"] == nil && env["LIGHTTTS_TEST_WAV"] == nil
                && env["LIGHTTTS_TEST_MODEL"] == "uninstalled")
        check(AVCaptureDevice.authorizationStatus(for: .audio) == .authorized)
        let prefs = UserDefaults.standard
        check(
            prefs.string(forKey: "soundEffects") == "Off"
                && prefs.string(forKey: "recordingSound") == "None")
        check(!prefs.bool(forKey: "increaseMicVolume"))
        let clipboard = NSPasteboard.general.changeCount
        let items = controller.history.count
        #if PICKER_SIGNALS
            let signals = [0, 4, 1, 3, 2, 1, 4, 0, 3, 0, 2, 4]
            let identifiers = (0..<5).map { "org.lighttts.ci.signal." + String($0) }
            await wait {
                let devices = InputCatalogue.shared.choices(for: "").map(\.id)
                return devices.count == 8 && identifiers.allSatisfy { devices.contains($0) }
            }
        #else
            await wait { InputCatalogue.shared.choices(for: "").count >= 3 }
        #endif
        let choices = InputCatalogue.shared.choices(for: "")
        check(
            choices[0].id.isEmpty && choices[1].id == InputDevice.systemDefault?.id
                && !choices[2].id.isEmpty)
        check(InputSelection.current == "")
        emit(0, 1)
        menu.openSettingsWindow()
        await wait { NSApp.keyWindow?.isVisible == true && NSApp.isActive }
        func assertCheck(_ index: Int) {
            let native = menu.pickerItems()
            let actual = native.items.compactMap { $0.representedObject as? String }
            check(actual == choices.map(\.id))
            let checked = native.items.filter { $0.state == .on }
            check(
                checked.count == 1 && checked[0].representedObject as? String == choices[index].id)
            check(InputSelection.current == choices[index].id)
        }
        emit(0, 2)
        let center = NotificationCenter.default
        let marks: [Notification.Name] = [
            NSMenu.didBeginTrackingNotification, NSMenu.didEndTrackingNotification,
            NSWindow.didResignKeyNotification, NSWindow.didBecomeKeyNotification,
            NSApplication.didResignActiveNotification, NSApplication.didBecomeActiveNotification,
        ]
        var watches = [NSObjectProtocol]()
        for (i, name) in marks.enumerated() {
            watches.append(
                center.addObserver(forName: name, object: nil, queue: .main) { _ in
                    MainActor.assumeIsolated {
                        print(
                            "LAB picker.mark",
                            [i, NSApp.isActive ? 1 : 0, NSApp.keyWindow != nil ? 1 : 0])
                        fflush(stdout)
                    }
                })
        }
        defer { for watch in watches { center.removeObserver(watch) } }
        var previous = 0
        #if PICKER_SIGNALS
            let routeIndices = identifiers.map { uid in choices.firstIndex { $0.id == uid }! }
            let selections = signals.map { routeIndices[$0] }
        #else
            let selections = [1, 2, 0, 2, 1, 0, 1, 0, 2, 0, 2, 1]
        #endif
        for (round, selection) in selections.enumerated() {
            await wait { NSApp.isActive && NSApp.keyWindow?.isVisible == true }
            assertCheck(previous)
            emit(1, selection, previous)
            await ready()
            await wait { InputSelection.current == choices[selection].id }
            assertCheck(selection)
            guard
                let route = AudioSettings.device(
                    for: choices[selection].id, scope: kAudioDevicePropertyScopeInput)
            else { exit(5) }
            #if PICKER_SIGNALS
                let source = signals[round]
                SignalWitness.shared.arm(source)
                let silence = source == 4
                let next = routeIndices[(source + 2) % 5]
            #else
                let silence = true
                let next = (selection + 1) % 3
            #endif
            let expected: InputHealth.Signal = silence ? .silent : .receiving
            controller.start()
            await wait { controller.activeSignal == expected || controller.state == "error" }
            check(controller.state == "recording" && controller.recordingPanelVisible)
            check(controller.activeDevice == route && controller.activeSignal == expected)
            let headline = silence ? "Silent samples" : "Receiving audio"
            check(controller.inputStatus?.contains(headline) == true)
            #if PICKER_SIGNALS
                check(SignalWitness.shared.device == route)
                check(InputDevice.uid(of: route) == identifiers[source])
            #endif
            emit(2, selection, silence ? 0 : 1)
            await ready()
            let live = menu.pickerItems()
            guard
                let i = live.items.firstIndex(where: {
                    $0.representedObject as? String == choices[next].id
                })
            else { exit(6) }
            live.performActionForItem(at: i)
            assertCheck(next)
            check(controller.activeDevice == route && controller.activeSignal == expected)
            emit(3, next, selection)
            await ready()
            check(controller.activeDevice == route && controller.activeSignal == expected)
            #if PICKER_SIGNALS
                // Allow time for at least three independent frequency windows.
                try! await Task.sleep(nanoseconds: 900_000_000)
                check(controller.activeDevice == route && controller.activeSignal == expected)
            #endif
            controller.cancel()
            await wait {
                controller.activeDevice == nil && controller.state == "idle"
                    && !controller.recordingPanelVisible
            }
            #if PICKER_SIGNALS
                await wait { !SignalWitness.shared.measurements.isEmpty }
                let evidence = SignalWitness.shared.measurements
                print("LAB picker.samples", evidence)
                fflush(stdout)
                check(
                    evidence.count == 10 && evidence[0] == source && evidence[8] == 1
                        && evidence[9] == 0)
            #endif
            previous = next
        }
        check(controller.history.count == items && NSPasteboard.general.changeCount == clipboard)
        InputSelection.current = ""
        assertCheck(0)
        emit(4, 12)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
