"""Search the documented registry and stamp introductions from a verified snapshot."""
import argparse
from pathlib import Path

from contributions import parse_registry


def stamp(text, tag, topics):
    """Preserve formatting and features added on main after the tested snapshot."""
    registry = parse_registry(text)
    pending = set()
    for topic in topics:
        version = registry.get(topic, (None, None))[1]
        if version == 'Unreleased':
            pending.add(topic)
        elif version != tag:
            raise ValueError(f'Check the current Features.md entry for {topic} before stamping {tag}')
    lines = text.splitlines(keepends=True)
    for i, line in enumerate(lines):
        cells = line.split('|')
        if len(cells) == 5 and cells[1].strip().strip('`') in pending:
            cells[3] = cells[3].replace('Unreleased', tag)
            lines[i] = '|'.join(cells)
    return ''.join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['search'])
    parser.add_argument('term', nargs='?', default='', help='Part of the ID, description or version')
    args = parser.parse_args()
    path = Path(__file__).resolve().parents[1] / 'Features.md'
    registry = parse_registry(path.read_text(encoding='utf-8'))
    found = 0
    for topic, (description, version) in registry.items():
        if args.term.casefold() in f'{topic} {description} {version}'.casefold():
            print(f'{topic:30} {version:12} {description}')
            found += 1
    print(f'{found} of {len(registry)} features')


if __name__ == '__main__':
    main()
