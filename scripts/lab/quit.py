"""A deadlock in the driver must be distinguished from an app waiting for work to drain."""
import os
import subprocess
import sys

assert os.getenv('RUNNER_ENVIRONMENT') == 'github-hosted'
failed = []
for method in ('dispatch', 'loop', 'event'):
    with subprocess.Popen([sys.argv[1], method], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as child:
        try:
            out = child.communicate(timeout=6)[0]
        except subprocess.TimeoutExpired:
            child.kill()
            out = child.communicate()[0]
        stages = out.decode().splitlines()
        print('AppKit', method, 'exit', child.returncode, stages, flush=True)
        if child.returncode or 'reply' not in stages:
            failed.append(method)
assert not failed, f'termination did not complete for {failed}'
