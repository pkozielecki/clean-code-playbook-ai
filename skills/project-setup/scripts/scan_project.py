#!/usr/bin/env python3
"""Reads an iOS or macOS project and reports what an agent setup needs to know.

Part of the project-setup skill in Clean Code Playbook Kit 0.1.0.
It never writes to the project, builds or installs. xcodebuild -list may fetch the project's Swift packages.

Usage:
    scan_project.py [PROJECT_DIR]           Markdown report (default: current folder)
    scan_project.py [PROJECT_DIR] --json    The same facts as JSON
    scan_project.py [PROJECT_DIR] --check   Checks the AGENTS.md files after setup:
                                            placeholders left, paths that don't exist,
                                            a root file over 60 lines, a root CLAUDE.md
                                            that doesn't import AGENTS.md, nested files
                                            without a CLAUDE.md next to them.
                                            Exits 1 when it finds a problem.

Needs Python 3.9 or later and nothing else. Uses xcodebuild and simctl when they're
installed (macOS), and falls back to reading files when they aren't.
"""

from __future__ import annotations

import json
import os
import re
import shlex
import shutil
import subprocess
import sys
from collections import Counter
from pathlib import Path

SKIP_DIRS = {
    ".git", ".build", ".swiftpm", "DerivedData", "Pods", "Carthage", "node_modules",
    "build", "dist", "vendor", ".venv", "venv", "__pycache__", ".bundle", "Checkouts",
    "SourcePackages", "clean-code-playbook-ai", ".agents", ".claude", ".cursor", ".ai",
}
MAX_SWIFT_FILES = 6000
MAX_FILE_BYTES = 300_000

IMPORTS = [
    "SwiftUI", "UIKit", "AppKit", "Combine", "RxSwift", "Testing", "XCTest", "SwiftData",
    "CoreData", "ComposableArchitecture", "Dependencies", "Factory", "Swinject", "GRDB",
    "RealmSwift", "StoreKit", "HealthKit", "CloudKit", "CoreBluetooth", "Security",
    "LocalAuthentication", "AuthenticationServices", "Network", "AVFoundation", "WidgetKit",
    "ActivityKit", "WatchKit", "SnapshotTesting", "Alamofire", "FirebaseAnalytics",
    "FirebaseCore", "Observation",
]

# Areas where one wrong change costs data, money, trust or an App Review rejection.
# Each signal is a regular expression searched in Swift code.
RISKY_AREAS = {
    "secrets": (r"\bSecItem(Add|CopyMatching|Update|Delete)\b|\bkSecClass\b|\bKeychain\w*", "keys, tokens and passwords"),
    "persistence": (r"\bimport (SwiftData|CoreData|GRDB|RealmSwift)\b|\.write\(to:|FileManager\.default\.(removeItem|moveItem|replaceItem)", "user data on disk"),
    "sync": (r"\bimport CloudKit\b|\bCKContainer\b|\bCKSyncEngine\b|NSUbiquitous", "data synced between devices"),
    "networking": (r"\bURLSession\b|\bimport Alamofire\b", "requests and what leaves the device"),
    "payments": (r"\bimport StoreKit\b|\bProduct\.products\b|\.purchase\(", "purchases and subscriptions"),
    "health": (r"\bimport HealthKit\b|\bHKHealthStore\b", "health data"),
    "auth": (r"\bimport (LocalAuthentication|AuthenticationServices)\b|\bLAContext\b|ASAuthorization", "sign-in and biometrics"),
    "hardware": (r"\bimport (CoreBluetooth|CoreNFC)\b|\bAVCaptureSession\b", "devices, camera and sensors"),
    "background": (r"\bBGTaskScheduler\b|\bUNUserNotificationCenter\b", "background work and notifications"),
    "analytics": (r"\bimport (FirebaseAnalytics|Mixpanel|Amplitude|TelemetryDeck)\b|\bAnalytics\.logEvent\b", "tracking and privacy"),
}

# The first versions with the Observation framework (@Observable).
OBSERVATION_MINIMUM = {"iOS": 17, "macOS": 14, "watchOS": 10, "tvOS": 17, "visionOS": 1}

