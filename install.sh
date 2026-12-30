#!/usr/bin/env bash
# Installs Clean Code Playbook Kit into a project.
# Never overwrites or modifies an existing file: anything that already exists is skipped and reported.
#
# Usage: install.sh [--core] [--skills] [--configs] [--all] [--dry-run] <project-dir>
#
#   --core      AGENTS.md and CLAUDE.md
#   --skills    The skills, into .agents/skills/ (linked from .claude/skills/ for Claude Code)
#   --configs   SwiftLint, SwiftFormat, Danger, pull request template, protocol-size check, ADR template
#   --all       Everything above
#   --dry-run   Show what would happen, change nothing
#
# With no selection flags, installs --core and --skills.

set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION="$(cat "$KIT_DIR/VERSION")"

install_core=false
install_skills=false
install_configs=false
dry_run=false
project_dir=""

usage() {
    sed -n '2,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --core) install_core=true ;;
        --skills) install_skills=true ;;
        --configs) install_configs=true ;;
        --all) install_core=true; install_skills=true; install_configs=true ;;
        --dry-run) dry_run=true ;;
        -h|--help) usage; exit 0 ;;
        -*) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
        *)
            if [[ -n "$project_dir" ]]; then
                echo "Only one project directory, please." >&2
                exit 2
            fi
            project_dir="$1"
            ;;
    esac
    shift
done

if [[ -z "$project_dir" ]]; then
    usage >&2
    exit 2
fi
if [[ ! -d "$project_dir" ]]; then
    echo "Not a directory: $project_dir" >&2
    exit 1
fi
project_dir="$(cd "$project_dir" && pwd)"
if [[ "$project_dir" == "$KIT_DIR" ]]; then
    echo "That's the kit itself. Point install.sh at your project's directory." >&2
    exit 1
fi

if ! $install_core && ! $install_skills && ! $install_configs; then
    install_core=true
    install_skills=true
fi

created=()
skipped=()
notes=()
failed=()

run() {
    if ! $dry_run; then
        "$@"
    fi
}

# copy_file <source> <destination relative to project>
copy_file() {
    local source="$1" destination="$project_dir/$2"
    if [[ -f "$destination" ]] && cmp -s "$source" "$destination"; then
        skipped+=("$2 (already installed)")
        return 1
    fi
    if [[ -e "$destination" || -L "$destination" ]]; then
        skipped+=("$2 (exists; compare with $source)")
        return 1
    fi
    if ! run mkdir -p "$(dirname "$destination")" || ! run cp -p "$source" "$destination"; then
        failed+=("$2")
        return 1
    fi
    created+=("$2")
}

# copy_dir <source> <destination relative to project>
copy_dir() {
    local source="$1" destination="$project_dir/$2"
    if [[ -d "$destination" ]] && diff -rq "$source" "$destination" >/dev/null 2>&1; then
        skipped+=("$2/ (already installed)")
        return 1
    fi
    if [[ -e "$destination" || -L "$destination" ]]; then
        skipped+=("$2/ (exists; compare with $source)")
        return 1
    fi
    if ! run mkdir -p "$(dirname "$destination")" || ! run cp -Rp "$source" "$destination"; then
        failed+=("$2/")
        return 1
    fi
    created+=("$2/")
}

# link <target relative to the link's folder> <link relative to project>
link() {
    local target="$1" link_path="$project_dir/$2"
    if [[ -L "$link_path" && "$(readlink "$link_path")" == "$target" ]]; then
        skipped+=("$2 (already installed)")
        return 0
    fi
    if [[ -e "$link_path" || -L "$link_path" ]]; then
        skipped+=("$2 (exists)")
        return 1
    fi
    if ! run mkdir -p "$(dirname "$link_path")" || ! run ln -s "$target" "$link_path"; then
        failed+=("$2")
        return 0 # not a name clash, so no "already has its own" note
    fi
    created+=("$2 -> $target")
}

