"""Only emit aggregate counters, fixed classes and anonymous in-process groups."""

from pathlib import Path
import subprocess, re
from resources import report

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
        name = next((v for v in labels if v in source), "unknown")
        # Only an anonymous index and a fixed allow-list symbol. No raw
        # profiler text, pointer, application values, labels or class names.
        key = ids.setdefault(source, len(ids))
        groups[key] = [count, size, name]
    diff = []
    for key, (n, b, word) in groups.items():
        a, c, _ = previous.get(key, [0, 0, word])
        diff.append([key, n - a, b - c, word])
    report(
        "pages.heap",
        [*info, p.returncode, len(data), len(groups), sorted(diff, key=lambda x: -x[1])[:10]],
    )
    previous.clear()
    previous.update(groups)
    if info[0] in (13, 14, 0):
        result = subprocess.run(["/usr/bin/leaks", str(pid)], capture_output=True, timeout=20)
        found = re.findall(rb"(\d+) leaks? for (\d+) total leaked bytes", result.stdout)
        out = result.stdout.decode(errors="ignore")
        report("pages.classes", [*info, [[k, out.count(k)] for k in labels if out.count(k) > 0]])
        report(
            "pages.leaks",
            [*info, result.returncode, len(result.stdout), [list(map(int, pair)) for pair in found]],
        )
