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

if __name__ == '__main__':
    assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
    for name in ("twin", "candidate"):
        for ls in (True, False):
            env = dict(os.environ)
            assert "MallocSpaceEfficient" not in env
            path = Path.cwd() / f"{name}.app"
            output = Path.cwd() / f"{name}-{ls}.readback"
            if ls:
                cmd = ["/usr/bin/open", "-n", "-g", "-W", str(path), "--args"]
            else:
                cmd = [str(path / "Contents/MacOS/LightTTS")]
                if name == "candidate":
                    env["MallocSpaceEfficient"] = "1"
            subprocess.run(
                cmd + ["--trust-probe", str(output)], check=True,
                env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=20
            )
            readback = json.loads(output.read_bytes())
            assert all(type(x) is bool for x in readback)
            print("LAB startup.trust", json.dumps([name, int(ls), *map(int,readback)]), flush=True)
            assert readback[2] == (name == "candidate") and readback[3]