RULES_FILES = [
    "AGENTS.md", "AGENTS.playbook.md", "CLAUDE.md", "GEMINI.md", ".cursorrules", ".windsurfrules",
    ".github/copilot-instructions.md", ".cursor/rules", ".claude/rules", ".github/instructions",
    ".ai", ".agents/skills", ".claude/skills", ".claude/settings.json",
]
DOC_HINTS = re.compile(r"(prd|spec|architecture|decision|design|roadmap|requirement|onboarding)", re.I)
TICKET = re.compile(r"\b(?!(?:UTF|SHA|ISO|RFC|CVE)-)([A-Z][A-Z0-9]{1,9})-\d+\b")
PLACEHOLDER = re.compile(r"<(?!!--|https?://|mailto:|[^\s<>@]+@[^\s<>]+>|\s)(?!/?(?:br|details|summary|sub|sup|kbd|img|a)\b)[^<>\n]{2,400}>")
KIT_MARKER = "Clean Code Playbook Kit"
AGENTS_IMPORT = re.compile(r"@(\./)?AGENTS\.md")
# Inside `code`, <digest> or <path> is usually part of a command template, so only the
# kit's own placeholders count there. Outside code, every <placeholder> counts.
KIT_CODE_PLACEHOLDERS = {"<Scheme>", "<Destination>"}


def run(command: list[str], cwd: Path, timeout: int = 60) -> str | None:
    """Runs a read-only command; returns its output, or None if it isn't available."""
    if shutil.which(command[0]) is None:
        return None
    try:
        result = subprocess.run(command, cwd=cwd, capture_output=True, encoding="utf-8", errors="replace", timeout=timeout, check=False)
    except (OSError, subprocess.TimeoutExpired):
        return None
    return result.stdout if result.returncode == 0 else None


def read(path: Path) -> str:
    try:
        if path.suffix == ".swift" and path.stat().st_size > MAX_FILE_BYTES:
            return ""
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def walk(root: Path):
    """Yields every file under root, skipping build output, dependencies and agent folders."""
    for folder, dirs, files in os.walk(root):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS and not d.endswith((".xcodeproj", ".xcworkspace", ".xcassets", ".lproj")))
        for name in sorted(files):
            yield Path(folder) / name


def find_named(root: Path, name: str, into_projects: bool = False) -> list[Path]:
    """Finds files called name, skipping the same folders as walk()."""
    found = []
    for folder, dirs, files in os.walk(root):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS and (into_projects or not d.endswith((".xcodeproj", ".xcworkspace"))))
        found += [Path(folder) / f for f in files if f == name or (name.startswith("*") and f.endswith(name[1:]))]
    return sorted(found)


def rel(root: Path, path: Path) -> str:
    return path.relative_to(root).as_posix()


def project_files(root: Path) -> dict:
    found = {"xcodeproj": [], "xcworkspace": [], "packages": [], "xcodegen": [], "tuist": [], "tools": []}
    for folder, dirs, files in os.walk(root):
        here = Path(folder)
        for d in list(dirs):
            if d.endswith(".xcodeproj"):
                found["xcodeproj"].append(rel(root, here / d))
            elif d.endswith(".xcworkspace") and not folder.endswith(".xcodeproj"):
                found["xcworkspace"].append(rel(root, here / d))
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS and not d.endswith((".xcodeproj", ".xcworkspace"))]
        for name in files:
            if name == "Package.swift":
                found["packages"].append(rel(root, here / name))
            elif name == "project.yml" and here == root:
                found["xcodegen"].append(name)
            elif name in {"Project.swift", "Workspace.swift", "Tuist.swift"} and here == root:
                found["tuist"].append(name)
    for name in ["Makefile", "Brewfile", "Gemfile", "Mintfile", ".tool-versions", ".xcode-version", ".swift-version", "fastlane/Fastfile"]:
        if (root / name).exists():
            found["tools"].append(name)
    return found


