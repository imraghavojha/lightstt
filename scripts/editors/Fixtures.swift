import Foundation

enum EditorInput {
    static let original = "start OLD end"
    static let values = [
        "Short text.",
        "e\u{301} 𝄞 🧑‍💻 🪿",
        String(repeating: "a中🙂", count: 840),
        "First.\nSecond!\n三",
    ]

    static func payload(_ code: Int) -> String { values[code % 4] }
    static func verify(_ passed: Bool, _ line: Int = #line) {
        if !passed {
            reply("FAULT", [line])
            exit(4)
        }
    }
    static func reply(_ event: String, _ values: [Int]) {
        print(event, values.map(String.init).joined(separator: " "))
        fflush(stdout)
    }
}
