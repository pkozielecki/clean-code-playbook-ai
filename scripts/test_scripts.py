#!/usr/bin/env python3
"""Tests the scripts that ship inside skills: scan_project.py, mutation-check.sh and churn.sh.

Usage: python3 scripts/test_scripts.py

Runs on Linux and macOS with Python 3.9+, no Swift toolchain needed.
See fixtures/EXPECTED.md (Setup scan) for what the scan must find in the fixture.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import check_reference_app  # noqa: E402

SCAN = ROOT / "skills" / "project-setup" / "scripts" / "scan_project.py"
MUTATE = ROOT / "skills" / "prove" / "scripts" / "mutation-check.sh"
CHURN = ROOT / "skills" / "test-strategy" / "scripts" / "churn.sh"
FIXTURE = ROOT / "fixtures" / "SampleApp"


def scan(*args: str) -> subprocess.CompletedProcess:
    return subprocess.run([sys.executable, str(SCAN), *args], capture_output=True, text=True, check=False)


def git(folder: str, *args: str, stdin: bytes = b"") -> str:
    identity = ["-c", "user.name=Test", "-c", "user.email=test@example.com", "-c", "commit.gpgsign=false"]
    result = subprocess.run(["git", *identity, *args], cwd=folder, input=stdin, capture_output=True, check=True)
    return result.stdout.decode().strip()


class ScanFixtureTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        result = scan(str(FIXTURE), "--json")
        assert result.returncode == 0, result.stderr
        cls.facts = json.loads(result.stdout)

    def test_scan_findsEveryModule_asTheCodeMap(self):
        for module in ["Sources/Checkout", "Sources/Core", "Sources/Loyalty", "Sources/Storage"]:
            self.assertIn(module, self.facts["code"]["code_map"])

    def test_scan_findsKeychainAndNetworking_asRiskyAreas(self):
        risky = self.facts["code"]["risky_areas"]
        self.assertEqual(risky["secrets"]["folders"], ["Sources/Storage"])
        self.assertEqual(risky["networking"]["folders"], ["Sources/Checkout"])

    def test_scan_proposesTheProjectsOwnAnswers_notTheBooksDefaults(self):
        proposed = self.facts["proposed"]
        self.assertEqual(proposed["test_double_prefix"], "Mock")
        self.assertEqual(proposed["commands"]["test"], "swift test")
        self.assertIn("iOS 17", proposed["platforms"])
        self.assertIn("macOS 14", proposed["platforms"])

    def test_scan_markdownReport_listsProposedAnswers(self):
        result = scan(str(FIXTURE))
        self.assertEqual(result.returncode, 0)
        self.assertIn("## Proposed answers", result.stdout)

    def test_scan_belowIOS17_proposesObservableObject(self):
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, "Package.swift").write_text("// swift-tools-version: 5.9\nplatforms: [.iOS(.v15)]\n")
            proposed = json.loads(scan(folder, "--json").stdout)["proposed"]
        self.assertTrue(proposed["ui_state"].startswith("ObservableObject"), proposed["ui_state"])

    def test_scan_withAProjectNamedWithSpaces_quotesItInCommands(self):
        with tempfile.TemporaryDirectory() as folder:
            project = Path(folder, "My App.xcodeproj")
            (project / "xcshareddata" / "xcschemes").mkdir(parents=True)
            for scheme in ["AlphaTests", "My App"]:
                (project / "xcshareddata" / "xcschemes" / f"{scheme}.xcscheme").write_text("")
            (project / "project.pbxproj").write_text("MACOSX_DEPLOYMENT_TARGET = 14.0;\n" + " " * 400_000)
            command = json.loads(scan(folder, "--json").stdout)["proposed"]["commands"]["build"]
        self.assertIn("-project 'My App.xcodeproj' -scheme 'My App' -destination 'platform=macOS'", command)

    def test_scan_withAPackageForIOSOnly_proposesXcodebuild(self):
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, "Package.swift").write_text("// swift-tools-version: 6.0\nplatforms: [.iOS(.v17)]\n")
            command = json.loads(scan(folder, "--json").stdout)["proposed"]["commands"]["build"]
        self.assertTrue(command.startswith("xcodebuild -scheme <Scheme> -destination 'platform=iOS Simulator"), command)

    def test_scan_withFixAndCheckMakeTargets_proposesNeither(self):
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, "Makefile").write_text("lint-fix:\nformat-check:\ntest-unit:\n")
            commands = json.loads(scan(folder, "--json").stdout)["proposed"]["commands"]
        self.assertEqual(commands["lint"], "swiftlint --strict")
        self.assertNotIn("make", commands["format"])
        self.assertEqual(commands["test"], "make test-unit")

    @unittest.skipIf(shutil.which("git") is None, "needs git")
    def test_scan_withACommitMessageThatIsNotUTF8_stillReports(self):
        with tempfile.TemporaryDirectory() as folder:
            git(folder, "init", "-q")
            # git commit would re-encode the message, so write the commit object directly.
            tree = git(folder, "write-tree").encode()
            who = b"Test <test@example.com> 1700000000 +0000"
            message = b"tree " + tree + b"\nauthor " + who + b"\ncommitter " + who + b"\n\nPoprawka \xb3\n"
            git(folder, "reset", "-q", git(folder, "hash-object", "-t", "commit", "-w", "--stdin", stdin=message))
            result = scan(folder)
        self.assertEqual(result.returncode, 0, result.stderr)


class CheckModeTests(unittest.TestCase):
    def setUp(self):
        self.project = Path(tempfile.mkdtemp())
        (self.project / "Sources" / "Storage").mkdir(parents=True)

    def tearDown(self):
        shutil.rmtree(self.project)

    def test_check_withTheKitsTemplate_reportsPlaceholders(self):
        shutil.copy(ROOT / "AGENTS.md", self.project / "AGENTS.md")
        result = scan(str(self.project), "--check")
        self.assertEqual(result.returncode, 1)
        self.assertIn("placeholder left: <Scheme>", result.stdout)
        # Example paths inside a placeholder and the NNN-title.md naming pattern aren't paths to check.
        self.assertNotIn("path doesn't exist: Packages/Core/", result.stdout)
        self.assertNotIn("NNN-title.md", result.stdout)

    def test_check_withFilledRules_passes(self):
        (self.project / "AGENTS.md").write_text("# Rules\n- Storage rules: `Sources/Storage/AGENTS.md`\n- Code: `Sources/`\n")
        (self.project / "Sources" / "Storage" / "AGENTS.md").write_text("# Storage\n- Never write on open.\n")
        (self.project / "Sources" / "Storage" / "CLAUDE.md").write_text("@AGENTS.md\n")
        result = scan(str(self.project), "--check")
        self.assertEqual(result.returncode, 0, result.stdout)

    def test_check_withAreaFileMissingClaudeMdAndPointer_reportsBoth(self):
        (self.project / "AGENTS.md").write_text("# Rules\n")
        (self.project / "Sources" / "Storage" / "AGENTS.md").write_text("# Storage\n")
        result = scan(str(self.project), "--check")
        self.assertEqual(result.returncode, 1)
        self.assertIn("no CLAUDE.md", result.stdout)
        self.assertIn("not mentioned in the root AGENTS.md", result.stdout)

    def test_check_withCommandTemplatesAndModuleRelativePaths_passes(self):
        (self.project / "App" / "Editor").mkdir(parents=True)
        (self.project / "AGENTS.md").write_text("# Rules\n- Pull: `docker pull app@sha256:<digest>`\n- Editor code: `Editor/`\n- More: `.ai/…`\n- Features: `Features/<Feature>/Sources/`\n")
        result = scan(str(self.project), "--check")
        self.assertEqual(result.returncode, 0, result.stdout)

    def test_check_withMissingPath_reportsIt(self):
        (self.project / "AGENTS.md").write_text("# Rules\n- Code: `Sources/Networking/`\n")
        result = scan(str(self.project), "--check")
        self.assertEqual(result.returncode, 1)
        self.assertIn("path doesn't exist: Sources/Networking/", result.stdout)

    def test_check_withBranchesMimeTypesLinksAndNoADRFolder_passes(self):
        (self.project / "AGENTS.md").write_text(
            "# Rules\n- Base: `origin/main`, body: `application/json`\n- Docs: <https://example.com/a>\n- Decisions: `docs/adr/`\n"
        )
        result = scan(str(self.project), "--check")
        self.assertEqual(result.returncode, 0, result.stdout)

    def test_check_withLowerCaseTargetsThatMayNotBePaths_namesThem(self):
        (self.project / "AGENTS.md").write_text("# Rules\n- Shared: `modules/Checkout`\n")
        result = scan(str(self.project), "--check")
        self.assertIn("Not checked (maybe not paths, or not generated yet): modules/Checkout", result.stdout)

    def test_check_withARootClaudeMdThatIgnoresAgentsMd_reportsIt(self):
        (self.project / "AGENTS.md").write_text("# Rules\n")
        (self.project / "CLAUDE.md").write_text("# Mine\n")
        result = scan(str(self.project), "--check")
        self.assertEqual(result.returncode, 1)
        self.assertIn("CLAUDE.md: doesn't import @AGENTS.md", result.stdout)
        for line in ["@AGENTS.md", "@./AGENTS.md"]:
            (self.project / "CLAUDE.md").write_text(f"{line}\n\n# Mine\n")
            self.assertEqual(scan(str(self.project), "--check").returncode, 0, line)

    def test_check_withAMissingNeverEditPath_namesItWithoutFailing(self):
        (self.project / "AGENTS.md").write_text("# Rules\n- Never edit: `App.xcodeproj/`\n- Code: `Gone/`\n")
        result = scan(str(self.project), "--check")
        self.assertIn("not generated yet): App.xcodeproj/", result.stdout)
        self.assertNotIn("path doesn't exist: App.xcodeproj/", result.stdout)
        self.assertIn("path doesn't exist: Gone/", result.stdout)

    def test_check_withAFolderNamedWithSpaces_checksItsPathsButNotCommands(self):
        (self.project / "My App" / "Features").mkdir(parents=True)
        (self.project / "AGENTS.md").write_text("# Rules\n- `My App/Features/`, `My App/Gone/`\n- Test: `Sources/test.sh --fast`\n")
        result = scan(str(self.project), "--check")
        self.assertIn("path doesn't exist: My App/Gone/", result.stdout)
        self.assertIn("1 problem(s) found", result.stdout)

    def test_check_withTheAreaTemplateUnfilled_reportsEveryPlaceholder(self):
        area = self.project / "Sources" / "Storage"
        (self.project / "AGENTS.md").write_text("# Rules\n- Storage rules: `Sources/Storage/AGENTS.md`\n")
        shutil.copy(ROOT / "skills" / "project-setup" / "assets" / "area-AGENTS.md", area / "AGENTS.md")
        (area / "CLAUDE.md").write_text("@AGENTS.md\n")
        result = scan(str(self.project), "--check")
        self.assertEqual(result.stdout.count("placeholder left"), 5, result.stdout)

    def test_check_withClaudeMdSymlinkedToAgentsMd_passes(self):
        area = self.project / "Sources" / "Storage"
        (self.project / "AGENTS.md").write_text("# Rules\n- Storage rules: `Sources/Storage/AGENTS.md`\n")
        (area / "AGENTS.md").write_text("# Storage\n- Never write on open.\n")
        (area / "CLAUDE.md").symlink_to("AGENTS.md")
        result = scan(str(self.project), "--check")
        self.assertEqual(result.returncode, 0, result.stdout)


@unittest.skipIf(shutil.which("bash") is None, "needs bash")
class MutationCheckTests(unittest.TestCase):
    def setUp(self):
        self.project = Path(tempfile.mkdtemp())
        self.source = self.project / "rules.py"
        self.source.write_text("def discount(total, first):\n    if first:\n        return total * 0.9\n    return total\n")
        (self.project / "strong_test.py").write_text(
            "import sys\nfrom rules import discount\n"
            "if discount(100, True) != 90 or discount(100, False) != 100:\n    sys.exit(\"Test case 'discount' failed\")\n"
        )
        (self.project / "weak_test.py").write_text("from rules import discount\nassert discount(100, True) >= 0\n")
        self.original = self.source.read_text()

    def tearDown(self):
        shutil.rmtree(self.project)

    def mutate(self, text: str, replacement: str, test: str) -> subprocess.CompletedProcess:
        return self.mutate_running(text, replacement, [sys.executable, test])

    def mutate_running(self, text: str, replacement: str, command: list, **env: str) -> subprocess.CompletedProcess:
        return subprocess.run(
            ["bash", str(MUTATE), "rules.py", text, replacement, "--", *command],
            cwd=self.project, capture_output=True, text=True, check=False, env={**os.environ, **env},
        )

    def test_mutation_withAStrongTest_isCaughtAndRestored(self):
        result = self.mutate("if first:", "if not first:", "strong_test.py")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("CAUGHT", result.stdout)
        self.assertEqual(self.source.read_text(), self.original)

    def test_mutation_withAWeakTest_isNotCaughtAndRestored(self):
        result = self.mutate("if first:", "if not first:", "weak_test.py")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("NOT CAUGHT", result.stdout)
        self.assertEqual(self.source.read_text(), self.original)

    def test_mutation_whenPassingOutputSaysFailed_isStillNotCaught(self):
        output = "Compiling App failedLogin.swift\nTest case 'Login/retry_whenLoad_failed()' passed on 'iPhone' (0.1 seconds)\n✘ Test sync() passed after 0.001 seconds with 1 known issue."
        result = self.mutate_running("if first:", "if not first:", ["echo", output])
        self.assertEqual(result.returncode, 1, result.stdout)

    def test_mutation_withTextFoundTwice_changesNothing(self):
        result = self.mutate("return", "yield", "strong_test.py")
        self.assertEqual(result.returncode, 2)
        self.assertEqual(self.source.read_text(), self.original)

    def test_mutation_whenNoTestCouldRun_isNeverReportedAsCaught(self):
        commands = {
            "mistyped command": ["swfit", "test"],
            "command that always fails": ["false"],
            "build failure": ["bash", "-c", "echo 'a.swift:1:1: error: x'; echo '** TEST FAILED **'; exit 65"],
            "filter that matches nothing": ["bash", "-c", "echo 'No matching test cases were run'"],
        }
        # These pass on the original code, so only the output tells what happened.
        only_when_mutated = {
            "build failure through xcbeautify": "echo '[x] /repo/D.swift:1:4: cannot find y in scope'; exit 65",
            "failure that names no test": "echo 'make: *** [test] Error 65'; exit 2",
            "test failure lost in a pipe": "echo '    ✖ total_forGold, expected 3' | cat",
            "build failure lost in a pipe": "echo '❌ /repo/D.swift:1:4: cannot find y in scope' | cat",
        }
        commands.update({name: ["bash", "-c", f"grep -q 'if first' rules.py && exit 0; {script}"] for name, script in only_when_mutated.items()})
        for name, command in commands.items():
            with self.subTest(name):
                result = self.mutate_running("if first:", "if not first:", command)
                self.assertEqual(result.returncode, 2, result.stdout)
                self.assertEqual(self.source.read_text(), self.original)

    def test_mutation_withoutABackup_changesNothing(self):
        result = self.mutate_running("if first:", "if not first:", ["false"], TMPDIR="/nonexistent")
        self.assertEqual(result.returncode, 2)
        self.assertEqual(self.source.read_text(), self.original)

    def test_mutation_whenAFormatterNamesTheFailingTest_isCaught(self):
        for line in ["    ✖ total_forGold (0.001 seconds) 1 issue(s)", "Executed 3 tests, with 1 failure (0 unexpected) in 0.1 seconds", "error: Exited with unexpected signal code 5"]:
            with self.subTest(line):
                command = ["bash", "-c", f"grep -q 'if first' rules.py && exit 0; echo '{line}'; exit 65"]
                result = self.mutate_running("if first:", "if not first:", command)
                self.assertEqual(result.returncode, 0, result.stdout)
                self.assertIn(line.strip(), result.stdout)


@unittest.skipIf(shutil.which("bash") is None or shutil.which("git") is None, "needs bash and git")
class ChurnTests(unittest.TestCase):
    def churn(self, folder: Path) -> subprocess.CompletedProcess:
        return subprocess.run(["bash", str(CHURN)], cwd=folder, capture_output=True, text=True, check=False)

    def test_churn_ranksByChanges_andRefusesAShallowClone(self):
        with tempfile.TemporaryDirectory() as folder:
            repo, shallow = Path(folder, "repo"), Path(folder, "shallow")
            repo.mkdir()
            git(str(repo), "init", "-q")
            (repo / "Quiet.swift").write_text("")
            for change in ["1", "2", "3"]:
                (repo / "Busy.swift").write_text(change)
                git(str(repo), "add", "-A")
                git(str(repo), "commit", "-q", "-m", change)
            self.assertEqual(self.churn(repo).stdout.split(), ["3", "Busy.swift", "1", "Quiet.swift"])
            git(folder, "clone", "-q", "--depth", "1", repo.as_uri(), str(shallow))
            result = self.churn(shallow)
        self.assertEqual(result.returncode, 1)
        self.assertIn("shallow clone", result.stderr)


class ReferenceAppTests(unittest.TestCase):
    def problems(self, file: str = "", old: str = "", new: str = "") -> list[str]:
        """Checks a copy of the app, with one piece of text replaced."""
        with tempfile.TemporaryDirectory() as folder:
            app = Path(folder, "ReferenceApp")
            shutil.copytree(check_reference_app.APP, app, ignore=shutil.ignore_patterns(".build"))
            if file:
                text = (app / file).read_text()
                self.assertIn(old, text)
                (app / file).write_text(text.replace(old, new, 1))
            return check_reference_app.check(app)

    def test_referenceApp_asShipped_followsItsRules(self):
        self.assertEqual(self.problems(), [])

    def test_referenceApp_whenARuleIsBroken_isReported(self):
        broken = [
            ("Sources/Loyalty/LoyaltyView.swift", "import SwiftUI", "import Checkout\nimport SwiftUI", "may not depend on"),
            ("Package.swift", '"BasketAPI", dependencies: ["Core"', '"BasketAPI", dependencies: ["Core", "BasketStorage"', "may not"),
            ("Sources/Checkout/CheckoutViewModel.swift", "@Observable\nfinal class", "@Observable\npublic final class", "public"),
            ("Sources/Checkout/CheckoutViewModel.swift", "    enum Phase", "    package enum Phase", "public"),
            ("Sources/Checkout/CheckoutFactory.swift", "    @MainActor", "    public static let version = 1\n\n    @MainActor", "nothing else"),
            ("Sources/Checkout/CheckoutViewModel.swift", "import Core", "@preconcurrency import Loyalty", "may not"),
            ("Sources/Core/Basket.swift", "import Foundation", "import BasketAPI", "Core (Core) may not"),
            ("Sources/Checkout/CheckoutTexts.swift", "extension BasketLoadError", "@MainActor public enum Texts {}\nextension BasketLoadError", "public"),
            ("Package.swift", '.target(name: "Loyalty")', '.target(name: "Loyalty", dependencies: ["Core"])', "declared but not imported"),
            ("docs/features/basket.md", "- `total_forEmptyBasket_isZero`\n", "", "a test with no acceptance criterion"),
            ("Tests/CoreTests/BasketTests.swift", "@Test func total_forEmpty", "// @Test func total_forEmpty", "with no test"),
            ("Tests/CoreTests/BasketTests.swift", "@Test func total_forEmpty", "@Test(.disabled()) func total_forEmpty", "never run"),
            ("Tests/CoreTests/BasketTests.swift", "struct BasketTests", "@Suite(.disabled()) struct BasketTests", "never run"),
            ("Tests/BasketAPITests/RemoteBasketLoaderTests.swift", "keepsBasketLoadingContract(sut)", "true", "contract"),
            ("docs/adr/001-modules-point-down.md", "ADR-001", "ADR-009", "doesn't exist"),
            ("AGENTS.md", "- Force unwrap,", "- Sometimes force unwrap,", "rules differ"),
            ("Sources/BasketStorage/OfflineBasketLoader.swift", "adr/002-", "adr/009-", "doesn't exist"),
        ]
        for file, old, new, expected in broken:
            with self.subTest(file=file, new=new):
                self.assertIn(expected, " ".join(self.problems(file, old, new)))


if __name__ == "__main__":
    unittest.main(verbosity=2)
