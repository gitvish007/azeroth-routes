"""Build and verify an installable World of Warcraft add-on archive."""
import re
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile

root = Path(__file__).resolve().parents[1]
addon = root / 'AzerothRoutes'
toc = addon / f'{addon.name}.toc'
lines = toc.read_text(encoding='utf-8').splitlines()
version = next(line.split(':', 1)[1].strip() for line in lines if line.startswith('## Version:'))
scripts = [addon / line.strip() for line in lines if line.strip() and not line.startswith('#')]

# Each generated floor has one bosses table, even when its encounter list is empty.
# Ship only the referenced textures, so obsolete floors cannot leak into the ZIP.
catalog = (addon / 'InteriorData.lua').read_text(encoding='utf-8')
interiors = []
map_id = None
for line in catalog.splitlines():
    instance = re.match(r'\s*\[(\d+)\]\s*=\s*\{\s*name\s*=', line)
    if instance:
        map_id = instance.group(1)
        floor = 0
    elif re.match(r'\s*bosses\s*=\s*\{', line):
        if map_id is None:
            raise RuntimeError('Interior floor is missing its instance ID')
        floor += 1
        interiors.append(addon / 'Interiors' / f'{map_id}-{floor}.tga')
floor_count = len(re.findall(r'^\s*\{\s*name\s*=', catalog, re.MULTILINE))
if not interiors or len(set(interiors)) != len(interiors) or len(interiors) != floor_count:
    raise RuntimeError('Interior map IDs and floor definitions must match one texture per floor')
files = [toc, *scripts, *sorted(addon.glob('*.tga')), *interiors, addon / 'README.txt']
# Keep the loot catalog outside the main TOC so the client can defer it.
loot = root / 'AzerothRoutes_Loot'
loot_toc = loot / f'{loot.name}.toc'
manifest = loot_toc.read_text(encoding='utf-8').splitlines()
if '## LoadOnDemand: 1' not in manifest or f'## Version: {version}' not in manifest:
    raise RuntimeError('Loot must use LoadOnDemand and match the main addon version')
files += [loot_toc] + [loot / line.strip() for line in manifest if line.strip() and not line.startswith('#')]
snapshot = '-snapshot' if version.endswith('-snapshot') else ''
if snapshot:
    version = version[:-len(snapshot)]
output = root / 'dist' / f'{addon.name}-v{version}-WoW-3.3.5a{snapshot}.zip'
output.parent.mkdir(exist_ok=True)
with TemporaryDirectory(dir=output.parent) as tmp:
    staged = Path(tmp) / output.name
    with ZipFile(staged, 'w', ZIP_DEFLATED) as archive:
        for path in files:
            archive.write(path, path.relative_to(root).as_posix())
    with ZipFile(staged) as archive:
        if archive.testzip() is not None:
            raise RuntimeError('Archive verification failed')
    staged.replace(output)
print(output)
