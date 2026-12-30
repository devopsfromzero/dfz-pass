#!/usr/bin/env python3
"""Do the English and the Turkish documents still say the same?

    python3 scripts/check-docs.py [directory of the repository]

For every pair (X.md, X.tr.md) it compares what must not differ: the commands (code blocks without their
comments), the headings (same levels in the same order) and the tables (same number of rows). It also follows the
links inside the repository, #section links included. It does not compare the sentences: that takes a reader.
"""
import re
import sys
import unicodedata
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).parent.parent).resolve()
PAIRS = ["README", "docs/USER-GUIDE", "docs/ADMINISTRATION", "offline/README"]
problems = []


def read(path):
    """The code blocks, and the numbered lines outside them."""
    blocks, text, block, fence = [], [], None, ""
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        mark = re.match(r"\s*(`{3,}|~{3,})(.*)", line)
        if block is None and mark:
            fence, block = mark[1], (number, [mark[2].strip()])
        elif block is not None and line.strip() == fence:
            blocks.append(block)
            block = None
        elif block is not None:
            code = re.sub(r"(^|\s+)#.*", "", line).rstrip()
            if code:
                block[1].append(code)
        else:
            text.append((number, line))
    if block is not None:
        problems.append(f"{name(path)}:{block[0]}: the code block is never closed")
    return blocks, text


def name(path):
    return path.relative_to(ROOT).as_posix()


def headings(text):
    return [(n, len(m[1]), m[2]) for n, line in text if (m := re.match(r"(#{1,6})\s+(.+?)\s*$", line))]


def tables(text):
    """The first line and the number of rows of every table."""
    found, last = [], None
    for number, line in text:
        if line.lstrip().startswith("|"):
            if last == number - 1:
                found[-1][1] += 1
            else:
                found.append([number, 1])
            last = number
    return found


def anchors(text):
    """The names GitHub gives the headings: lower case, only letters, digits, marks, _ and -, spaces become -.

    A capital dotted I becomes two characters (i and a combining dot) there and in Python, and that dot stays in
    the name. It is easier not to link to such a heading.
    """
    names, seen = set(), {}
    for _, _, title in headings(text):
        title = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", title).lower()
        kept = "".join(c for c in title if c in " -_" or unicodedata.category(c)[0] in "LMN")
        anchor = kept.replace(" ", "-")
        count = seen.get(anchor, 0)
        seen[anchor] = count + 1
        names.add(f"{anchor}-{count}" if count else anchor)
    return names


def check_links(path, text):
    turkish = path.name.endswith(".tr.md")
    for number, line in text:
        for target in re.findall(r"\]\(([^)\s]+)\)", line):
            if re.match(r"[a-z]+:", target):
                continue
            where = f"{name(path)}:{number}"
            file, _, anchor = target.partition("#")
            goal = (path.parent / file).resolve() if file else path
            if not goal.exists():
                problems.append(f"{where}: {target}: no such file")
                continue
            if anchor and goal.suffix == ".md" and anchor not in anchors(read(goal)[1]):
                problems.append(f"{where}: {target}: no such section")
            # The first line is the language switch, the one place that leads to the other language.
            if number > 1 and file.endswith(".md"):
                other = goal.with_name(goal.stem + ".tr.md")
                if turkish and other.exists():
                    problems.append(f"{where}: {target}: link to {other.name} instead")
                if not turkish and goal.name.endswith(".tr.md"):
                    problems.append(f"{where}: {target}: leads to the Turkish document")


def compare(english, turkish):
    here, there = name(english), name(turkish)
    (blocks_en, text_en), (blocks_tr, text_tr) = read(english), read(turkish)

    if len(blocks_en) != len(blocks_tr):
        problems.append(f"{there}: {len(blocks_tr)} code blocks, {here} has {len(blocks_en)}")
    for (line_en, code_en), (line_tr, code_tr) in zip(blocks_en, blocks_tr):
        if code_en != code_tr:
            pair = next(((a, b) for a, b in zip(code_en, code_tr) if a != b), ("(more lines)", "(more lines)"))
            problems.append(
                f"{there}:{line_tr}: code block differs from {here}:{line_en}\n    en: {pair[0]}\n    tr: {pair[1]}"
            )

    heads_en, heads_tr = headings(text_en), headings(text_tr)
    if [h[1] for h in heads_en] != [h[1] for h in heads_tr]:
        first = next((i for i, (a, b) in enumerate(zip(heads_en, heads_tr)) if a[1] != b[1]), None)
        detail = "" if first is None else f"; first difference: '{heads_en[first][2]}' and '{heads_tr[first][2]}'"
        problems.append(f"{there}: {len(heads_tr)} headings, {here} has {len(heads_en)}, or other levels{detail}")

    rows_en, rows_tr = tables(text_en), tables(text_tr)
    if len(rows_en) != len(rows_tr):
        problems.append(f"{there}: {len(rows_tr)} tables, {here} has {len(rows_en)}")
    for (line_en, count_en), (line_tr, count_tr) in zip(rows_en, rows_tr):
        if count_en != count_tr:
            problems.append(f"{there}:{line_tr}: {count_tr} table rows, {here}:{line_en} has {count_en}")

    for path, text, other in ((english, text_en, turkish), (turkish, text_tr, english)):
        if not text or f"]({other.name})" not in text[0][1]:
            problems.append(f"{name(path)}:1: the first line does not link to {other.name}")
        check_links(path, text)


for stem in PAIRS:
    pair = [ROOT / f"{stem}.md", ROOT / f"{stem}.tr.md"]
    missing = [name(path) for path in pair if not path.is_file()]
    if missing:
        problems.append(f"{', '.join(missing)}: missing")
    else:
        compare(*pair)

for problem in problems:
    print(f"[error] {problem}", file=sys.stderr)
print(f"{len(PAIRS)} document pairs, {len(problems)} problem(s)")
sys.exit(1 if problems else 0)
