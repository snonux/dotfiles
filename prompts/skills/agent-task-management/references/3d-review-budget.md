# Review budget, batch reviews, and skipping reviews

Read this when queueing or running reviews, or classifying a finding.
The reviewer's own steps are in
[card-reviewer.md](card-reviewer.md).

## Review budget and convergence

Reviews must converge. An open-ended "find every flaw until a review is clean" loop never terminates: each round finds smaller issues, and every round costs a rebuild and test run. Follow these rules unless the user or the task explicitly asks for more:

- **At most two rounds in `review=each`**: one full review, and a narrow confirmation round only when the first found blocking issues.
- **Blocking** means one of:
  - a product defect: wrong behaviour, a crash, data loss, a security issue, a regression;
  - a test or oracle that can pass while the behaviour is wrong (a false pass), or a missing test for an acceptance criterion;
  - a build, lint or test failure;
  - a missing `Red first:` record, or a failed change-risk check without a `CRAP accepted:` annotation (both defined in [3b-review-checklist.md](3b-review-checklist.md));
  - a documentation claim that is false about what the product does or what was verified.
- **Non-blocking** means everything else: wording, style, naming, extra hardening, nicer diagnostics, additional evidence or provenance records, duplicated helpers, hypothetical edge cases outside the acceptance criteria. Fix it inline if cheap, otherwise drop it or create a follow-up task. It never triggers another round.
- **Do not raise the bar mid-task.** Neither the orchestrator nor the reviewer adds requirements the task did not state (for example identity hashes, evidence sha256 tables, clause-to-test tables, negative-control suites). If such a requirement is worth having, create a separate task for it.
- **Out-of-scope discoveries** (bugs in other areas, shared helpers, flaky unrelated tests) become new tasks with full context; they do not extend the current task's review.
- Tell every reviewer these rules in its prompt, including the round number and that it must classify each finding.

## Batch reviews (default)

Self-review, check, commit and merge each task as it finishes. Queue it
before closing so later runs can find it through `ask completed`. Include
the UTC time and exact landed task commit IDs in the close note. Include
the deliverable and say `commits: none` for a task without commits.

```bash
ask tag <id> +reviewpending
ask done <id> "Delivered: <summary and checks>. Review pending at <UTC timestamp>, commits: <hashes or none>."
```

In batch mode, check `ask completed +reviewpending` at startup and after
each closure. Read the queue notes with `ask info <id>`. Finish any recorded
cleanup first. When five or more tasks are queued, review the oldest five by
queue timestamp (task ID breaks ties). Repeat for each full batch. Keep
smaller batches queued across runs and report them at exit. Task closure and
repository gates still follow [3-complete-task.md](3-complete-task.md).

Give one reviewer [card-reviewer.md](card-reviewer.md), the five IDs, their
criteria, the exact commit lists and the corresponding base commits, or
the deliverables for tasks without commits. Review those patches together
and check the merged behavior. Exclude unrelated commits, including
interleaved commits from parallel workers. If no sub-agent tool is available,
apply the card yourself to the full batch.

File blocking findings as new `+bugfix` tasks with the source IDs and
reproduction details. Record the batch result, five reviewed task IDs and
any follow-up IDs on the oldest task. Then run `ask tag <id> -reviewpending`
for the five reviewed IDs, oldest last.
If cleanup is interrupted, use that recorded result to finish clearing the
tags from the reviewed IDs. Closed tasks stay closed. There is one review
round per batch.

## Individual reviews (when requested)

Use `review=each` when the user requests one review per task or a task or
repository explicitly requires one before closing. Follow
[3-complete-task.md](3-complete-task.md) for the review and fixes before
closing. Those tasks do not enter the batch queue.

## Skipping the sub-agent review (only when the user asks)

Use `review=none` only when the user explicitly asks to skip reviews.

When the user has asked to skip the review:

- Follow the self-review and verification steps, then commit, merge and close.
  Leave these tasks out of the batch queue.
- **Everything else still applies**: the completion criteria (best practices,
  build, tests, negative tests), the self-review, `verification-honesty.md`,
  in-scope-only commits, and the git commit before `ask done <id>`. With no
  reviewer behind you, the self-review is the only check on test coverage and
  test quality, so apply [card-reviewer.md](card-reviewer.md) to your own work.
- **The user's request overrides the "sub-agent reviews pass" wording** that
  older tasks still carry in their "Agent workflow" annotation.
- **Scope it as the user stated it** — a single task, the current batch, or the
  rest of the session. If the scope is unstated, apply it to the tasks worked on
  under the current request. It does not carry over to later sessions.
- **Record it in an annotation** so the task history is honest:

  ```bash
  ask annotate <id> "Review skipped: user request; self-review only."
  ```