def schemes(root: Path, files: dict) -> list[str]:
    names: list[str] = []
    container = None
    if files["xcworkspace"]:
        container = ["-workspace", files["xcworkspace"][0]]
    elif files["xcodeproj"]:
        container = ["-project", files["xcodeproj"][0]]
    if container:
        output = run(["xcodebuild", "-list", "-json", *container], root, timeout=90)
        if output:
            try:
                data = json.loads(output)
                section = data.get("workspace") or data.get("project") or {}
                names = list(section.get("schemes", []))
            except json.JSONDecodeError:
                names = []
    if not names:
        names += [path.stem for path in find_named(root, "*.xcscheme", into_projects=True)]
    if not names and files["xcodegen"]:
        text = read(root / "project.yml")
        block = re.search(r"^(schemes|targets):\n((?:[ \t]+.*\n|\n)+)", text, re.M)
        if block:
            names = re.findall(r"^  ([A-Za-z0-9_.-]+):", block.group(2), re.M)
    return sorted(dict.fromkeys(names))


def simulator(root: Path) -> str | None:
    output = run(["xcrun", "simctl", "list", "devices", "available", "-j"], root)
    if not output:
        return None
    try:
        devices = json.loads(output).get("devices", {})
    except json.JSONDecodeError:
        return None
    best = None
    for runtime, entries in devices.items():
        match = re.search(r"iOS-(\d+)-(\d+)", runtime)
        if not match:
            continue
        version = (int(match.group(1)), int(match.group(2)))
        for entry in entries:
            if entry.get("name", "").startswith("iPhone") and (best is None or version > best[0]):
                best = (version, entry["name"])
    return best[1] if best else None


def platforms(root: Path, files: dict) -> dict:
    found: dict[str, str] = {}
    for package in files["packages"]:
        text = read(root / package)
        for platform, version in re.findall(r"\.(iOS|macOS|watchOS|tvOS|visionOS)\(\s*(?:\.v|\")([\d_.]+)", text):
            found.setdefault(platform, version.replace("_", "."))
    sources = [root / "project.yml"] + [root / p / "project.pbxproj" for p in files["xcodeproj"]]
    keys = {
        "IPHONEOS_DEPLOYMENT_TARGET": "iOS", "MACOSX_DEPLOYMENT_TARGET": "macOS",
        "WATCHOS_DEPLOYMENT_TARGET": "watchOS", "TVOS_DEPLOYMENT_TARGET": "tvOS", "XROS_DEPLOYMENT_TARGET": "visionOS",
    }
    for source in sources:
        text = read(source)
        for key, platform in keys.items():
            match = re.search(key + r"\s*[:=]\s*\"?([\d.]+)", text)
            if match:
                found.setdefault(platform, match.group(1))
        for platform, version in re.findall(r"^\s*(iOS|macOS|watchOS|tvOS|visionOS):\s*\"?([\d.]+)", text, re.M):
            found.setdefault(platform, version)
    return found


def swift_settings(root: Path, files: dict) -> dict:
    settings: dict[str, str] = {}
    for package in files["packages"]:
        match = re.search(r"swift-tools-version:\s*([\d.]+)", read(root / package))
        if match:
            settings.setdefault("tools_version", match.group(1))
    sources = [root / "project.yml"] + [root / p / "project.pbxproj" for p in files["xcodeproj"]]
    for source in sources:
        text = read(source)
        for key in ["SWIFT_VERSION", "SWIFT_STRICT_CONCURRENCY", "SWIFT_TREAT_WARNINGS_AS_ERRORS"]:
            match = re.search(key + r"\s*[:=]\s*\"?([\w.]+)", text)
            if match:
                settings.setdefault(key, match.group(1))
    return settings


def make_targets(root: Path) -> list[str]:
    text = read(root / "Makefile")
    targets = re.findall(r"^([A-Za-z0-9][A-Za-z0-9_.-]*)\s*:(?!=)", text, re.M)
    return sorted(dict.fromkeys(t for t in targets if not t.startswith(".")))


