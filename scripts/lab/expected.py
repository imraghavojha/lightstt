"""Obtain independent byte oracles only from pinned public models and local synthesis."""

import json, os, select, subprocess
from pathlib import Path
from fixtures import sound


def prepare(root, app):
    assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
    catalog = json.loads((root / "Sources/LightTTSCore/Resources/models.json").read_text())
    sound("short", "The quick brown fox jumps over the lazy dog.")
    audio = Path("short.pcm").resolve()
    expected = {}
    for engine_id in ("whisper-tiny.en", "parakeet-v3"):
        model = next(m for m in catalog if m["id"] == engine_id)
        assert model["engine"] in ("whisper", "parakeet")
        r, w = os.pipe()
        with os.fdopen(r, "rb") as responses:
            helper = subprocess.Popen(
                [str(app / "Helpers/LightTTSEngine")],
                env=dict(os.environ, LIGHTTTS_REPLY_FD=str(w)),
                pass_fds=(w,),
                stdin=subprocess.PIPE,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            os.close(w)
            try:
                for action, fields in [
                    ("warm", {"model": model}),
                    ("transcribe", {"audio": str(audio)}),
                ]:
                    helper.stdin.write(
                        json.dumps(dict(action=action, id=action, **fields)).encode() + b"\n"
                    )
                    helper.stdin.flush()
                    assert select.select([responses], [], [], 120)[0], "reference timeout"
                    result = json.loads(responses.readline())
                    assert result["id"] == action and not result.get("error")
                assert result.get("text", "").strip(), "empty reference"
                expected[engine_id] = result["text"]
            finally:
                helper.stdin.close()
                assert helper.wait(timeout=30) == 0
    out = Path("expected.json").resolve()
    out.write_text(json.dumps(expected))
    return audio, out, expected


if __name__ == "__main__":
    import sys

    prepare(Path(sys.argv[1]), Path("candidate.app/Contents").resolve())
