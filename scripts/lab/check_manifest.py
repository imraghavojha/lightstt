"""Verify a comparison's dependencies before reusing a SwiftPM build."""

from pathlib import Path
import subprocess
import sys

BASE = "6090f82c45e584e778ac696627fb43e2e1238eeb"


def read(ref, name):
    return subprocess.check_output(["git", "show", f"{ref}:{name}"])


def validate(original, tested):
    # Only the local native listener owner may differ. External packages,
    # inference targets, product declarations and compiler flags must match.
    native = original.replace(
        b'    .target(name: "LightTTSRuntime",',
        b'    .target(name: "LightTTSHAL"),\n    .target(name: "LightTTSRuntime",',
    ).replace(
        b'["LightTTSCore", "LightTTSRuntime"], resources',
        b'["LightTTSCore", "LightTTSRuntime", "LightTTSHAL"], resources',
    )
    if native.count(b'"LightTTSHAL"') != 2 or tested not in (original, native):
        raise ValueError("uncontrolled package change")


def check(ref, checkout):
    manifest = read(ref, "Package.swift")
    original = read(BASE, "Package.swift")
    validate(original, manifest)
    lock = read(BASE, "Package.resolved")
    if read(ref, "Package.resolved") != lock or (checkout / "Package.resolved").read_bytes() != lock:
        raise ValueError("different dependency lock")
    if (checkout / "Package.swift").read_bytes() != manifest:
        raise ValueError("wrong manifest staged")


def exercise():
    # The model port intentionally changed the FluidAudio pin. Check today's
    # tree against its exact dependency baseline. check() still rejects reuse
    # of build products across different lock files in paired measurements.
    old = b"6b516c3dbf6275cff692ea38bed2bd5764ea74cd"
    current = b"a4a2679591e9c9c2fa73c417f60c5cdc1930bdfb"
    original = read(BASE, "Package.swift").replace(old, current)
    if Path("Package.resolved").read_bytes() != read(BASE, "Package.resolved").replace(old, current):
        raise ValueError("unexpected dependency lock")
    tested = Path("Package.swift").read_bytes()
    for candidate in (original, tested):
        validate(original, candidate)
    for candidate in (
        tested.replace(b"LightTTSHAL", b"AnotherHAL"),
        tested.replace(b"FluidAudio", b"OtherAudio"),
        tested.replace(b"LightTTSInference", b"SomethingElse"),
        tested + b"\n",
    ):
        try:
            validate(original, candidate)
        except ValueError:
            continue
        raise AssertionError("unexpected manifest accepted")
    print("PASS paired manifests and four rejected package mutations")


if __name__ == "__main__":
    if sys.argv[1:] == ["--test"]:
        exercise()
    else:
        check(sys.argv[1], Path(sys.argv[2]))