def code(root: Path) -> dict:
    imports: Counter = Counter()
    patterns: Counter = Counter()
    doubles: Counter = Counter()
    todo_styles: Counter = Counter()
    risky: dict[str, Counter] = {name: Counter() for name in RISKY_AREAS}
    folders: Counter = Counter()
    swift_count = 0
    test_count = 0
    for path in walk(root):
        if path.suffix != ".swift" or path.name == "Package.swift":
            continue
        swift_count += 1
        if swift_count > MAX_SWIFT_FILES:
            break
        relative = rel(root, path)
        parts = relative.split("/")
        folders[module_root(parts)] += 1
        text = read(path)
        is_test = "Tests" in relative or "Test" in path.stem
        test_count += is_test
        for name in set(re.findall(r"^\s*(?:@testable\s+)?import\s+(\w+)", text, re.M)):
            if name in IMPORTS:
                imports[name] += 1
        patterns["@Observable"] += len(re.findall(r"@Observable\b", text))
        patterns["ObservableObject"] += len(re.findall(r"\bObservableObject\b", text))
        patterns["@Test"] += len(re.findall(r"@Test\b", text))
        patterns["test-prefixed functions"] += len(re.findall(r"func test\w*\(\)", text))
        patterns["force unwrap (rough)"] += len(re.findall(r"\w[!](?=[.\s)\],])", text)) if not is_test else 0
        if is_test:
            for prefix in re.findall(r"(?:class|struct|actor|enum)\s+(Mock|Fake|Stub|Spy|Dummy)[A-Z]\w*", text):
                doubles[prefix] += 1
        for comment in re.findall(r"//\s*(?:TODO|FIXME)[^\n]*", text):
            ticket = TICKET.search(comment)
            todo_styles[ticket.group(1) + "-123" if ticket else "no ticket"] += 1
        directory = "/".join(parts[:-1]) or "."
        for area, (pattern, _) in RISKY_AREAS.items():
            if not is_test and re.search(pattern, text):
                risky[area][directory] += 1
    return {
        "swift_files": swift_count,
        "test_files": test_count,
        "imports": dict(imports.most_common()),
        "patterns": {k: v for k, v in patterns.items() if v},
        "test_double_prefixes": dict(doubles.most_common()),
        "todo_styles": dict(todo_styles.most_common()),
        "code_map": [f for f, _ in folders.most_common(15)],
        "risky_areas": {
            area: {"what": RISKY_AREAS[area][1], "files": sum(c.values()), "folders": [f for f, _ in c.most_common(3)]}
            for area, c in risky.items() if c
        },
    }


def module_root(parts: list[str]) -> str:
    """The folder that names a module: Sources/<Module>, Tests/<Target>, or the first two levels."""
    folders = parts[:-1]
    for marker in ("Sources", "Tests"):
        if marker in folders:
            index = folders.index(marker)
            return "/".join(folders[: index + 2])
    return "/".join(folders[:2]) or "."


def dependencies(root: Path) -> list[str]:
    names: set[str] = set()
    for path in [root / "Package.resolved"] + list(root.glob("*.xcworkspace/xcshareddata/swiftpm/Package.resolved")) + list(root.glob("*.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved")):
        text = read(path)
        names.update(re.findall(r"\"identity\"\s*:\s*\"([^\"]+)\"", text))
    return sorted(names)


def rules_files(root: Path) -> list[dict]:
    found = []
    for name in RULES_FILES:
        path = root / name
        if path.exists():
            entry = {"path": name}
            if path.is_file():
                text = read(path)
                entry["lines"] = text.count("\n")
                entry["from_kit"] = KIT_MARKER in text
                entry["placeholders"] = len(placeholders(text))
            found.append(entry)
    for path in find_named(root, "AGENTS.md"):
        if path.parent != root:
            found.append({"path": rel(root, path), "lines": read(path).count("\n")})
    return found


