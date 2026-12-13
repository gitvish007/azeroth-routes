"""Build and verify an installable World of Warcraft add-on archive."""
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile

root = Path(__file__).resolve().parents[1]
addon = root / 'KalimdorRoute'
toc = addon / 'KalimdorRoute.toc'
lines = toc.read_text(encoding='utf-8').splitlines()
version = next(line.split(':', 1)[1].strip() for line in lines if line.startswith('## Version:'))
scripts = [addon / line.strip() for line in lines if line.strip() and not line.startswith('#')]
files = [toc, *scripts, *sorted(addon.glob('*.tga')), addon / 'README.txt']
output = root / 'dist' / f'AzerothRoutes-v{version}-WoW-3.3.5a.zip'
output.parent.mkdir(exist_ok=True)
with TemporaryDirectory(dir=output.parent) as tmp:
    staged = Path(tmp) / output.name
    with ZipFile(staged, 'w', ZIP_DEFLATED) as archive:
        for path in files:
            archive.write(path, f'{addon.name}/{path.name}')
    with ZipFile(staged) as archive:
        if archive.testzip() is not None:
            raise RuntimeError('Archive verification failed')
    staged.replace(output)
print(output)
