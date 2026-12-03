#!/usr/bin/env bash
# Reads the GitHub repository's security settings back and checks each against
# ADR 0009 (specs/008-quality.md QA-6, SEC-5). Needs `gh`, logged in as a
# repository admin; it only reads. Usage: tools/check_repo_settings.sh [owner/repo]
set -uo pipefail
repo="${1:-zfriar/Vesperglass}"
api() { gh api "repos/$repo$1" "${@:2}" 2>/dev/null; }
fails=0
check() { # name, actual, expected
  if [ "$2" = "$3" ]; then printf 'ok    %s\n' "$1"; else printf 'FAIL  %s: got %s, want %s\n' "$1" "$2" "$3"; fails=$((fails + 1)); fi
}

check "squash merge only" "$(api '' --jq '[.allow_squash_merge,.allow_merge_commit,.allow_rebase_merge]|@csv')" "true,false,false"
check "squash commit = PR title + body" "$(api '' --jq '[.squash_merge_commit_title,.squash_merge_commit_message]|@csv')" '"PR_TITLE","PR_BODY"'
check "delete branches on merge" "$(api '' --jq .delete_branch_on_merge)" "true"
check "secret scanning + push protection" "$(api '' --jq '[.security_and_analysis.secret_scanning.status,.security_and_analysis.secret_scanning_push_protection.status]|@csv')" '"enabled","enabled"'
check "Dependabot security updates" "$(api /automated-security-fixes --jq .enabled)" "true"
check "Dependabot alerts" "$(gh api "repos/$repo/vulnerability-alerts" -i 2>/dev/null | head -1 | awk '{print $2}')" "204"
check "private vulnerability reporting" "$(api /private-vulnerability-reporting --jq .enabled)" "true"
check "default token read-only" "$(api /actions/permissions/workflow --jq .default_workflow_permissions)" "read"
check "Actions cannot approve PRs" "$(api /actions/permissions/workflow --jq .can_approve_pull_request_reviews)" "false"
check "actions pinned to SHAs" "$(api /actions/permissions --jq .sha_pinning_required)" "true"
check "fork PRs from outside contributors need approval" "$(api /actions/permissions/fork-pr-contributor-approval --jq .approval_policy)" "all_external_contributors"

rid() { api /rulesets --jq ".[] | select(.name==\"$1\") | .id"; }
rule() { # ruleset name, jq filter (gh's built-in jq; no jq binary needed)
  local id; id="$(rid "$1")"
  if [ -n "$id" ]; then api "/rulesets/$id" --jq "$2"; fi
}
check "main: active, no bypass" "$(rule main '[.enforcement, (.bypass_actors|length)]|@csv')" '"active",0'
check "main: PR, checks, no force-push or deletion" "$(rule main '[.rules[].type]|sort|join(",")')" "deletion,non_fast_forward,pull_request,required_status_checks"
check "main: squash only" "$(rule main '.rules[]|select(.type=="pull_request").parameters.allowed_merge_methods|join(",")')" "squash"
check "main: required checks" "$(rule main '[.rules[]|select(.type=="required_status_checks").parameters.required_status_checks[].context]|sort|join(",")')" "build,cpp,godot,leaks,pr-title,python"
check "main-review: reviews" "$(rule main-review '.rules[]|select(.type=="pull_request").parameters|[.required_approving_review_count,.require_code_owner_review,.dismiss_stale_reviews_on_push,.required_review_thread_resolution]|@csv')" "1,true,true,true"
check "main-review: admin bypass for pull requests only" "$(rule main-review '[.enforcement]+[.bypass_actors[]|"\(.actor_type):\(.actor_id):\(.bypass_mode)"]|join(",")')" "active,RepositoryRole:5:pull_request"
check "release-tags: v* create/update/delete admin only" "$(rule release-tags '[.target,.enforcement,(.conditions.ref_name.include|join(" ")),([.rules[].type]|sort|join(" ")),(.bypass_actors[]|"\(.actor_type):\(.actor_id):\(.bypass_mode)")]|join(",")')" "tag,active,refs/tags/v*,creation deletion non_fast_forward update,RepositoryRole:5:always"

[ "$fails" -eq 0 ] && echo "All repository settings match ADR 0009." || echo "$fails setting(s) differ from ADR 0009."
exit "$fails"