def tooling(root: Path) -> dict:
    lint = {}
    for name in [".swiftlint.yml", ".swiftformat", ".swift-format", "Dangerfile.swift", "Dangerfile", ".github/PULL_REQUEST_TEMPLATE.md", ".github/pull_request_template.md"]:
        if (root / name).exists():
            lint[name] = "from the kit" if KIT_MARKER in read(root / name) else "the project's own"
    ci = [rel(root, p) for p in sorted((root / ".github" / "workflows").glob("*.y*ml"))] if (root / ".github" / "workflows").is_dir() else []
    for name in ["bitrise.yml", ".gitlab-ci.yml", "Jenkinsfile", "ci_scripts", "codemagic.yaml", "fastlane/Fastfile"]:
        if (root / name).exists():
            ci.append(name)
    return {"lint": lint, "ci": ci}


def docs(root: Path) -> dict:
    readme = root / "README.md"
    summary = ""
    if readme.exists():
        lines = [line.strip() for line in read(readme).splitlines()]
        title = next((line.lstrip("# ") for line in lines if line.startswith("#")), "")
        paragraph = next((line for line in lines if line and not line.startswith(("#", "!", "[", "<", "|", "`", "-", "*", ">"))), "")
        summary = (title + ": " + paragraph[:240]) if title and paragraph else (title or paragraph[:240])
    found = []
    seen = set()
    for folder in ["docs", "Docs", "documentation", ".ai/features"]:
        base = root / folder
        if base.is_dir():
            for path in sorted(base.rglob("*.md")):
                key = rel(root, path).lower()  # docs/ and Docs/ are one folder on macOS
                if key not in seen and (DOC_HINTS.search(path.name) or "adr" in path.parts or "features" in path.parts):
                    seen.add(key)
                    found.append(rel(root, path))
    for name in ["ROADMAP.md", "ARCHITECTURE.md", "CONTRIBUTING.md"]:
        if (root / name).exists():
            found.append(name)
    adr = next((f for f in ["docs/adr", "docs/decisions", "adr", "doc/adr"] if (root / f).is_dir()), None)
    features = next((f for f in ["docs/features", ".ai/features"] if (root / f).is_dir()), None)
    return {"readme_summary": summary, "docs": found[:25], "adr_folder": adr, "features_folder": features}


def git_facts(root: Path) -> dict:
    log = run(["git", "log", "--format=%s", "-n", "400"], root) or ""
    branches = run(["git", "branch", "-a", "--format=%(refname:short)"], root) or ""
    tickets = Counter(TICKET.findall(log + "\n" + branches))
    default = run(["git", "symbolic-ref", "--short", "refs/remotes/origin/HEAD"], root)
    return {
        "ticket_prefixes": dict(tickets.most_common(3)),
        "github_issue_refs": len(re.findall(r"#\d+", re.sub(r"\(#\d+\)$|^Merge pull request #\d+", "", log, flags=re.M))),
        "default_branch": default.strip().split("/", 1)[-1] if default else None,
        "commits_read": len(log.splitlines()),
    }


