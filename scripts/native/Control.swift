import AppKit

#if HOSTING
    import SwiftUI
#endif

@_silgen_name("run_control")
func accessory(_ factory: (@convention(c) () -> UnsafeMutableRawPointer)?) -> Int32

#if HOSTING
    let result = accessory {
        let label = Text("Recording").font(.system(size: 13, weight: .medium))
            .foregroundStyle(.white).frame(width: 400, height: 160).background(.black)
        return Unmanaged.passRetained(NSHostingView(rootView: label)).toOpaque()
    }
#else
    let result = accessory(nil)
#endif
exit(result)
