---
name: cloud-agents
description: "Shared rules for delegating work to cloud agents instead of local sub-agents: when work may leave the laptop, how to launch per harness (claude --cloud, grok cloud send, amp -ox), the self-contained prompt, verifying the result locally, and falling back to local agents. Triggers on: cloud agent, cloud worker, claude --cloud, grok cloud, amp -ox, run in the cloud, delegate to cloud."
---

# Cloud Agents

The canonical home for delegating work to **cloud agents**. Skills that spawn
sub-agents link here instead of restating the rules:
[agent-task-management](../agent-task-management/references/7b-cloud-workers-and-worktrees.md)
(task workers), [audit](../audit/references/next-repo.md) and
[auditing-code-quality](../auditing-code-quality/SKILL.md) (audit passes).
Each caller keeps only what is specific to it (`ask` access, task cards,
audit tags).

## When to Use

- Any time you are about to spawn a sub-agent, a worker or a workflow: decide
  cloud or local first.
- Launching, following up on, or verifying a cloud agent's work.

## Reference Files

- [Launching per harness](references/launch.md) — the launch and follow-up
  commands for Claude Code, Grok Build, Amp and Codex, the `isolation: "remote"`
  trap, and GitHub access problems on the service side.
- [scripts/claude-cloud.sh](scripts/claude-cloud.sh) — starts a Claude Code
  cloud session headlessly. Launches never use tmux.

## Cloud or local

Prefer a **cloud** agent: it saves the laptop's memory and CPU. A project rule
(CLAUDE.md, AGENTS.md) about cloud versus local overrides this preference.

Keep the work **local** only when it needs something only the laptop has:

- root/sudo, eBPF or other kernel access, local hardware or devices;
- local-only toolchains, sibling checkouts, or a repo with no GitHub remote;
- local services or task databases (`ask` and its taskwarrior data are local);
- private data that must not leave the machine;
- unpushed commits that the work needs and that may not be pushed (a cloud
  agent starts from the branch **as pushed**; local-only tags such as an audit
  start tag are invisible to it).

Split a job when only part of it is local: run the repo-only part in the
cloud and the rest locally.

## Say which before each launch

Before each sub-agent or workflow launch, say in one line whether it runs as a
**cloud** or a **local** agent, and for a local one why (needs root, needs
`ask`, cloud unavailable, ...). If a cloud launch fails and you fall back to
local, say so. Fall back without asking.

## The prompt

A cloud agent knows only its prompt and the pushed repository. Give it:

1. the task text itself, pasted in (not a pointer to a local file, task id or
   tag it cannot read);
2. the constraints: what it must not touch, and what it cannot run (`ask`,
   local services, hardware), so it reports instead of trying;
3. the output: either **report only** (review, audit and research work: no
   code changes), or **commit on its own branch and push that branch only**,
   never the default branch. A report comes back as one file (for example
   `REPORT.md`) committed alone on its own branch (`<kind>-report/<date>-<name>`)
   and pushed: the one return channel that needs no session access.
   `git ls-remote origin 'refs/heads/<kind>-report/*'` in a background loop
   tells you when it has arrived;
4. a final summary of what it did, how it proved it (commands and output),
   what is left open, and the output of `uname -n` so a silent local run shows.

## While it runs: status every 10 minutes

The local main agent reports progress to the user **every 10 minutes** until
every cloud agent it launched has returned, also when nothing changed (a
cloud agent is invisible on the laptop, so silence looks like a hang).

- Keep a wake-up timer: a background wait that ends after at most 10 minutes,
  for example the report-branch poll loop capped with `timeout 600`, or a
  plain background `sleep 600`. Never a tmux window. Each time it ends,
  check, report, and start it again.
- Look into each agent's console, not only its branch: say what it is
  doing right now (the file it edits, the test it runs, red/green, mutants),
  from its latest actions.
  - Claude Code: `scripts/claude-cloud-peek.py [-n N] <session_id>...`
    prints the session's state, current branch and its last N actions
    (tool calls and text), read-only, using the user's own Claude login
    (it never prints the token).
  - Other harnesses: their follow-up command from
    [launch.md](references/launch.md) (`grok cloud get <id>`,
    `amp threads markdown <T-id>`), plus the branch or PR on GitHub
    (`git ls-remote`, `gh pr list`).
- Report per agent: name, harness, state (running, branch pushed, PR open,
  merged, failed, silent), what it is doing now and what changed since the
  last report, and its session or PR URL.
- No visible change for two reports in a row: send it a follow-up asking for
  its status. Still nothing by the next report: call it stalled and relaunch
  it or fall back to a local agent, saying so.
- Report at once, without waiting for the timer, when an agent returns or
  fails.

## When it returns

Fetch the branch (`git show "${b}:REPORT.md"`; in zsh write `${b}`, since
`$b:A` is a path modifier) and delete a report branch once read. Then verify locally whatever needs the
laptop (local services, hardware, `ask` updates) before calling the work done.
A cloud agent's findings are claims: check them as you would a local
sub-agent's. Delete its pushed branch once merged (cleanup rules:
[agent-task-management 7b](../agent-task-management/references/7b-cloud-workers-and-worktrees.md#worktree-and-merged-branch-cleanup)).
