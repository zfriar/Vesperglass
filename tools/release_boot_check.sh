#!/usr/bin/env bash
# SHIP-7 (ADR 0023): boot an exported build headless, into the title screen
# and into each chapter. Each run must exit 0, print no error, and (for a
# chapter) print the chapter's ready line. The user data goes to a temporary
# folder, so the player's own save and settings are never touched.
#
# Usage: tools/release_boot_check.sh <exported binary>
set -euo pipefail

binary="$1"
version="$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$(dirname "$0")/../project.godot")"
chapters=(prologue level_one level_two level_three)
frames=600

# Git Bash on Windows: the game is a Windows program and needs Windows paths.
native() { if command -v cygpath >/dev/null; then cygpath -w "$1"; else echo "$1"; fi; }

scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$scratch/data" "$scratch/config" "$scratch/appdata"
export XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config"   # Linux
APPDATA="$(native "$scratch/appdata")"; export APPDATA                   # Windows

failed=0
boot() {   # boot <label> <expected line or ""> [user args...]
    local label="$1" expect="$2"
    shift 2
    local log="$scratch/$label.log"
    local status=0
    "$binary" --headless --quit-after "$frames" --log-file "$(native "$log")" -- "$@" >/dev/null 2>&1 || status=$?
    if [ "$status" -ne 0 ]; then
        echo "FAIL $label: exit $status"; failed=1
    elif [ ! -s "$log" ]; then
        echo "FAIL $label: no log"; failed=1
    elif grep -qE "ERROR|SCRIPT ERROR|WARNING" "$log"; then
        echo "FAIL $label: the log has errors"; grep -E "ERROR|WARNING" "$log" | head -20; failed=1
    elif [ -n "$expect" ] && ! grep -qF "$expect" "$log"; then
        echo "FAIL $label: no line \"$expect\""; tail -20 "$log"; failed=1
    else
        echo "ok   $label"
    fi
}

boot title ""
for chapter in "${chapters[@]}"; do
    boot "$chapter" "Vesperglass $version: $chapter ready" --chapter "$chapter"
done
exit "$failed"