if $install_core; then
    if [[ -e "$project_dir/AGENTS.md" ]] && cmp -s "$KIT_DIR/AGENTS.md" "$project_dir/AGENTS.md"; then
        skipped+=("AGENTS.md (already installed)")
    elif [[ -e "$project_dir/AGENTS.md" ]]; then
        if copy_file "$KIT_DIR/AGENTS.md" "AGENTS.playbook.md"; then
            notes+=("AGENTS.md already exists. The kit's version is in AGENTS.playbook.md: merge what you want (the project-setup skill can do it), then delete it.")
        fi
    elif copy_file "$KIT_DIR/AGENTS.md" "AGENTS.md"; then
        notes+=("Open your agent in the project and run the project-setup skill (/project-setup in Claude Code, \$project-setup in Codex). It fills in AGENTS.md from your code and your answers. Or fill in Project and Commands by hand.")
    fi

    if [[ -e "$project_dir/CLAUDE.md" ]]; then
        if [[ "$project_dir/CLAUDE.md" -ef "$project_dir/AGENTS.md" ]]; then
            skipped+=("CLAUDE.md (same file as AGENTS.md)")
        elif grep -Eq "@(\./)?AGENTS\.md" "$project_dir/CLAUDE.md"; then
            skipped+=("CLAUDE.md (exists and already imports AGENTS.md)")
        else
            skipped+=("CLAUDE.md (exists)")
            notes+=("For Claude Code, add this line to CLAUDE.md: @AGENTS.md")
        fi
    else
        copy_file "$KIT_DIR/CLAUDE.md" "CLAUDE.md" || true
    fi
fi

if $install_skills; then
    claude_skills="$project_dir/.claude/skills"
    linked_elsewhere=false
    for skill in "$KIT_DIR"/skills/*/; do
        name="$(basename "$skill")"
        copy_dir "${skill%/}" ".agents/skills/$name" || true
        if [[ "$claude_skills" -ef "$project_dir/.agents/skills" ]]; then
            continue # one folder under two names: nothing to link
        elif [[ -L "$claude_skills" || -L "$project_dir/.claude" ]]; then
            linked_elsewhere=true # a relative link would break there
        elif ! link "../../.agents/skills/$name" ".claude/skills/$name"; then
            notes+=("Claude Code already has its own '$name' skill in .claude/skills/, so it won't see the kit's. Rename one of them if you want both.")
        fi
    done
    if $linked_elsewhere; then
        notes+=(".claude/skills is a symlink to another folder, so the kit's skills weren't linked there. Link them yourself from .agents/skills/.")
    fi
fi

if $install_configs; then
    copy_file "$KIT_DIR/configs/.swiftlint.yml" ".swiftlint.yml" || true
    copy_file "$KIT_DIR/configs/.swiftformat" ".swiftformat" || true
    copy_file "$KIT_DIR/configs/Dangerfile.swift" "Dangerfile.swift" || true
    copy_file "$KIT_DIR/configs/PULL_REQUEST_TEMPLATE.md" ".github/PULL_REQUEST_TEMPLATE.md" || true
    copy_file "$KIT_DIR/configs/scripts/check_protocol_size.py" "scripts/check_protocol_size.py" || true
    copy_file "$KIT_DIR/skills/adr/assets/adr-template.md" "docs/adr/000-template.md" || true
    notes+=("Add SwiftLint as a build step, and run python3 scripts/check_protocol_size.py <source folders> in CI (--strict fails the build).")
fi

if $dry_run; then
    echo "Clean Code Playbook Kit $VERSION: dry run for $project_dir (nothing changed)"
else
    echo "Clean Code Playbook Kit $VERSION installed into $project_dir"
fi

if [[ ${#created[@]} -gt 0 ]]; then
    echo
    if $dry_run; then echo "Would create:"; else echo "Created:"; fi
    printf '  %s\n' "${created[@]}"
fi
if [[ ${#skipped[@]} -gt 0 ]]; then
    echo
    echo "Skipped, left untouched:"
    printf '  %s\n' "${skipped[@]}"
fi
if [[ ${#notes[@]} -gt 0 ]]; then
    echo
    echo "Next steps:"
    printf '  - %s\n' "${notes[@]}"
fi
if [[ ${#failed[@]} -gt 0 ]]; then
    echo
    echo "Failed (see the errors above):"
    printf '  %s\n' "${failed[@]}"
    exit 1
fi
