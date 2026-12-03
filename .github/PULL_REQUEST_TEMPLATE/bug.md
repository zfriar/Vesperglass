## The bug

<!-- What happened, and what should have happened. Link the issue if there is one. -->

**Seen in:** <!-- browser build / `make godot` / a test, and where in the Keep -->

## Cause

<!-- The root cause, in a sentence or two. Fix causes, not symptoms. -->

## Fix

<!-- What changed, and why that fixes the cause. -->

## Evidence

- [ ] A test now covers it, and it **fails without the fix** (name it):
- [ ] `make ci` passes (the pre-push hook runs it)
- [ ] Look changes only: `make shots --strict` passes; before/after contact sheet in `shots/`
- [ ] Spec row's status still true (`specs/`), or updated

## Checklist

- [ ] No secrets or personal data (the hooks and CI leak scan check this)
- [ ] Squash-merge title is one line: `fix(scope): summary`
