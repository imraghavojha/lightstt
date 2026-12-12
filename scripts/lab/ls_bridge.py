"""Hosted-only Launch Services comparison. PIDs and logs stay in the temp tree."""

import json, os, subprocess, time
from pathlib import Path


class Launched:
    def __init__(self, name, folder, env):
        assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
        self.folder = folder
        self.name = name
        with (folder / "config").open("x") as f:
            json.dump({k: v for k, v in env.items() if k.startswith(("LIGHTTTS_", "LAB_"))}, f)
        os.mkfifo(folder / "input", 0o600)
        self.stdin = os.fdopen(os.open(folder / "input", os.O_RDWR), "wb", buffering=0)
        self.job = subprocess.Popen(
            [
                "/usr/bin/open",
                "-n",
                "-g",
                "-W",
                str(Path.cwd() / f"{name}.app"),
                "--args",
                "--launch-probe",
                str(folder),
                "-modelIdleTimeoutSeconds",
                "300",
                "-soundEffects",
                "Off",
                "-recordingSound",
                "None",
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        deadline = time.monotonic() + 30
        while not (folder / "pid").exists():
            assert time.monotonic() < deadline and self.job.poll() is None, "no app identity"
            time.sleep(0.005)
        self.pid, arm = json.loads((folder / "pid").read_bytes())
        assert self.pid > 1 and arm == int(name == "candidate"), "unexpected allocator at startup"
        os.kill(self.pid, 0)

    def poll(self):
        return self.job.poll()

    def wait(self, timeout):
        status = self.job.wait(timeout)
        assert (self.folder / "closed").read_bytes() == bytes([1])
        deadline = time.monotonic() + 10
        while True:
            try:
                os.kill(self.pid, 0)
            except ProcessLookupError:
                return status
            assert time.monotonic() < deadline, "orphaned host"
            time.sleep(0.005)

    def kill(self):
        self.job.kill()
