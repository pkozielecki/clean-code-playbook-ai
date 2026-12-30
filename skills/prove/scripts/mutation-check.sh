#!/usr/bin/env bash
# Break it on purpose: change one piece of text in a source file, run the tests,
# report whether any test failed, and put the file back.
# Part of the prove skill in Clean Code Playbook Kit 0.1.0.
#
# Usage: mutation-check.sh FILE 'exact text' 'replacement' -- TEST COMMAND...
#
#   mutation-check.sh Sources/Checkout/DiscountRules.swift 'if order.isFirst' 'if !order.isFirst' \
#     -- swift test --filter DiscountRulesTests
#
# The text must occur exactly once in FILE, or nothing changes and the script stops.
# Exit codes: 0 CAUGHT (a test failed), 1 NOT CAUGHT (every test passed with the code
# broken), 2 could not run (bad arguments, text not found once, the mutation broke the build,
# no tests ran, the output names no failing test, or the command fails on the original code too).
# The file is restored from a copy on exit, even after Ctrl-C.

set -uo pipefail

usage() {
    sed -n '2,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

if [[ $# -lt 5 || "$4" != "--" ]]; then
    usage >&2
    exit 2
fi

file="$1"
from="$2"
to="$3"
shift 4

if [[ ! -f "$file" ]]; then
    echo "No such file: $file" >&2
    exit 2
fi
if [[ "$from" == "$to" ]]; then
    echo "The replacement is the same as the text: nothing would change." >&2
    exit 2
fi

if ! backup="$(mktemp "${TMPDIR:-/tmp}/mutation-check.XXXXXX")" \
    || ! log="$(mktemp "${TMPDIR:-/tmp}/mutation-check-log.XXXXXX")" \
    || ! cp -p "$file" "$backup" || ! cmp -s "$file" "$backup"; then
    echo "Could not back up $file, so nothing was changed. Check TMPDIR and free disk space." >&2
    exit 2
fi

# shellcheck disable=SC2329 # called by the EXIT trap
restore() {
    cp -p "$backup" "$file"
    if ! cmp -s "$backup" "$file"; then
        echo "WARNING: could not restore $file. The original is in $backup." >&2
        return
    fi
    rm -f "$backup" "$log"
}
trap restore EXIT
trap 'exit 130' INT TERM

if ! MUTATION_FILE="$file" MUTATION_FROM="$from" MUTATION_TO="$to" python3 -I - <<'PY'
import os
import sys

path = os.environ["MUTATION_FILE"]
old = os.environ["MUTATION_FROM"]
new = os.environ["MUTATION_TO"]
with open(path, encoding="utf-8") as handle:
    text = handle.read()
count = text.count(old)
if count != 1:
    sys.exit(f"The text occurs {count} times in {path}, not once. Make it longer so it's unique.")
with open(path, "w", encoding="utf-8") as handle:
    handle.write(text.replace(old, new))
PY
then
    echo "Mutation not applied." >&2
    exit 2
fi

echo "Mutated $file: '$from' -> '$to'"
echo "Running: $*"
"$@" >"$log" 2>&1
status=$?

# Raw compiler, swift test and xcodebuild output, plus the marks xcbeautify and xcpretty use.
test_failure="recorded an issue|Test [Cc]ase .*' failed|Test run with .* failed|with [1-9][0-9]* failure|Failing tests:|signal code|✘|✖|✗"
build_failure='\.swift:[0-9]+:[0-9]+: error:|(❌|\[x\]).*\.swift:[0-9]+:[0-9]+:|\*\* BUILD FAILED \*\*|error: (compile|link) command failed|Testing cancelled because the build failed'

# Lines that match; Swift Testing marks known issues with a cross too, but they aren't failures.
lines_with() {
    grep -E "$1" "$log" | grep -v 'known issue'
}

if [[ $status -eq 0 ]]; then
    if [[ -n "$(lines_with "$test_failure|$build_failure|\*\* TEST FAILED \*\*")" ]]; then
        echo "COULD NOT RUN: the output shows a failure, but the command exited 0. If it pipes the output, add 'set -o pipefail' or run it without the pipe."
        lines_with "$test_failure|$build_failure|\*\* TEST FAILED \*\*" | head -5
        exit 2
    fi
    if grep -Eq 'No matching test cases|Executed 0 tests|Test run with 0 tests' "$log" \
        && ! grep -Eq 'Executed [1-9][0-9]* test|Test run with [1-9][0-9]* test|Test [Cc]ase .* passed' "$log"; then
        echo "COULD NOT RUN: the command ran no tests. Check the filter and the test names."
        exit 2
    fi
    echo "NOT CAUGHT: every test passed with the code broken. Write a test for this rule, then run the mutation again."
    exit 1
fi

if grep -Eq "$build_failure" "$log" && [[ -z "$(lines_with "$test_failure")" ]]; then
    echo "COULD NOT RUN: the mutation broke the build, so the tests never ran. Pick a mutation that compiles."
    grep -E "error:|$build_failure" "$log" | head -5
    exit 2
fi

failures="$(lines_with "$test_failure" | head -15)"
if [[ -z "$failures" ]]; then
    echo "COULD NOT RUN: the command failed (exit $status), but its output names no failing test, so this may be a build error:"
    tail -15 "$log"
    exit 2
fi

# A failure only counts if the same command passes on the original code.
cp "$backup" "$file"
echo "Failed with the code broken (exit $status). Running again on the original code."
if ! "$@" >"$log" 2>&1; then
    echo "COULD NOT RUN: the command fails on the original code too. Fix the command or the tests first."
    tail -5 "$log"
    exit 2
fi

echo "CAUGHT: the tests failed with the code broken, and pass without the mutation."
printf '%s\n' "$failures"
exit 0
