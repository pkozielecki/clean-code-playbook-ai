#!/usr/bin/env python3
"""Flags Swift protocols with more requirements than a limit (default 5).

A protocol that keeps growing usually answers more than one question.
Split it, and name each part after the question it answers
(Clean Code Playbook, tip 24).

Usage:
    check_protocol_size.py [--limit N] [--strict] [PATH ...]

PATH can be a file or a folder (searched recursively). Default: current folder.
Prints one warning per protocol, as a GitHub Actions annotation when run in
GitHub Actions. With --strict, exits with code 1 if any protocol is too big.

From Clean Code Playbook Kit 0.1.0
https://github.com/pkozielecki/clean-code-playbook-ai
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from dataclasses import dataclass
from pathlib import Path

SKIPPED_DIRS = {".build", ".git", "DerivedData", "SourcePackages", "Pods", "Carthage", "Generated"}

PROTOCOL_PATTERN = re.compile(r"\bprotocol\s+([A-Za-z_][A-Za-z0-9_]*)")

MODIFIERS = (
    "static|class|mutating|nonmutating|optional|nonisolated|isolated|"
    "public|internal|package|fileprivate|private|open|override|final|"
    "required|convenience|consuming|borrowing|dynamic"
)
REQUIREMENT_PATTERN = re.compile(
    r"(?:^|[;\n])[ \t]*"
    r"(?:@[A-Za-z_][A-Za-z0-9_]*(?:\([^)\n]*\))?\s+)*"
    rf"(?:(?:{MODIFIERS})(?:\([^)\n]*\))?\s+)*"
    r"(func|var|init|subscript)\b"
)


@dataclass
class Finding:
    path: Path
    line: int
    name: str
    count: int


def strip_comments_and_strings(source: str) -> str:
    """Replaces comments and string literals with spaces, keeping line breaks."""
    out: list[str] = []
    i = 0
    length = len(source)

    def blank(text: str) -> str:
        return "".join("\n" if ch == "\n" else " " for ch in text)

    while i < length:
        if source.startswith("//", i):
            end = source.find("\n", i)
            end = length if end == -1 else end
            out.append(blank(source[i:end]))
            i = end
        elif source.startswith("/*", i):
            depth, j = 1, i + 2
            while j < length and depth:
                if source.startswith("/*", j):
                    depth, j = depth + 1, j + 2
                elif source.startswith("*/", j):
                    depth, j = depth - 1, j + 2
                else:
                    j += 1
            out.append(blank(source[i:j]))
            i = j
        elif source.startswith('"""', i):
            end = source.find('"""', i + 3)
            end = length if end == -1 else end + 3
            out.append(blank(source[i:end]))
            i = end
        elif source[i] == '"':
            j = i + 1
            while j < length and source[j] not in '"\n':
                j += 2 if source[j] == "\\" else 1
            j = min(j + 1, length)
            out.append(blank(source[i:j]))
            i = j
        else:
            out.append(source[i])
            i += 1
    return "".join(out)


def protocol_body(code: str, start: int) -> tuple[str, int] | None:
    """Returns the protocol's body at brace depth 1, and the index after it."""
    brace = code.find("{", start)
    if brace == -1:
        return None
    depth = 0
    body: list[str] = []
    for index in range(brace, len(code)):
        ch = code[index]
        if ch == "{":
            depth += 1
            if depth == 1:
                continue
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return "".join(body), index + 1
        if depth == 1:
            body.append(ch)
        elif ch == "\n":
            body.append("\n")
    return None


def find_protocols(path: Path, source: str) -> list[Finding]:
    code = strip_comments_and_strings(source)
    findings: list[Finding] = []
    position = 0
    while True:
        match = PROTOCOL_PATTERN.search(code, position)
        if not match:
            break
        if code[: match.start()].rstrip().endswith(("(", ",")):  # an argument label, not a declaration
            position = match.end()
            continue
        parsed = protocol_body(code, match.end())
        if parsed is None:
            break
        body, position = parsed
        count = len(REQUIREMENT_PATTERN.findall("\n" + body))
        line = code.count("\n", 0, match.start()) + 1
        findings.append(Finding(path, line, match.group(1), count))
    return findings


def swift_files(paths: list[str]) -> list[Path]:
    files: list[Path] = []
    for raw in paths:
        path = Path(raw)
        if path.is_file() and path.suffix == ".swift":
            files.append(path)
        elif path.is_dir():
            for root, dirs, names in os.walk(path):
                dirs[:] = sorted(d for d in dirs if d not in SKIPPED_DIRS)
                files.extend(Path(root) / n for n in sorted(names) if n.endswith(".swift"))
        elif not path.exists():
            sys.exit(f"No such path: {raw}")
    return files


def report(finding: Finding, limit: int) -> str:
    message = (
        f"Protocol {finding.name} has {finding.count} requirements (limit {limit}). "
        "Split it and name each part after the question it answers."
    )
    if os.environ.get("GITHUB_ACTIONS") == "true":
        return f"::warning file={finding.path},line={finding.line},title=Protocol too large::{message}"
    return f"{finding.path}:{finding.line}: warning: {message}"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Flag Swift protocols with too many requirements.")
    parser.add_argument("paths", nargs="*", default=["."], help="Files or folders to check.")
    parser.add_argument("--limit", type=int, default=5, help="Maximum requirements per protocol.")
    parser.add_argument("--strict", action="store_true", help="Exit with code 1 when a protocol is too big.")
    args = parser.parse_args(argv)

    too_big: list[Finding] = []
    for path in swift_files(args.paths):
        source = path.read_text(encoding="utf-8", errors="replace")
        too_big.extend(f for f in find_protocols(path, source) if f.count > args.limit)

    for finding in too_big:
        print(report(finding, args.limit))
    return 1 if args.strict and too_big else 0


if __name__ == "__main__":
    sys.exit(main())
