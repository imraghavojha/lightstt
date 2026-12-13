"""Drop one successful AX response at Stop in a disposable publisher."""

from pathlib import Path
import sys


def install(source, mode):
    key = {"element": "kAXFocusedUIElementAttribute", "role": "kAXRoleAttribute"}[mode]
    mark = "        let secure = IsSecureEventInputEnabled()"
    assert source.count(mark) == 1
    source = source.replace(
        mark,
        """        // capture is synchronous and may run on a different thread for each take.
        Thread.current.threadDictionary["editor.drop"] = true
        defer { Thread.current.threadDictionary.removeObject(forKey: "editor.drop") }
"""
        + mark,
    )
    site = "            let value = fields[index] as CFTypeRef"
    assert source.count(site) == 1
    return source.replace(
        site,
        """            let value: CFTypeRef
            if key == """
        + key
        + """, Thread.current.threadDictionary["editor.drop"] != nil {
                Thread.current.threadDictionary.removeObject(forKey: "editor.drop")
                let answer = fields[index] as CFTypeRef
                precondition(CFGetTypeID(answer) == """
        + ("AXUIElementGetTypeID()" if mode == "element" else "CFStringGetTypeID()")
        + """)
                var absent = AXError.noValue
                value = AXValueCreate(.axError, &absent)!
                fputs("FAULT injected\\n", stderr)
            } else {
                value = fields[index] as CFTypeRef
            }""",
    )


if __name__ == "__main__":
    src, out = map(Path, sys.argv[1:3])
    assert __debug__ and not out.resolve().is_relative_to(Path("Sources").resolve())
    out.write_text(install(src.read_text(), sys.argv[3]))
