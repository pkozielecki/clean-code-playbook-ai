#!/usr/bin/env python3
"""Validates the kit: skills against the Agent Skills spec, plus the kit's own rules.

Usage: python3 scripts/validate.py

Checks:
- Every skill folder has a SKILL.md whose frontmatter follows the spec
  (https://agentskills.io/specification): name, description, optional fields.
- name matches the folder; description says what and when; body under 500 lines.
- Relative links in every Markdown file point at files that exist.
- Every skill mentioned as (skill `name`) exists.
- metadata.version and every "Kit X.Y.Z" header match VERSION.
- AGENTS.md stays under 60 lines; README lists every skill.
- Every "Clean Code Playbook, tip N" is a real tip, and a skill's references match its metadata.source.
- docs/book-map.md lists every tip once and every skill.
- "N skills" in README.md and CHANGELOG.md matches the number of skill folders.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
SKILLS = ROOT / "skills"
VERSION = (ROOT / "VERSION").read_text(encoding="utf-8").strip()

NAME_PATTERN = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
ALLOWED_FIELDS = {"name", "description", "license", "compatibility", "metadata", "allowed-tools"}
LINK_PATTERN = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")
SKILL_MENTION = re.compile(r"skill `([a-z0-9-]+)`")
KIT_VERSION = re.compile(r"Clean Code Playbook Kit (\d+\.\d+\.\d+)")
BOOK_TIPS = range(1, 33)
BOOK_REFERENCE = re.compile(r"Clean Code Playbook, (tips? [\d,\s-]+(?:and \d+)?)")
BOOK_URL = "https://swiftandmemes.com/clean-code-playbook/"

errors: list[str] = []


def error(path: Path, message: str) -> None:
    errors.append(f"{path.relative_to(ROOT)}: {message}")


def split_frontmatter(path: Path) -> tuple[dict, str] | None:
    text = path.read_text(encoding="utf-8")
    if not text.startswith("---\n"):
        error(path, "missing YAML frontmatter")
        return None
    end = text.find("\n---\n", 4)
    if end == -1:
        error(path, "frontmatter isn't closed with ---")
        return None
    try:
        meta = yaml.safe_load(text[4:end])
    except yaml.YAMLError as exc:
        error(path, f"frontmatter isn't valid YAML: {exc}")
        return None
    if not isinstance(meta, dict):
        error(path, "frontmatter must be a mapping")
        return None
    return meta, text[end + 5 :]


def check_skill(folder: Path) -> None:
    skill_md = folder / "SKILL.md"
    if not skill_md.is_file():
        error(folder, "no SKILL.md")
        return
    parsed = split_frontmatter(skill_md)
    if parsed is None:
        return
    meta, body = parsed

    for field in sorted(set(meta) - ALLOWED_FIELDS):
        error(skill_md, f"unknown frontmatter field '{field}'")

    name = meta.get("name")
    if not isinstance(name, str) or not name:
        error(skill_md, "name is required")
    else:
        if len(name) > 64 or not NAME_PATTERN.match(name):
            error(skill_md, f"name '{name}' must be 1-64 lowercase letters, digits and single hyphens")
        if name != folder.name:
            error(skill_md, f"name '{name}' doesn't match folder '{folder.name}'")

    description = meta.get("description")
    if not isinstance(description, str) or not description.strip():
        error(skill_md, "description is required")
    else:
        if len(description) > 1024:
            error(skill_md, f"description is {len(description)} characters (max 1024)")
        if "Use when" not in description:
            error(skill_md, "description should say when to use the skill ('Use when ...')")

    compatibility = meta.get("compatibility")
    if compatibility is not None and (not isinstance(compatibility, str) or len(compatibility) > 500):
        error(skill_md, "compatibility must be a string of at most 500 characters")

    metadata = meta.get("metadata", {})
    if not isinstance(metadata, dict) or not all(
        isinstance(k, str) and isinstance(v, str) for k, v in metadata.items()
    ):
        error(skill_md, "metadata must map strings to strings")
    elif metadata.get("version") != VERSION:
        error(skill_md, f"metadata.version is {metadata.get('version')!r}, VERSION is {VERSION!r}")

    if not body.strip():
        error(skill_md, "body is empty")
    lines = body.count("\n") + 1
    if lines >= 500:
        error(skill_md, f"body is {lines} lines (keep it under 500)")
    if BOOK_URL not in body:
        error(skill_md, "missing the Background line with the book's URL")


def tips_in(reference: str) -> set[int]:
    """'tips 13-15 and 27' -> {13, 14, 15, 27}"""
    tips: set[int] = set()
    for first, last in re.findall(r"(\d+)(?:-(\d+))?", reference):
        tips.update(range(int(first), int(last or first) + 1))
    return tips


def check_book_references(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    found = [tips_in(reference) for reference in BOOK_REFERENCE.findall(text)]
    for tip in sorted(set().union(*found) - set(BOOK_TIPS)):
        error(path, f"mentions tip {tip}, the book has {len(BOOK_TIPS)}")
    if path.name == "SKILL.md" and found:
        # The first reference is metadata.source, the rest are section headings and the Background line.
        for tip in sorted(set().union(*found[1:]) - found[0]):
            error(path, f"refers to tip {tip}, which metadata.source doesn't list")


def check_book_map(skill_names: set[str]) -> None:
    path = ROOT / "docs" / "book-map.md"
    text = path.read_text(encoding="utf-8")
    listed = [int(n) for n in re.findall(r"^\| (\d+)\. ", text, re.M)]
    if listed != list(BOOK_TIPS):
        error(path, "must list every tip once, in order")
    for name in sorted(skill_names):
        if f"`{name}`" not in text:
            error(path, f"doesn't list skill `{name}`")


def check_links(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    for target in LINK_PATTERN.findall(text):
        if re.match(r"^[a-z]+:", target) or target.startswith("#"):
            continue
        resolved = (path.parent / target.split("#")[0]).resolve()
        if not resolved.exists():
            error(path, f"broken link: {target}")


def main() -> int:
    skill_folders = sorted(p for p in SKILLS.iterdir() if p.is_dir())
    skill_names = {p.name for p in skill_folders}
    for folder in skill_folders:
        check_skill(folder)

    markdown = [p for p in ROOT.rglob("*.md") if ".git" not in p.parts and ".build" not in p.parts]
    for path in markdown:
        check_links(path)
        for mentioned in SKILL_MENTION.findall(path.read_text(encoding="utf-8")):
            if mentioned not in skill_names:
                error(path, f"mentions skill `{mentioned}`, which doesn't exist")

    versioned = markdown + [p for p in ROOT.rglob("*") if p.suffix in {".yml", ".swift", ".py", ".sh"} or p.name in {".swiftlint.yml", ".swiftformat"}]
    for path in versioned:
        if not path.is_file() or ".git" in path.parts:
            continue
        check_book_references(path)
        for found in KIT_VERSION.findall(path.read_text(encoding="utf-8")):
            if found != VERSION:
                error(path, f"says Kit {found}, VERSION is {VERSION}")

    check_book_map(skill_names)

    agents_md = ROOT / "AGENTS.md"
    agents_lines = agents_md.read_text(encoding="utf-8").count("\n")
    if agents_lines > 60:
        error(agents_md, f"{agents_lines} lines (keep it at 60 or fewer)")

    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    for name in sorted(skill_names):
        if f"`{name}`" not in readme:
            error(ROOT / "README.md", f"doesn't list skill `{name}`")

    for path in (ROOT / "README.md", ROOT / "CHANGELOG.md"):
        for count in re.findall(r"\b(\d+) skills\b", path.read_text(encoding="utf-8")):
            if int(count) != len(skill_folders):
                error(path, f"says {count} skills, there are {len(skill_folders)}")

    if errors:
        print("\n".join(errors))
        print(f"\n{len(errors)} problem(s) found.")
        return 1
    print(f"OK: {len(skill_folders)} skills, {len(markdown)} Markdown files, version {VERSION}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
