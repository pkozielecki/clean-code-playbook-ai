#!/usr/bin/env bash
# Lists the Swift files changed most often in git history.
# Tests and generated code are excluded.
#
# Usage: churn.sh [since] [limit]
#   since  Any date git understands. Default: 1.year.ago
#   limit  How many files to list. Default: 20
#
# Run it from the repository root.

set -euo pipefail

since="${1:-1.year.ago}"
limit="${2:-20}"

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "churn.sh: run this inside a git repository." >&2
    exit 1
fi
if [[ "$(git rev-parse --is-shallow-repository)" == "true" ]]; then
    echo "churn.sh: shallow clone, so the counts would be wrong. Run 'git fetch --unshallow' first." >&2
    exit 1
fi

cd "$(git rev-parse --show-toplevel)"

git -c core.quotepath=off log --since="$since" --name-only --pretty=format: -- '*.swift' \
    | { grep -v '^$' || true; } \
    | { grep -vE '(Tests?/|TestSupport/|Tests\.swift$|Generated/|\.generated\.swift$)' || true; } \
    | while IFS= read -r file; do if [[ -f "$file" ]]; then printf '%s\n' "$file"; fi; done \
    | sort \
    | uniq -c \
    | sort -rn \
    | awk -v limit="$limit" 'NR <= limit'
