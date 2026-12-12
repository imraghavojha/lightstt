import AppKit

/// Measure the full production clear, publish and re-read operations for simple
/// values. Include an identical control to see noise from system services.
@main
enum Costs {
    static func check(_ good: Bool, line: Int = #line) {
        guard good else {
            print("fault", line)
            fflush(stdout)
            exit(2)
        }
    }

    private struct Sample {
        let began: UInt64
        let cpu: Int64
        init() {
            var usage = rusage()
            check(getrusage(RUSAGE_SELF, &usage) == 0)
            let seconds = usage.ru_utime.tv_sec + usage.ru_stime.tv_sec
            cpu =
                Int64(seconds) * 1_000_000 + Int64(usage.ru_utime.tv_usec)
                + Int64(usage.ru_stime.tv_usec)
            began = DispatchTime.now().uptimeNanoseconds
        }
        func minus(_ old: Sample) -> [Int] {
            [Int(cpu - old.cpu), Int((began - old.began) / 1_000)]
        }
    }

    static func main() {
        let env = ProcessInfo.processInfo.environment
        check(env["GITHUB_ACTIONS"] == "true" && env["RUNNER_ENVIRONMENT"] == "github-hosted")
        let board = NSPasteboard.general
        let dataType = NSPasteboard.PasteboardType("test.lighttts.synthetic")
        let values = [
            "Short phrase.",
            "𐐷 漢字 한글 e\u{301} 👋🏻 한 パ　",
            String(repeating: "A complete sentence. ", count: 100),
            String(repeating: "\n abc ", count: 2048),
            "Binary",
            String(repeating: "0123456789🙂", count: 65536),
        ]
        for (test, text) in values.enumerated() {
            let type: NSPasteboard.PasteboardType = test == 4 ? dataType : .string
            let bytes = test == 4 ? Data([0, 1, 2, 0, 4, 0, 255]) : Data(text.utf8)
            for trial in -4..<(test == 5 ? 40 : 160) {
                for m in 0..<4 {
                    autoreleasepool {
                        let method = (trial + 4 + m) % 4
                        board.clearContents()
                        check(board.setString("placeholder", forType: .string))
                        let expected = board.changeCount
                        let start = Sample()
                        let item: NSPasteboardItem?
                        if method == 0 || method == 2 {
                            let saved = NSPasteboardItem()
                            check(saved.setData(bytes, forType: type))
                            item = saved
                        } else {
                            item = nil
                        }
                        check(board.changeCount == expected)
                        let clear =
                            method == 3
                            ? board.declareTypes([type], owner: nil) : board.clearContents()
                        check(board.changeCount == clear)
                        let prep = Sample()
                        if let item {
                            check(board.writeObjects([item]))
                        } else {
                            check(board.setData(bytes, forType: type))
                        }
                        let written = Sample()
                        let after = board.changeCount
                        let items = board.pasteboardItems ?? []
                        check(items.count == 1)
                        check(items.first!.data(forType: type) == bytes)
                        check(board.changeCount == after)
                        let end = Sample()
                        // Independently verify the public value, representations and byte count.
                        check(items[0].types == [type])
                        check(board.data(forType: type) == bytes)
                        if type == .string {
                            check(
                                board.string(forType: type)?.utf8.elementsEqual(text.utf8) == true)
                        }
                        let row =
                            prep.minus(start) + written.minus(prep) + end.minus(written)
                            + end.minus(start)
                        if trial >= 0 { print("cost", [test, trial, method] + row) }
                    }
                }
            }
        }
        board.clearContents()
    }
}
