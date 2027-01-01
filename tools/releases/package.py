"""Build an installable archive. Use tools/releases/build.py to also run the Lua suites."""
import re
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[2]
NAME = 'AzerothRoutes'
VERSION = re.compile(r'[0-9]+\.[0-9]+(?:\.[0-9]+)?(?:-dev|-snapshot(?:\.[0-9]+)?)?')


def floor_textures(catalog):
    """Match each floor to its texture without shipping obsolete floor files."""
    interiors = []
    map_id = None
    for line in catalog.splitlines():
        instance = re.match(r'\s*\[(\d+)\]\s*=\s*\{\s*name\s*=', line)
        if instance:
            map_id = instance.group(1)
            floor = 0
        # Older approved snapshots store a Lua boss table per floor.
        elif re.match(r'\s*(?:bosses\s*=\s*\{|encounters\s*=\s*\[\[)', line):
            if map_id is None:
                raise ValueError('Interior floor is missing its instance ID')
            floor += 1
            interiors.append(f'Interiors/{map_id}-{floor}.tga')
    count = len(re.findall(r'^\s*\{\s*name\s*=', catalog, re.MULTILINE))
    if not interiors or len(set(interiors)) != len(interiors) or len(interiors) != count:
        raise ValueError('Interior map IDs and floor definitions must match one texture per floor')
    return interiors


def package(output_dir, version=None, *, root=ROOT, verify_install=None):
    """Stamp the archive in isolation. Publish the file only after validation."""
    addon = root / NAME
    toc_name = f'{NAME}.toc'
    toc = (addon / toc_name).read_text(encoding='utf-8')
    readme = (addon / 'README.txt').read_text(encoding='utf-8')
    versions = re.findall(r'^## Version: (.*)$', toc, re.MULTILINE)
    if len(versions) != 1 or not VERSION.fullmatch(versions[0]):
        raise ValueError('Expected one valid ## Version: line in the add-on manifest')
    source = versions[0]
    if not readme.startswith(f'Azeroth Routes {source} '):
        raise ValueError('README.txt and the manifest must have the same source version')
    if version is None:
        version = source
    if not VERSION.fullmatch(version):
        raise ValueError(f'Invalid add-on version: {version!r}')
    metadata = {
        toc_name: toc.replace(f'## Version: {source}', f'## Version: {version}', 1),
        'README.txt': readme.replace(source, version),
    }

    scripts = [line.strip() for line in toc.splitlines() if line.strip() and not line.lstrip().startswith('#')]
    if any(not re.fullmatch(r'[A-Za-z0-9_-]+\.lua', name) for name in scripts):
        raise ValueError('Expected top-level Lua filenames in the manifest')
    if not scripts.index('LootData.lua') < scripts.index('Loot.lua') < scripts.index('InstanceMap.lua'):
        raise ValueError('Load the loot index and browser before the instance map')
    floors = floor_textures((addon / 'InteriorData.lua').read_text(encoding='utf-8'))
    if 'WrathData.lua' in scripts:
        floors += floor_textures((addon / 'WrathData.lua').read_text(encoding='utf-8'))
    files = [toc_name, *scripts, *sorted(p.name for p in addon.glob('*.tga')), *floors, 'README.txt']
    if len({name.casefold() for name in files}) != len(files):
        raise ValueError('Duplicate add-on filename')

    # Keep the filename convention for historical unnumbered snapshots.
    suffix = '-snapshot' if version.endswith('-snapshot') else ''
    output_dir.mkdir(parents=True, exist_ok=True)
    output = output_dir / f'{NAME}-v{version.removesuffix("-snapshot")}-WoW-3.3.5a{suffix}.zip'
    with TemporaryDirectory(dir=output_dir) as tmp:
        staged = Path(tmp) / output.name
        with ZipFile(staged, 'w') as archive:
            for name in files:
                path = addon / name
                if not path.is_file() or not path.resolve().is_relative_to(addon.resolve()):
                    raise ValueError(f'Missing or external add-on file: {name}')
                data = metadata[name].encode('utf-8') if name in metadata else path.read_bytes()
                # Fixed timestamps and permissions make rebuilds independent of checkout time.
                entry = ZipInfo(f'{NAME}/{name}')
                entry.create_system = 3
                entry.external_attr = 0o100644 << 16
                archive.writestr(entry, data, compress_type=ZIP_DEFLATED)
        with ZipFile(staged) as archive:
            if verify_install is None:
                if archive.testzip() is not None:
                    raise ValueError('Archive verification failed')
            else:
                # Reading every entry on extraction also checks the CRCs.
                install = Path(tmp) / 'install'
                archive.extractall(install)
                verify_install(install)
        staged.replace(output)
    return output


if __name__ == '__main__':
    print(package(ROOT / 'dist'))