def propose(facts: dict) -> dict:
    """Turns facts into proposed answers for the interview. Every one is a guess to confirm."""
    files, code_facts, makes = facts["project"], facts["code"], facts["make_targets"]
    plats = facts["platforms"]
    if "iOS" in plats or not plats:
        destination = f"platform=iOS Simulator,name={facts['simulator'] or 'iPhone 16'}"
    elif "macOS" in plats:
        destination = "platform=macOS"
    elif "visionOS" in plats:
        destination = "platform=visionOS Simulator,name=Apple Vision Pro"
    else:
        destination = "<Destination>"  # tvOS, watchOS: ask; --check catches it if nobody answers
    flag, container = "", ""
    if files["xcworkspace"]:
        flag, container = "-workspace", files["xcworkspace"][0]
    elif files["xcodeproj"]:
        flag, container = "-project", files["xcodeproj"][0]
    # The app's scheme usually has the project's name; otherwise take the first that isn't a test scheme.
    names = sorted(facts["schemes"], key=lambda s: (s != Path(container).stem, s.endswith("Tests")))
    scheme = shlex.quote(names[0]) if names else "<Scheme>"
    container = f"{flag} {shlex.quote(container)} " if container else ""
    commands = {}
    for kind in ["build", "test", "lint", "format"]:
        skipped = "-fix" if kind == "lint" else "-check"  # lint-fix edits files, format-check doesn't format
        target = next((t for t in makes if t == kind or (t.startswith(kind + "-") and not t.startswith(kind + skipped))), None)
        if target:
            commands[kind] = f"make {target}"
    if files["xcodegen"]:
        commands.setdefault("generate", "make generate" if "generate" in makes else "xcodegen generate")
    # swift build targets the Mac, so a package that doesn't list macOS gets xcodebuild.
    not_for_mac = files["packages"] and not files["tuist"] and plats and "macOS" not in plats
    if files["xcodeproj"] or files["xcworkspace"] or files["xcodegen"] or not_for_mac:
        commands.setdefault("build", f"xcodebuild {container}-scheme {scheme} -destination '{destination}' build")
        commands.setdefault("test", f"xcodebuild {container}-scheme {scheme} -destination '{destination}' test")
    elif files["tuist"]:
        commands.setdefault("generate", "tuist generate")  # then scan again: the workspace exists
    elif files["packages"]:
        commands.setdefault("build", "swift build")
        commands.setdefault("test", "swift test")
    commands.setdefault("lint", "swiftlint --strict")
    commands.setdefault("format", "swiftformat on changed files before committing")

    doubles = code_facts["test_double_prefixes"]
    double_prefix = max(doubles, key=doubles.get) if doubles else "Fake"
    tickets = facts["git"]["ticket_prefixes"]
    common = max(tickets, key=tickets.get) if tickets else None
    if common and tickets[common] >= 5:
        ticket = common + "-123"
    elif facts["git"]["github_issue_refs"] >= 5:
        ticket = "#123 (GitHub issues)"
    else:
        ticket = "ABC-123 (no ticket references found in git history)"
    imports, patterns = code_facts["imports"], code_facts["patterns"]
    tests = "Swift Testing" if imports.get("Testing", 0) >= imports.get("XCTest", 0) and (imports.get("Testing") or not imports.get("XCTest")) else "XCTest"
    observable, legacy = patterns.get("@Observable", 0), patterns.get("ObservableObject", 0)
    too_old = any(int(v.split(".")[0]) < OBSERVATION_MINIMUM[p] for p, v in plats.items())
    if observable > legacy or (observable == legacy and not too_old):
        state = "@Observable"
    elif too_old:
        state = "ObservableObject (@Observable needs iOS 17 or macOS 14)"
    else:
        state = "ObservableObject (migration: skill observable-migration)"
    ui = [name for name in ["SwiftUI", "UIKit", "AppKit"] if imports.get(name)]
    areas = sorted(code_facts["risky_areas"].items(), key=lambda kv: -kv[1]["files"])
    return {
        "app": facts["docs"]["readme_summary"] or "<what it does, in one sentence>",
        "platforms": ", ".join(f"{p} {v}+" for p, v in sorted(plats.items())) or "unknown",
        "ui": ", ".join(ui) or "unknown",
        "commands": commands,
        "code_map": code_facts["code_map"][:8],
        "test_framework": tests,
        "test_double_prefix": double_prefix,
        "ui_state": state,
        "ticket_format": ticket,
        "adr_folder": facts["docs"]["adr_folder"] or "docs/adr",
        "features_folder": facts["docs"]["features_folder"] or "docs/features",
        "risky_areas": [f"{name} ({info['what']}): {', '.join(info['folders'])}" for name, info in areas[:5]],
    }


def scan(root: Path) -> dict:
    files = project_files(root)
    facts = {
        "root": str(root),
        "project": files,
        "schemes": schemes(root, files),
        "simulator": simulator(root),
        "platforms": platforms(root, files),
        "swift": swift_settings(root, files),
        "make_targets": make_targets(root),
        "code": code(root),
        "dependencies": dependencies(root),
        "rules_files": rules_files(root),
        "tooling": tooling(root),
        "docs": docs(root),
        "git": git_facts(root),
    }
    facts["proposed"] = propose(facts)
    return facts


def bullet(items) -> str:
    items = list(items)
    return "\n".join(f"- {item}" for item in items) if items else "- (none found)"


