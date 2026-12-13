"""Record availability flags for one synthetic field. Never export the attributes themselves."""

from pathlib import Path
import sys

assert __debug__
s = Path("Sources/LightTTS/FocusTarget.swift").read_text()
key = "        let (role, subrole) = roles(element, atStop: true)"
assert s.count(key) == 1
s = s.replace(
    key,
    key
    + """
        EditorInput.reply("READ", [
            element == nil ? 0 : 1, window == nil ? 0 : 1,
            role == nil ? 0 : (role == "AXTextArea" ? 1 : 2),
            subrole == nil ? 0 : 1, secure ? 1 : 0
        ])""",
)
key = """                return nil
                }
                return attribute(element, key)"""
assert s.count(key) == 1
s = s.replace(
    key,
    """                EditorInput.reply("ABSENT", [index,
                        a == kAXFocusedUIElementAttribute ? 1 : 2,
                        error == .noValue ? 0 : 1])
                    return nil
                }
                return attribute(element, key)""",
)
key = "        let (element, window) = focus(app, atStop: true)"
assert s.count(key) == 1
s = s.replace(
    key,
    """        let (element, window) = focus(app, atStop: true)
        if element == nil {
            let fallback = Self.attribute(app, kAXFocusedUIElementAttribute)
            EditorInput.reply("SINGLE", [fallback == nil ? 0 : 1])
        }""",
)
Path(sys.argv[1]).write_text(s)
