"""Only emit aggregate counters, fixed classes and anonymous in-process groups."""

from collections import Counter
import ctypes as c
from functools import lru_cache

# Resolve names only against framework classes in this separate Python
# observer. The app's object descriptions, values and addresses never leave.
c.CDLL("/System/Library/Frameworks/AppKit.framework/AppKit")
c.CDLL("/System/Library/Frameworks/SwiftUI.framework/SwiftUI")
objc = c.CDLL("/usr/lib/libobjc.A.dylib")
objc.objc_lookUpClass.argtypes = [c.c_char_p]
objc.objc_lookUpClass.restype = c.c_void_p
objc.class_getImageName.argtypes = [c.c_void_p]
objc.class_getImageName.restype = c.c_char_p


@lru_cache(maxsize=10000)
def category(source):
    word = source.split()[0]
    if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]{1,74}", word):
        cls = objc.objc_lookUpClass(word.encode())
        if cls:
            image = objc.class_getImageName(cls)
            if image and image.startswith(b"/System/Library/Frameworks/"):
                return word
    return next((v for v in labels if v in source), "unknown")


import subprocess, re
import json
import os


def report(label, row):
    print(
        "CENSUS" if os.environ.get("SOAK_HEAP") == "1" else "LAB",
        label,
        json.dumps(row, separators=(",", ":")),
        flush=True,
    )


words = """CFString CFDictionary CFArray CFData CFNumber NSCFString NSCFArray NSCFDictionary
NSConcreteValue NSString NSArray NSData NSMutableString NSDictionary __NSMallocBlock__ NSKeyValueObservation
NSObject NSMenuItem NSMenu NSWindow NSView NSButton NSCell NSTrackingArea NSImage NSColor
NSAccessibilityElement NSToolTipManager NSClipView NSAttributedString NSFont NSApplication
CALayer CGColor CGPath NSNotificationCenter NSObservation NSKeyValueObserverInfo NSKVONotifying
SwiftUI AttributeGraph Swift Combine AppKit Foundation QuartzCore CoreGraphics SwiftUICore CoreFoundation
LightTTS Malloc malloc Small Tiny MALLOC_TINY MALLOC_SMALL MALLOC_NANO CFBasicHash
__NSCFType __NSCFString __NSDictionaryM __NSDictionaryI __NSArrayI __NSArrayM NSKeyValueObservance
NSValue NSKeyValueProperty NSAccessibilityObject NSObjectAccessibilityAccessibilitySuperclass
SwiftObject NSWeakPointerArray NSConcreteMapTable NSConcreteHashTable NSConcretePointerArray
Tracking Area Cursor Notification Observer Observe UserDefaults Attribute ViewElement Modifier
Style Color Font Named Dynamic Appearance Provider Environment Effect Gesture Animation Help Focus
Scroll Menu Target Command Event Hint Accessibility AX Icon Shape Tween Section Cell Block Selector
NSAutoresizingMaskLayoutConstraint NSStackView __NSCFData CFRunLoopSource NSXPCConnection""".split()
labels = sorted(words, key=len, reverse=True)
ids, previous = {}, {}


def scan(pid, info):
    p = subprocess.run(["/usr/bin/heap", str(pid)], capture_output=True, timeout=25)
    data = p.stdout.decode(errors="ignore")
    if not previous:
        # Probe the installed format without exposing any paths or object values.
        numbers = {}
        for line in data.splitlines():
            if not line.strip()[:1].isdigit():
                continue
            first = [int(bool(re.fullmatch(r"[0-9.,]+", k))) for k in line.split()[:6]]
            shape = "".join(map(str, first))
            numbers[shape] = numbers.get(shape, 0) + 1
        report("pages.parser", [len(p.stderr), numbers])
    groups = {}
    for line in data.splitlines():
        match = re.match(r"^\s*([\d,]+)\s+([\d,]+)\s+([\d,.]+)\s+(.+)$", line)
        if not match:
            continue
        count, size = [int(x.replace(",", "")) for x in match.groups()[:2]]
        source = match[4].strip()
        if not source or len(source) > 600 or count < 4:
            continue
        name = category(source)
        # Only an anonymous index and a fixed allow-list symbol. No raw
        # profiler text, pointer, application values, labels or app class names.
        key = ids.setdefault(source, len(ids))
        groups[key] = [count, size, name]
    diff = []
    for key, (n, b, word) in groups.items():
        a, c, _ = previous.get(key, [0, 0, word])
        diff.append([key, n - a, b - c, word])
    assert p.returncode == 0 and len(groups) > 90
    for key, (n, b, word) in previous.items():
        if key not in groups:
            diff.append([key, -n, -b, word])
    report(
        "pages.total",
        [*info, sum(n for n, b, w in groups.values()), sum(b for n, b, w in groups.values())],
    )
    report("pages.sizes", [*info, sorted(diff, key=lambda x: -abs(x[2]))[:18]])
    report(
        "pages.heap",
        [*info, p.returncode, len(data), len(groups), sorted(diff, key=lambda x: -x[1])[:24]],
    )
    previous.clear()
    previous.update(groups)
    if (
        info[0] in (13, 14, 0)
        or info[1] in (100, 700, 1100, 1500)
        or (len(info) == 2 and 3 <= info[0] <= 10 and info[1] in (0, 1000))
    ):
        result = subprocess.run(["/usr/bin/leaks", str(pid)], capture_output=True, timeout=20)
        found = re.findall(rb"(\d+) leaks? for (\d+) total leaked bytes", result.stdout)
        out = result.stdout.decode(errors="ignore")
        report("pages.classes", [*info, [[k, out.count(k)] for k in labels if out.count(k) > 0]])
        report(
            "pages.leaks",
            [
                *info,
                result.returncode,
                len(result.stdout),
                [list(map(int, pair)) for pair in found],
            ],
        )
    observed = Counter()
    for n, _, word in groups.values():
        observed[word] += n
    return observed