def report(facts: dict) -> str:
    p, c = facts["proposed"], facts["code"]
    files = facts["project"]
    out = [f"# Project scan: {facts['root']}", ""]
    out += ["## Project", bullet(
        [f"{kind}: {', '.join(v)}" for kind, v in files.items() if v]
        + [f"Schemes: {', '.join(facts['schemes']) or 'none found'}",
           f"Platforms: {p['platforms']}",
           f"Swift: {', '.join(f'{k} {v}' for k, v in facts['swift'].items()) or 'unknown'}",
           f"Make targets: {', '.join(facts['make_targets']) or 'none'}",
           f"Dependencies: {', '.join(facts['dependencies']) or 'none resolved'}"]), ""]
    out += ["## Code", bullet(
        [f"{c['swift_files']} Swift files, {c['test_files']} of them tests" + (f" (stopped at {MAX_SWIFT_FILES}: results are partial)" if c["swift_files"] > MAX_SWIFT_FILES else ""),
         f"Imports: {', '.join(f'{k} ({v})' for k, v in c['imports'].items()) or 'none'}",
         f"Patterns: {', '.join(f'{k} ({v})' for k, v in c['patterns'].items()) or 'none'}",
         f"Test double prefixes: {', '.join(f'{k} ({v})' for k, v in c['test_double_prefixes'].items()) or 'none'}",
         f"TODO styles: {', '.join(f'{k} ({v})' for k, v in c['todo_styles'].items()) or 'none'}"]), ""]
    out += ["## Risky areas (signals in code, not conclusions)", bullet(p["risky_areas"]), ""]
    out += ["## Agent rules already here", bullet(
        f"{r['path']}" + (f" ({r['lines']} lines" + (", from the kit" if r.get("from_kit") else "") + (f", {r['placeholders']} placeholders left" if r.get("placeholders") else "") + ")" if "lines" in r else "")
        for r in facts["rules_files"]), ""]
    out += ["## Tooling", bullet([f"{k}: {v}" for k, v in facts["tooling"]["lint"].items()] + [f"CI: {', '.join(facts['tooling']['ci']) or 'none found'}"]), ""]
    out += ["## Docs", bullet([f"README: {facts['docs']['readme_summary'] or 'none'}"] + facts["docs"]["docs"]), ""]
    g = facts["git"]
    out += ["## Git", bullet([f"Ticket prefixes in {g['commits_read']} commits and branches: {', '.join(f'{k} ({v})' for k, v in g['ticket_prefixes'].items()) or 'none'}",
                              f"GitHub issue references: {g['github_issue_refs']}",
                              f"Default branch: {g['default_branch'] or 'unknown'}"]), ""]
    out += ["## Proposed answers (confirm each one)", bullet(
        [f"App: {p['app']}", f"UI: {p['ui']}"]
        + [f"Command, {k}: `{v}`" for k, v in p["commands"].items()]
        + [f"Code map: {', '.join(f'`{m}/`' for m in p['code_map'])}",
           f"Tests: {p['test_framework']}, doubles prefixed `{p['test_double_prefix']}`",
           f"UI state: {p['ui_state']}", f"Tickets: {p['ticket_format']}",
           f"ADRs: `{p['adr_folder']}/`", f"Feature docs: `{p['features_folder']}/`"]), ""]
    return "\n".join(out)


def placeholders(text: str) -> list[str]:
    found = []
    for line in strip_comments(text).splitlines():
        spans = re.findall(r"`[^`]*`", line)
        found += PLACEHOLDER.findall(re.sub(r"`[^`]*`", "", line))
        found += [p for span in spans for p in PLACEHOLDER.findall(span) if p in KIT_CODE_PLACEHOLDERS]
    return found


def path_exists(root: Path, base: Path, candidate: str) -> bool:
    """True if the path exists next to the rules file, at the root, or up to 2 folders down."""
    if (base / candidate).exists() or (root / candidate).exists():
        return True
    try:
        return any(any(root.glob(prefix + candidate)) for prefix in ("", "*/", "*/*/"))
    except (ValueError, NotImplementedError):
        return False


def strip_comments(text: str) -> str:
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    return re.sub(r"```.*?```", "", text, flags=re.S)


