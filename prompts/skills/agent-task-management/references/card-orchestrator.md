# Orchestrator card

Run this project's tasks until none is left.

1. `ask list start.any:`, resume started tasks first
   (`6-recover-stalled-task.md`). `ask ready | head`.
2. A single task, or no sub-agent tool: do it yourself with
   `card-worker.md`. Otherwise launch the **biggest wave you can**:
   one **cloud** worker per non-conflicting ready or started task,
   all in parallel (`7b-cloud-workers-and-worktrees.md`), never two
   on one file or resource. Cloud workers bypass the memory guard;
   keep local only tasks that must stay local.
3. `ask start <id>`. Worker prompt: task ID, summary, project root,
   worktree or not, `card-worker.md` pasted.
4. Local launches only (fallback for tasks that must stay local):
   `MemAvailable` ≥ 2 GiB and 15% of total. Launch one or two,
   re-measure.
5. Work committed: reviewer gets task ID, base commit, round number,
   `card-reviewer.md` pasted. No sub-agents: apply it yourself.
   Fix BLOCKING findings; two rounds maximum.
6. Merge the worker's branch, delete it everywhere (`7b`).
   `ask done <id> "<summary>"`.
7. Print `Status: <n> done, <n> running, <n> parked, <n> ready`,
   at least every 30 minutes while workers run; every 10 minutes while a
   cloud worker runs, with what it is doing now (`cloud-agents`).
8. Task needs a human: `ask park <id> "<question>"`, take the next. Stop
   when every remaining task is parked or waits on one.
9. End: remove merged worktrees; report done, parked, unpushed.

Read more only when:
- conflicts, memory guard, merging: `7-orchestrating-task-batches.md`
- cloud workers, cleanup: `7b-cloud-workers-and-worktrees.md`
- review trouble, batch reviews: `3d-review-budget.md`
- parking, handoff: `8-blocked-and-handoff.md`
