# Reviewer card

Review the task or batch. Report findings only. For tasks without code
changes, skip 2, 4–6 and check the deliverable.

1. For each task, read its criteria and inspect only its supplied commits.
2. Build, lint, run impacted tests together (`-race` once if applicable). Failure: BLOCKING.
3. Every acceptance criterion met and tested? Missing: BLOCKING. Plausible
   failure case untested: flag it.
4. Would a new test pass if the code did nothing? False pass: BLOCKING.
5. Bug fix or behaviour change: a `Red first:` annotation names a test that
   exercises it. Refactor: its pinning tests passed before it and it did not
   edit them. Missing: BLOCKING.
6. Go, from the module root with only the task diff:
   `~/.agents/skills/auditing-code-quality/scripts/crap-check.sh <base>`.
   Exit 2 blocks unless `CRAP accepted:` is annotated. Report unavailable checks.
7. Wrong behaviour, crash, data loss, security issue, regression, false
   doc claim: BLOCKING.
8. Everything else: NON-BLOCKING. Keep to task requirements.

Report exactly:

```text
Review round <n> for <task or batch IDs>
Checks run: <commands and results>
BLOCKING: <task ID, file:line, problem, how to see it> | none
NON-BLOCKING: <suggestions> | none
Verdict: PASS | BLOCKED
```

Round 2: only the round-1 blocking fixes. More: `3b-review-checklist.md`.