def check(root: Path) -> int:
    problems: list[str] = []
    unchecked: list[str] = []
    agents = find_named(root, "AGENTS.md")
    spaced_folders = tuple(p.name + "/" for p in root.iterdir() if " " in p.name and p.is_dir())
    if not (root / "AGENTS.md").exists():
        problems.append("AGENTS.md: missing at the project root")
    for path in agents:
        text = read(path)
        name = rel(root, path)
        for found in placeholders(text):
            problems.append(f"{name}: placeholder left: {found}")
        # Paths inside a placeholder are examples, and NNN-title.md is a naming pattern.
        rules = PLACEHOLDER.sub("…", strip_comments(text))
        never_edit = " ".join(re.findall(r"Never edit:.*", rules))
        # A span with a space is a command, unless it starts with a folder like `My App/`.
        spaced = [s for s in re.findall(r"`([^`\n]+)`", rules) if s.startswith(spaced_folders) and "*" not in s and " -" not in s]
        for target in re.findall(r"`([^`\s<>*]+/[^`\s<>*]*)`", rules) + spaced:
            if re.match(r"^[a-z]+:", target) or target.startswith(("-", "$", "~")) or re.search(r"N{3}|X{3}|\{|…|\.\.\.", target):
                continue
            candidate = target.rstrip("/")
            first = candidate.split("/")[0]
            if not (target.endswith("/") or Path(candidate).suffix or not first[:1].islower() or (root / first).exists()):
                unchecked.append(target)  # `origin/main` and `application/json` aren't paths
                continue
            if candidate == "docs/adr":
                continue  # skill adr creates it with the first decision
            if not path_exists(root, path.parent, candidate):
                if f"`{target}`" in never_edit:
                    unchecked.append(target)  # generated files are often missing from a fresh checkout
                else:
                    problems.append(f"{name}: path doesn't exist: {target}")
        if path.parent == root and text.count("\n") > 60:
            problems.append(f"{name}: {text.count(chr(10))} lines (keep the root file at 60 or fewer)")
        if path.parent != root:
            claude = path.parent / "CLAUDE.md"
            if not claude.exists() or not (claude.samefile(path) or AGENTS_IMPORT.search(read(claude))):
                problems.append(f"{name}: no CLAUDE.md with @AGENTS.md next to it, so Claude Code won't read it")
            root_text = read(root / "AGENTS.md")
            if rel(root, path) not in root_text and rel(root, path.parent) not in root_text:
                problems.append(f"{name}: not mentioned in the root AGENTS.md, so agents may not know it exists")
    claude = root / "CLAUDE.md"
    if (root / "AGENTS.md").exists() and claude.exists() and not (claude.samefile(root / "AGENTS.md") or AGENTS_IMPORT.search(read(claude))):
        problems.append("CLAUDE.md: doesn't import @AGENTS.md, so Claude Code won't read AGENTS.md")
    if (root / "AGENTS.playbook.md").exists():
        problems.append("AGENTS.playbook.md: still here; merge it into AGENTS.md, then delete it")
    if unchecked:
        print(f"Not checked (maybe not paths, or not generated yet): {', '.join(dict.fromkeys(unchecked))}")
    if problems:
        print("\n".join(problems))
        print(f"\n{len(problems)} problem(s) found.")
        return 1
    print(f"OK: {len(agents)} AGENTS.md file(s), no placeholders, every checked path exists.")
    return 0


def main(argv: list[str]) -> int:
    args = [a for a in argv[1:] if not a.startswith("--")]
    flags = {a for a in argv[1:] if a.startswith("--")}
    if flags - {"--json", "--check", "--help"} or len(args) > 1 or "--help" in flags:
        print(__doc__)
        return 0 if "--help" in flags else 2
    root = Path(args[0] if args else ".").resolve()
    if not root.is_dir():
        print(f"Not a directory: {root}", file=sys.stderr)
        return 2
    if "--check" in flags:
        return check(root)
    facts = scan(root)
    print(json.dumps(facts, indent=2) if "--json" in flags else report(facts))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
