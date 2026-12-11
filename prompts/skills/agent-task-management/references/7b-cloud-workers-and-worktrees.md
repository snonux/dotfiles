# Cloud workers and worktree cleanup

Read this only when your harness offers cloud or remote agents, or when a
worker ran in its own git worktree. Otherwise skip it. The rest of the
orchestration rules are in [7-orchestrating-task-batches.md](7-orchestrating-task-batches.md).

## Cloud workers (preferred)

If the harness offers cloud or remote agents (see the launch table below),
the orchestrator **prefers** them: every delegated
task runs as a cloud worker unless a rule below keeps it local. A project
rule about cloud versus local agents (in CLAUDE.md or AGENTS.md, for
instance) overrides this preference. The trade-off: cloud workers save
local memory and CPU, but each one needs a pushed starting point and a
fetch-and-verify round trip.

A cloud worker suits every task that needs nothing beyond the pushed
repository. Keep a task local only when it needs root/sudo, kernel access,
local hardware or devices, local-only toolchains or sibling checkouts, local
services, or private data that must not leave the machine. Cloud workers also
cannot start from unpushed local commits, so the base the task needs must
already be on the remote, or pushing it must be allowed under the project's
rules; a base that is unpushed and cannot be pushed keeps that task local.

### Launching a cloud worker per harness

Run the launch from the repository's checkout; the worker starts from the
branch as pushed to GitHub. Verified 2026-12 (each opened and merged a PR):

| Harness | Launch | Follow up |
|---|---|---|
| Claude Code | `claude --cloud "<prompt>"`: interactive only, so from a script start it in a detached tmux session (`tmux new-session -d -c <repo> 'claude --cloud "$(cat prompt.txt)"'`) and read the session URL from the pane | `claude --teleport <session>`; `claude -p "<msg>" --cloud <session>` |
| Grok Build | `grok cloud send -m "<prompt>" --format json` (`--push` if origin lacks the branch); the folder must be trusted by grok | `grok cloud get <bc-id>`; `grok cloud transcript <bc-id> --stdout` |
| Amp | `amp -ox "<prompt>" --project <owner>/<repo>`: returns at once with the thread URL, the orb runs async; the repo must be an Amp project (`amp projects create <repo-url>`) | `amp threads markdown <T-id>` |
| Codex | `codex exec --cloud --env <ENV_ID> "<prompt>"` needs a paid ChatGPT plan; on the free plan it fails with gRPC code 7, so Codex workers stay local | |

Claude Code's Agent tool `isolation: "remote"` is **not** a cloud worker in
every build: it has silently run on the local machine. Use `claude --cloud`
instead, or ask any cloud worker to include `uname -n` in its report and
treat a local hostname as a local run.

A worker that cannot push, open or merge a PR usually lacks GitHub access on
the service side, not in the repo: the service's GitHub App must be
*installed* (not only authorized) with access to the repository, and the
service account must have GitHub connected (Grok: grok.com dashboard,
Integrations).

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
unavailable or fail, fall back to local workers without asking, and say so.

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

When merging through a PR, use `gh pr merge --squash --delete-branch` (and
tell cloud workers that merge their own PR to do the same) so the remote
branch goes with the merge. A worktree with uncommitted changes, or a branch
that is not merged, is unfinished work: leave it and list it in the final
report for the user to decide. Never use `--force` on worktrees or pushes.
List the deleted branches in the final report.
