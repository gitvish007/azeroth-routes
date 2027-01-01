"""Test the source, build a ZIP and retest the extracted add-on under Lua 5.1."""
import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

from package import ROOT, package


def lua_suites(source):
    """Older approved snapshots stored their Lua suites directly under tests/."""
    tests = source / 'tests'
    addon = tests / 'addon'
    return sorted((addon if addon.is_dir() else tests).glob('test-*.lua'))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--version', help='Stamp the ZIP only, e.g. 3.16.0-snapshot.10 or 3.16.0')
    parser.add_argument('--lua', default=os.environ.get('LUA'), help='Lua 5.1 executable (or set LUA)')
    parser.add_argument('--output-dir', type=Path, default=ROOT / 'dist')
    parser.add_argument('--source-dir', type=Path, default=ROOT,
                        help='Root of a checked-out add-on and its Lua tests')
    args = parser.parse_args()
    source = args.source_dir.resolve()

    lua = shutil.which(args.lua) if args.lua else shutil.which('lua5.1') or shutil.which('lua')
    if not lua:
        parser.error('Lua 5.1 is required. Install lua5.1 or pass --lua PATH.')
    lua = str(Path(lua).resolve())
    subprocess.run([lua, '-e', 'assert(_VERSION == "Lua 5.1", "Lua 5.1 is required")'], check=True)
    subprocess.run([sys.executable, '-m', 'unittest', 'discover', '-s', 'tests', '-p', 'test_*.py'],
                   cwd=ROOT, check=True)
    suites = lua_suites(source)
    if not suites:
        parser.error('No Lua suites found')

    def run_tests(directory):
        label = 'source' if directory == source else 'installed ZIP'
        print(f'Running {len(suites)} suites against the {label}', flush=True)
        for suite in suites:
            subprocess.run([lua, suite], cwd=directory, check=True)

    run_tests(source)
    print(package(args.output_dir.resolve(), args.version, root=source, verify_install=run_tests))


if __name__ == '__main__':
    main()
