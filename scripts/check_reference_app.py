#!/usr/bin/env python3
"""Checks that fixtures/ReferenceApp follows the rules it's there to show.

Usage: python3 scripts/check_reference_app.py [APP_FOLDER]

- Modules: dependencies point down, features and services don't import each other, and every
  declared dependency is imported somewhere in its target, and the other way round.
- Public surface: a feature exposes a factory, a configuration and a result, a service a factory.
  Outside the factory files and Core, nothing is public.
- Specs: every acceptance criterion in docs/features/ is an enabled test with the same name,
  and the other way round.
- Rules: its AGENTS.md has the same rules as the kit's, apart from Project and Commands.
- Decisions: every ADR a file points to exists.

Runs without a Swift toolchain, so it doesn't build the app or run its tests: `swift test` does.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "fixtures" / "ReferenceApp"

LAYERS = {
    "ShopApp": "App",
    "Checkout": "Features",
    "Loyalty": "Features",
    "BasketAPI": "Services",
    "BasketStorage": "Services",
    "Core": "Core",
}
MAY_IMPORT = {
    "App": {"Features", "Services", "Core"},
    "Features": {"Services", "Core"},
    "Services": {"Core"},
    "Core": set(),
}
PUBLIC_TYPES = {
    "ShopApp": set(),
    "Checkout": {"CheckoutFactory", "CheckoutConfiguration", "CheckoutResult"},
    "Loyalty": {"LoyaltyFactory", "LoyaltyConfiguration", "LoyaltyResult"},
    "BasketAPI": {"BasketAPIFactory"},
    "BasketStorage": {"BasketStorageFactory"},
}
TARGET = re.compile(r'\.(?:target|executableTarget)\(\s*name: "(\w+)"(?:, dependencies: \[([^\]]*)\])?')
IMPORT = re.compile(
    r"(?:^|;)[ \t]*(?:@\w+(?:\(\w+\))? +)*(?:\w+ +)?import +"
    r"(?:(?:struct|class|enum|protocol|typealias|func|let|var) +)?(\w+)",
    re.M,
)
PUBLIC = re.compile(r"(?<![.\w`])(?:public|open|package)\b(?! import)")
PUBLIC_TYPE = re.compile(r"^public (?:final )?(?:class|struct|enum|actor|protocol|typealias) (\w+)", re.M)
PUBLIC_MEMBER = re.compile(r"^ +public (?!init\b|static func make)", re.M)
TEST = re.compile(r"^ *@Test\b((?:(?!\bfunc\b).)*?)\bfunc (\w+)\(", re.M | re.S)


def read_all(folder: Path) -> dict[Path, str]:
    return {path: path.read_text(encoding="utf-8") for path in sorted(folder.rglob("*.swift"))}


def check_modules(app: Path) -> list[str]:
    problems = []
    manifest = (app / "Package.swift").read_text(encoding="utf-8")
    declared = {
        name: set(re.findall(r'"(\w+)"', dependencies))
        for name, dependencies in TARGET.findall(manifest)
        if name in LAYERS
    }
    folders = {path.name for path in (app / "Sources").iterdir() if path.is_dir()}
    for name in sorted(folders ^ set(LAYERS)):
        problems.append(f"{name}: add it to LAYERS in this script, or remove it")
    for name in sorted(set(LAYERS) & folders):
        sources = "\n".join(read_all(app / "Sources" / name).values())
        imported = set(IMPORT.findall(sources)) & set(LAYERS)
        for other in sorted(imported | declared.get(name, set())):
            if LAYERS.get(other) not in MAY_IMPORT[LAYERS[name]]:
                problems.append(f"{name} ({LAYERS[name]}) may not depend on {other} ({LAYERS.get(other, 'unknown')})")
        for other in sorted(imported ^ declared.get(name, set())):
            problems.append(f"{name}: {other} is imported but not declared, or declared but not imported")
    return problems


def without_comments(text: str) -> str:
    return re.sub(r"/\*.*?\*/|//[^\n]*", "", text, flags=re.S)


def check_public_surface(app: Path) -> list[str]:
    problems = []
    for name, allowed in PUBLIC_TYPES.items():
        for path, text in read_all(app / "Sources" / name).items():
            code = without_comments(text)
            if not path.name.endswith("Factory.swift"):
                if PUBLIC.search(code):
                    problems.append(f"{path.relative_to(app)}: nothing here needs to be public")
                continue
            for found in PUBLIC_TYPE.findall(code):
                if found not in allowed:
                    problems.append(f"{path.relative_to(app)}: {found} doesn't need to be public")
            if PUBLIC_MEMBER.search(code) or len(re.findall(r"public static func make", code)) != 1:
                problems.append(f"{path.relative_to(app)}: make one public factory method and nothing else")
    return problems


def check_specs(app: Path) -> list[str]:
    criteria: set[str] = set()
    for doc in (app / "docs" / "features").glob("*.md"):
        section = doc.read_text(encoding="utf-8").split("## Acceptance criteria")[1].split("\n## ")[0]
        criteria |= set(re.findall(r"^- `(\w+)`", section, re.M))
    tests = set()
    skipped = []
    for path, text in read_all(app / "Tests").items():
        code = without_comments(text)
        tests |= {name for _, name in TEST.findall(code)}
        if re.search(r"\.disabled\b|\.enabled\(|^\s*#if\b", code, re.M):
            skipped.append(f"{path.relative_to(app)}: a test here may never run")
    for service in ["BasketAPI", "BasketStorage"]:
        if not any("keepsBasketLoadingContract(" in text for text in read_all(app / "Tests" / f"{service}Tests").values()):
            skipped.append(f"{service}: its loader isn't tested against the BasketLoading contract")
    problems = skipped + [f"{name}: an acceptance criterion with no test" for name in sorted(criteria - tests)]
    problems += [f"{name}: a test with no acceptance criterion" for name in sorted(tests - criteria)]
    return problems


def rules_in(agents: Path) -> str:
    text = agents.read_text(encoding="utf-8")
    return text[text.index("## Before writing code"):]


def check_rules(app: Path) -> list[str]:
    if rules_in(app / "AGENTS.md") != rules_in(ROOT / "AGENTS.md"):
        return ["AGENTS.md: the rules differ from the kit's. Copy everything from 'Before writing code' down."]
    return []


def check_decisions(app: Path) -> list[str]:
    problems = []
    known = {path.name[:3]: path.name for path in (app / "docs" / "adr").glob("*.md")}
    for path in [*app.rglob("*.swift"), *app.rglob("*.md")]:
        if ".build" in path.parts:
            continue
        text = path.read_text(encoding="utf-8")
        numbers = set(re.findall(r"ADR-(\d{3})", text)) - known.keys()
        files = set(re.findall(r"\b(\d{3}-[a-z][\w-]+\.md)", text)) - set(known.values())
        for name in sorted(numbers | files):
            problems.append(f"{path.relative_to(app)}: points to {name}, which doesn't exist")
    return problems


def check(app: Path) -> list[str]:
    checks = [check_modules, check_public_surface, check_specs, check_rules, check_decisions]
    return [problem for run in checks for problem in run(app)]


def main(argv: list[str]) -> int:
    problems = check(Path(argv[1]) if len(argv) > 1 else APP)
    for problem in problems:
        print(f"FAIL: {problem}")
    if not problems:
        print("OK: ReferenceApp follows its own rules.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
