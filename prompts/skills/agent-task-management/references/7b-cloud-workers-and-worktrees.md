# Cloud workers and worktree cleanup

Read this only when your harness offers cloud or remote agents, or when a
worker ran in its own git worktree. Otherwise skip it. The rest of the
orchestration rules are in [7-orchestrating-task-batches.md](7-orchestrating-task-batches.md).

## Cloud workers (preferred)

The general rules live in the shared [cloud-agents](../../cloud-agents/SKILL.md)
skill: when a task may run in the cloud and when it stays local, the
one-line cloud/local notice before each launch, the self-contained prompt,
and the launch commands per harness ([launch.md](../../cloud-agents/references/launch.md)).
Following them, the orchestrator **prefers** cloud workers: every delegated
task runs as a cloud worker unless one of those rules keeps it local. The
trade-off: cloud workers save local memory and CPU, but each one needs a
pushed starting point and a fetch-and-verify round trip.

Launch the whole wave: one cloud worker per non-conflicting started or ready
task, all launched in parallel, instead of one at a time or slot by slot.
The memory guard never limits cloud workers and nothing on the laptop caps
their count, so the wave size is decided only by the task list (conflicts,
dependencies, an explicit limit) — not by the machine. Only the tasks that
must stay local take the slot-based local path.

What follows is specific to task workers.

A cloud worker cannot reach `ask`, so the orchestrator adapts the worker prompt:

- paste the output of `ask info <id>` into the prompt after the card, and tell
  the worker that it cannot run `ask`: rules 1, 2, 9 and 10 of the card
  become "report this in your final summary" instead;
- tell the worker that rule 7's "no push" is replaced for it: it commits on
  its own branch and pushes **that branch only**, never the default branch.
  Ask it to end with a summary
  of what it changed, how it proved the change (including the red-first test
  output), and anything left open;
- all other rules of the card apply.

When the worker returns, the orchestrator fetches the branch, records the
worker's summary with `ask annotate`, runs any checks that need the local
machine, merges, and continues with the normal review and completion steps.
The memory guard does not apply to cloud workers (they use no local memory),
but an explicit concurrency limit still counts them. If cloud agents are
unavailable or fail, fall back to local workers as
[cloud-agents](../../cloud-agents/SKILL.md#say-which-before-each-launch) says.

## Worktree and merged-branch cleanup

Delete merged branches automatically, without asking: as soon as a worker's
branch is merged, and again at the end of the batch. This covers only the
branches this run's workers created (local, worktree and pushed cloud
branches), never the default branch or anyone else's branch.

A branch counts as merged when either holds:

- `git branch -d <b>` succeeds (git refuses unmerged branches), or
  `git merge-base --is-ancestor origin/<b> origin/<default>` after
  `git fetch --prune`;
- squash or rebase merges: `gh pr list --head <b> --state all` shows a MERGED
  PR, none OPEN, and the branch tip is that PR's `headRefOid` (no commits
  were added after the merge). Only then is `git branch -D <b>` allowed.

Then delete it everywhere:

```bash
git worktree list; git worktree prune     # prune drops entries whose directories are gone
git worktree remove <path>                # only if the worktree is clean
git branch -d <b>                         # -D only under the squash rule above
git push origin --delete <b>              # the remote branch, if one was pushed
```

When merging through a PR, follow
[launch.md](../../cloud-agents/references/launch.md#github-access)
(`--squash --delete-branch`). A worktree with uncommitted changes, or a branch
that is not merged, is unfinished work: leave it and list it in the final
report for the user to decide. Never use `--force` on worktrees or pushes.
List the deleted branches in the final report.
