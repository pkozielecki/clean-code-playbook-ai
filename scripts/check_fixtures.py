#!/usr/bin/env python3
"""Checks that the kit's configs catch the problems planted in fixtures/SampleApp.

Usage:
    check_fixtures.py SWIFTLINT_JSON

SWIFTLINT_JSON is the output of:
    swiftlint lint --config configs/.swiftlint.yml --reporter json \
        fixtures/SampleApp/Sources fixtures/SampleApp/Tests

The protocol-size check runs directly on fixtures/SampleApp and fixtures/NotebookApp.
See fixtures/EXPECTED.md for the full list of planted problems.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FIXTURES = [ROOT / "fixtures" / "SampleApp", ROOT / "fixtures" / "NotebookApp"]
sys.path.insert(0, str(ROOT / "configs" / "scripts"))

import check_protocol_size  # noqa: E402

EXPECTED_LINT = [
    ("force_unwrapping", "Sources/Checkout/CheckoutViewModel.swift"),
    ("todo_requires_ticket", "Sources/Checkout/CheckoutViewModel.swift"),
    ("test_double_prefix", "Tests/CheckoutTests/CheckoutTests.swift"),
]
EXPECTED_LARGE_PROTOCOLS = {"UserService"}


def check_lint(report_path: Path) -> list[str]:
    violations = json.loads(report_path.read_text(encoding="utf-8"))
    found = {(v["rule_id"], Path(v["file"]).as_posix()) for v in violations}
    failures = []
    for rule, suffix in EXPECTED_LINT:
        if not any(r == rule and f.endswith(suffix) for r, f in found):
            failures.append(f"SwiftLint rule {rule} didn't fire on {suffix}")
    return failures


def check_protocols() -> list[str]:
    findings = []
    for path in check_protocol_size.swift_files([str(fixture) for fixture in FIXTURES]):
        findings += check_protocol_size.find_protocols(path, path.read_text(encoding="utf-8"))
    flagged = {f.name for f in findings if f.count > 5}
    failures = []
    for name in sorted(EXPECTED_LARGE_PROTOCOLS - flagged):
        failures.append(f"check_protocol_size.py didn't flag {name}")
    for name in sorted(flagged - EXPECTED_LARGE_PROTOCOLS):
        failures.append(f"check_protocol_size.py flagged {name}, which is small enough")
    return failures


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print(__doc__, file=sys.stderr)
        return 2
    failures = check_lint(Path(argv[1])) + check_protocols()
    for failure in failures:
        print(f"FAIL: {failure}")
    if not failures:
        print("OK: every planted problem was caught.")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
