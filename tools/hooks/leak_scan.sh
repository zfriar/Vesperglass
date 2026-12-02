#!/usr/bin/env bash
# Scans a unified diff on stdin for secrets and personal information
# (specs/008-quality.md SEC-1/2). Used by pre-commit (staged changes) and
# pre-push (every outgoing commit). Exit 1 on any hit.
set -euo pipefail

fail=0
report() { printf 'leak scan: %s\n' "$1" >&2; fail=1; }

# Only added lines; binary files never appear as text in a diff.
added="$(grep -E '^\+[^+]' || true)"

check() {  # name, extended regex
  local hits
  hits="$(printf '%s\n' "$added" | grep -nE -- "$2" | grep -vE 'noreply@|example\.(com|org)' || true)"
  if [ -n "$hits" ]; then
    report "possible $1:"
    printf '%s\n' "$hits" | head -5 >&2
  fi
}

check "email address"   '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[A-Za-z]{2,}'
check "home directory"  '(/home/|/Users/|C:\\Users\\)[A-Za-z0-9._-]+'
check "private key"     '-----BEGIN [A-Z ]*PRIVATE KEY-----'
check "cloud key"       'AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}'
check "access token"    '(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{40,}|sk-[A-Za-z0-9_-]{20,}|xox[abprs]-[A-Za-z0-9-]{10,}'
check "credential"      '(password|passwd|secret|api[_-]?key|token)[[:space:]]*[:=][[:space:]]*["'"'"'][^"'"'"']{8,}'

if [ "$fail" -ne 0 ]; then
  printf 'leak scan: blocked. Remove the value, or if it is a false positive, explain it in review.\n' >&2
  exit 1
fi
