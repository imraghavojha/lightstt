"""Only synthetic data. Output is limited to stage outcomes."""
from pathlib import Path
focus = Path('Sources/LightTTS/FocusTarget.swift')
s = focus.read_text()
s = s.replace('guard let before, element != nil else {','''guard let before, element != nil else {
            print("LAB paste.control", 10)''')
a=s.index('            guard let element, (try? requireSafeFocus())')
b=s.index('            Diagnostics.shared.record(.pasteObserved)',a)
s=s[:a]+'''            func trial() -> Int {
                guard let element, (try? requireSafeFocus()) != nil, frontmostPID() == pid else { return 11 }
                guard let after = AccessibilityReadback.snapshot(element) else { return 12 }
                var attempted = false
                var fetched = false
                let ok = before.observes(text, after: after) { range in
                    attempted = true
                    var segment = CFRange(location:range.location, length:range.length)
                    guard !IsSecureEventInputEnabled(), let param = AXValueCreate(.cfRange,&segment) else { return nil }
                    var content: CFTypeRef?
                    let status = AXUIElementCopyParameterizedAttributeValue(element,kAXStringForRangeParameterizedAttribute as CFString,param,&content)
                    if status != .success { return nil }
                    fetched = true
                    return content as? String
                }
                return ok ? 1 : (!attempted ? 13 : (!fetched ? 14 : 15))
            }
            let initial = trial()
            print("LAB paste.control", initial)
            if initial != 1 {
                Thread.sleep(forTimeInterval:0.2)
                print("LAB paste.late", trial())
                Thread.sleep(forTimeInterval:0.18)
                print("LAB paste.last", trial())
                Diagnostics.shared.record(.pasteUnconfirmed)
                return
            }
'''+s[b:]
focus.write_text(s)
