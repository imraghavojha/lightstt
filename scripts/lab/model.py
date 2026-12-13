"""Install exactly the catalog v3 components into an empty disposable runner."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import hashlib
import os
import subprocess
import tempfile

revision = '7dd20fe6b1797d35f5e3307e8b1732d9a178edfe'
base = 'https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v3-coreml/resolve/' + revision
model = Path.home() / 'Library/Application Support/LightTTS/Models/parakeet-tdt-0.6b-v3'
manifest = Path(__file__).with_name('parakeet-v3.sha256')


def digest(path):
    sha = hashlib.sha256()
    with path.open('rb') as file:
        for chunk in iter(lambda: file.read(1024 * 1024), b''):
            sha.update(chunk)
    return sha.hexdigest()


def verify(directory, download):
    def component(line):
        expected, name = line.split()
        path = directory / name
        if download:
            path.parent.mkdir(parents=True, exist_ok=True)
            subprocess.run(['curl', '--proto', '=https', '--retry', '4', '--max-time', '360',
                            '--fail', '--silent', '--location', f'{base}/{name}', '-o', path], check=True)
        if digest(path) != expected:
            raise ValueError('Parakeet v3 integrity error in ' + name)
        return path.stat().st_size
    files = manifest.read_text().splitlines()
    with ThreadPoolExecutor(4) as workers:
        size = sum(workers.map(component, files))
    if len(files) != 21 or size != 483105645:
        raise ValueError('incomplete v3 manifest')
    print(f'Verified catalog Parakeet V3, {len(files)} files, {size} bytes, {revision}')


if __name__ == '__main__':
    if os.getenv('GITHUB_ACTIONS') != 'true' or os.getenv('RUNNER_ENVIRONMENT') != 'github-hosted':
        raise SystemExit('For disposable GitHub-hosted runners only')
    if not model.exists():
        model.parent.mkdir(exist_ok=True, parents=True)
        with tempfile.TemporaryDirectory(dir=model.parent) as directory:
            stage = Path(directory) / 'complete'
            verify(stage, True)
            stage.rename(model)
    else:
        verify(model, False)
