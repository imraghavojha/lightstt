import Foundation
import SwiftParser
import SwiftSyntax

// A lexical regression guard on reviewed hot functions. Changes to the list
// need packet parity and CPU measurements. Run on the production tree,
// before adding any of the disposable packet observers.
private let calls: [String: Set<String>] = [
    "InputRender.push": ["append", "min", "max", "InputPlanes.copy"],
    "InputRender.pull": ["append", "AudioUnitRender"],
    "InputRender.append": [
        "packets.append", "block.append", "clock.observe", "stamp.mFlags.contains", "signal.or",
    ],
    "InputBlock.append": [
        "UnsafeMutableRawPointer", "AudioBuffer", "planes[channel].advanced", "Int", "render",
    ],
    "InputPlanes.copy": [
        "UnsafeMutableAudioBufferListPointer", "(1...DeviceInput.capacity).contains",
        "(1...2).contains",
        "first.copyMemory", "Int", "DSPSplitComplex", "first.assumingMemoryBound",
        "second.assumingMemoryBound", "vDSP_ctoz", "src.assumingMemoryBound", "vDSP_Length",
    ],
    "InputClock.observe": ["Double", "abs", "max"],
    "CapturePackets.append": [
        "writer.wait", "writer.signal", ".now", "quarantineIfNeeded", "empty.wait",
        "fail", "fill", "publish", "empty.signal",
    ],
    "CapturePackets.quarantineIfNeeded": ["timeoutNotice.wait", ".now", "empty.signal"],
    "CapturePackets.publish": ["ready.signal"],
    "CapturePackets.fail": [],
]

private func tokens(_ node: some SyntaxProtocol) -> String {
    node.tokens(viewMode: .sourceAccurate).map(\.text).joined()
}

private final class RenderBody: SyntaxVisitor {
    var found = Set<String>()
    var violations = Set<String>()

    // The raw packet observer is compiled only into a disposable audit binary.
    // Any alternate clause or compound condition must still be inspected.
    override func visit(_ node: IfConfigDeclSyntax) -> SyntaxVisitorContinueKind {
        guard node.clauses.count == 1, let condition = node.clauses.first?.condition,
            tokens(condition) == "LIGHTTTS_SOURCE_AUDIT"
        else { return .visitChildren }
        return .skipChildren
    }

    override func visit(_ call: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        let name = tokens(call.calledExpression)
        found.insert(name)
        if name.hasSuffix(".wait"), tokens(call.arguments) != "timeout:.now()" {
            violations.insert("blocking wait")
        }
        return .visitChildren
    }

    override func visit(_ node: ArrayExprSyntax) -> SyntaxVisitorContinueKind {
        violations.insert("array literal")
        return .skipChildren
    }

    override func visit(_ node: DictionaryExprSyntax) -> SyntaxVisitorContinueKind {
        violations.insert("dictionary literal")
        return .skipChildren
    }

    override func visit(_ node: StringLiteralExprSyntax) -> SyntaxVisitorContinueKind {
        violations.insert("string literal")
        return .skipChildren
    }
}

private let records: [String: Set<String>] = [
    "Entry": ["letms:UInt64", "letevent:Event", "letattempt:Attempt?"],
    "ExportEntry": ["letms:UInt64", "letevent:Event"],
    "Report": [
        "letschema=5", "letwrapped:Bool", "letversion:String", "letbuild:String",
        "letrevision:String?", "letevents:[ExportEntry]", "lettakes:[UInt8]",
    ],
]

private final class Boundaries: SyntaxVisitor {
    var checked = Set<String>()
    var violations = Set<String>()

    override func visit(_ fn: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        var container = fn.parent
        while let node = container {
            let owner =
                node.as(ClassDeclSyntax.self)?.name ?? node.as(StructDeclSyntax.self)?.name
                ?? node.as(EnumDeclSyntax.self)?.name
            if let owner {
                let key = owner.text + "." + fn.name.text
                guard let allowed = calls[key], let body = fn.body else { break }
                if !checked.insert(key).inserted { violations.insert("overload " + key) }
                let code = RenderBody(viewMode: .sourceAccurate)
                code.walk(body)
                for fault in code.violations.union(code.found.subtracting(allowed)) {
                    violations.insert(key + " " + fault)
                }
                break
            }
            container = node.parent
        }
        return .visitChildren
    }

    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        let name = node.name.text
        if let allowed = records[name] {
            let fields = node.memberBlock.members.map { tokens($0.decl) }
            if fields.count != allowed.count || Set(fields) != allowed {
                violations.insert("diagnostic fields " + name)
            }
            if !checked.insert(name).inserted { violations.insert("duplicate " + name) }
        }
        return .visitChildren
    }

    func check(_ sources: [String]) -> Set<String> {
        for source in sources {
            let file = Parser.parse(source: source)
            if file.hasError { violations.insert("syntax error") }
            walk(file)
        }
        for key in Set(calls.keys).union(records.keys).subtracting(checked) {
            violations.insert("missing " + key)
        }
        return violations
    }
}

private let base = "Sources/LightTTS"
private let native = base + "/Platform/macOS/Capture/"
private let sources = try [
    native + "HALInput.swift", native + "InputBlock.swift", native + "DeviceInput.swift",
    base + "Runtime/Capture/InputClock.swift",
    base + "Runtime/Capture/CapturePackets.swift", base + "Runtime/Support/Diagnostics.swift",
].map { try String(contentsOfFile: $0, encoding: .utf8) }

private func inspect(_ input: [String]) -> Set<String> {
    Boundaries(viewMode: .sourceAccurate).check(input)
}

private let issues = inspect(sources)
for problem in issues.sorted() { print("FAIL", problem) }
guard issues.isEmpty else { exit(1) }
print(
    "PASS reviewed calls in \(calls.count) input functions and \(records.count) closed diagnostic records"
)

for (before, after, reason) in [
    (
        "var publish = false",
        "#if LIGHTTTS_SOURCE_AUDIT\n#else\nTask { }\n#endif\nvar publish = false",
        "InputRender.append Task"
    ),
    (
        "var publish = false",
        "#if LIGHTTTS_SOURCE_AUDIT || !LIGHTTTS_SOURCE_AUDIT\nTask { }\n#endif\nvar publish = false",
        "InputRender.append Task"
    ),
    ("var publish = false", "Task { }; var publish = false", "InputRender.append Task"),
    (
        "var publish = false", "logger /* test */ .record(); var publish = false",
        "InputRender.append logger.record"
    ),
    (
        "var publish = false", "let test = [1]; var publish = false",
        "InputRender.append array literal"
    ),
    (
        "writer.wait(timeout: .now())", "writer.wait(timeout: .distantFuture)",
        "CapturePackets.append blocking wait"
    ),
    ("let schema = 5", "let schema = 5; let raw: String", "diagnostic fields Report"),
    ("let attempt: Attempt?", "let attempt: Attempt?; let raw: Data", "diagnostic fields Entry"),
] {
    let changed = sources.map { $0.replacingOccurrences(of: before, with: after) }
    guard inspect(changed) == [reason] else {
        print("FAIL missed fault or unexpected diagnostic for", reason, inspect(changed))
        exit(1)
    }
}
print("PASS rejected injected work on the render thread and additional diagnostic fields")
