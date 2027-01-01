"""Shared rules for Features.md, PRs, squash commits and stable player notes."""
import difflib
import re

NAME = r'[a-z][a-z0-9]*(?:-[a-z0-9]+)*'
TOPIC = rf'{NAME}\.{NAME}'
VERSION = r'v(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){1,2}'
CHANGE = re.compile(rf'(feat|fix|improve|perf|remove|revert)\(({TOPIC})\): (\S.*)')
MAINTENANCE = re.compile(rf'(?:ci|docs|refactor|test|chore)(?:\({NAME}(?:\.{NAME})?\))?: \S.*')
SECTION = '## Release changes'


def parse_registry(text):
    """Read the three-column feature tables, preserving their order for search."""
    registry = {}
    separator = False
    in_table = False
    for line_no, line in enumerate(text.splitlines(), 1):
        line = line.strip()
        if separator:
            if not re.fullmatch(r'\|(?:\s*:?-{3,}:?\s*\|){3}', line):
                raise ValueError(f'Features.md line {line_no} needs a three-column table separator')
            separator, in_table = False, True
        elif line.startswith('|'):
            cells = [c.strip() for c in line[1:-1].split('|')]
            if not line.endswith('|') or len(cells) != 3:
                raise ValueError(f'Expected three columns on Features.md line {line_no}')
            if cells == ['Feature ID', 'Description', 'Introduced']:
                separator = True
                continue
            topic, description, version = cells
            if topic.startswith('`') and topic.endswith('`'):
                topic = topic[1:-1]
            if not in_table or not re.fullmatch(TOPIC, topic) or not description:
                raise ValueError(f'Invalid feature row on Features.md line {line_no}')
            if topic in registry:
                raise ValueError(f'Duplicate feature ID {topic} in Features.md')
            if version not in ('Unreleased', 'Retired') and not re.fullmatch(VERSION, version):
                raise ValueError(f'Invalid Introduced value for {topic} on Features.md line {line_no}')
            registry[topic] = description, version
        else:
            in_table = False
    if not registry or separator:
        raise ValueError('Features.md needs a complete feature registry')
    return registry


def parse_message(text):
    """Extract only the subject or the explicit list of player-facing changes."""
    lines = text.splitlines()
    title = re.sub(r' \(#[0-9]+\)$', '', lines[0].rstrip()) if lines else ''
    sections = [i for i, line in enumerate(lines[1:], 1) if line.strip() == SECTION]
    if re.fullmatch(r'update: \S.*', title):
        if len(sections) != 1:
            raise ValueError(f'An update needs exactly one "{SECTION}" section')
        messages = []
        for line in lines[sections[0] + 1:]:
            line = line.strip()
            if re.match(r'#{1,6}\s', line):
                break
            # Squash merges can append author trailers below the last section.
            if not line or re.match(r'(?:Co-authored-by|Signed-off-by):\s+\S', line, re.I):
                continue
            if not line.startswith('- '):
                raise ValueError(f'Use "- type(module.topic): description" in "{SECTION}"')
            messages.append(line[2:])
        if len(messages) < 2:
            raise ValueError('An update must list at least two player-facing changes')
    elif sections:
        raise ValueError(f'Use "update: summary" for a "{SECTION}" section')
    elif MAINTENANCE.fullmatch(title):
        return []
    else:
        messages = [title]

    changes = []
    seen = set()
    for message in messages:
        match = CHANGE.fullmatch(message)
        if not match or '<!--' in message:
            raise ValueError('Expected a player-facing message such as "fix(loot.order): Show gear first" '
                             'or a maintenance title such as "ci: Check the build"')
        kind, topic, description = match.groups()
        if topic in seen:
            raise ValueError(f'Combine duplicate entries for {topic} in the same update')
        seen.add(topic)
        changes.append((kind, topic, description))
    return changes


def validate_changes(entries, before, after):
    """Validate one contribution, including its feature lifecycle transitions."""
    kinds = {topic: kind for kind, topic, _ in entries}
    for topic in sorted(kinds.keys() | before.keys() | after.keys()):
        kind = kinds.get(topic)
        old = before.get(topic, (None, None))[1]
        new = after.get(topic, (None, None))[1]
        if kind == 'feat':
            if old not in (None, 'Unreleased') or new != 'Unreleased':
                raise ValueError(f'feat({topic}) needs a new or existing Unreleased row in Features.md')
        elif kind and not old:
            similar = difflib.get_close_matches(topic, before)
            hint = ' Did you mean ' + ', '.join(similar) + '?' if similar else ''
            raise ValueError(f'Unknown feature ID {topic}. Check Features.md.{hint}')
        elif kind == 'remove':
            if old in ('Unreleased', 'Retired') or new != 'Retired':
                raise ValueError(f'remove({topic}) must mark a released feature as Retired in Features.md')
        elif kind == 'revert' and old == 'Unreleased':
            if new is not None:
                raise ValueError(f'Drop the Unreleased row for {topic} when reverting it')
        elif kind == 'revert' and old == 'Retired':
            # The release range check verifies the original version and the pending removal.
            if not new or not re.fullmatch(VERSION, new):
                raise ValueError(f'Restore the original Introduced version for {topic}')
        elif old != new:
            raise ValueError(f'Unexpected registry change for {topic}. Register new IDs with feat '
                             'and keep published versions unchanged')
        elif kind and old == 'Retired':
            raise ValueError(f'{topic} is Retired and cannot be reused')


def group_changes(entries):
    """Fold a single release cycle in chronological order, once per topic."""
    selected = {}
    for kind, topic, description in entries:
        if kind == 'revert':
            if topic not in selected:
                raise ValueError(f'No unpublished change to revert for {topic}')
            del selected[topic]
            continue
        # Refinements of a new feature still belong under New Features.
        if topic in selected and selected[topic][0] == 'feat':
            kind = 'feat'
        selected[topic] = kind, topic, description
    return list(selected.values())
