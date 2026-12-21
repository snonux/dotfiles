# Orchestrator card

1. Check pending reviews (3d). Resume started tasks (6), then pick from
   `ask ready`.
2. Work alone for one task or without sub-agents. Otherwise launch the
   biggest wave of non-conflicting cloud workers (7, 7b). Keep local-only
   tasks local.
3. `ask start <id>`. Send ID, summary, project root, worktree details
   and `card-worker.md`.
4. Local launches only: `MemAvailable` ≥ 2 GiB and 15%. Launch one or
   two, then re-measure.
5. Self-review and check committed work. Honor explicit `review=each`
   or `review=none` (3d).
6. Merge. Close each task and review every five closed tasks by default
   (3d). Remove merged branches and worktrees (7b).
7. Report done, running, parked and ready counts at least every 30 minutes,
   or every 10 minutes with current cloud activity.
8. Park tasks needing a human (8). Finish running work and continue
   until no task can progress.
9. Report closed tasks, parked questions, unpushed work and pending reviews.

References: `3d-review-budget.md`, `6-recover-stalled-task.md`,
`7-orchestrating-task-batches.md`, `7b-cloud-workers-and-worktrees.md`
and `8-blocked-and-handoff.md`.
