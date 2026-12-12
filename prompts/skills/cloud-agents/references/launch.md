# Launching cloud agents per harness

Part of the [cloud-agents](../SKILL.md) skill: read it for when to use a cloud
agent and what its prompt must contain.

Run the launch from the repository's checkout; the agent starts from the
branch as pushed to GitHub. Every launch below is headless: **never open a
tmux session, window or pane for a cloud agent** (it clutters the user's
workspace and holds nothing, since the agent runs remotely). Verified 2026-12 (each opened and merged a PR):

| Harness | Launch | Follow up |
|---|---|---|
| Claude Code | `scripts/claude-cloud.sh <prompt-file> [repo-dir]` (prints `session_id<TAB>url`): it runs `claude --cloud` in a hidden pseudo-terminal, because `--cloud` refuses `--print` but exits by itself once the session exists. The folder must already be trusted by claude | `claude -p "<msg>" --cloud <session>`; `scripts/claude-cloud-peek.py <session>` (state, branch, last actions; read-only); `claude --teleport <session>`; progress shows on GitHub (`gh pr list`) |
| Grok Build | `grok cloud send -m "<prompt>" --format json` (`--push` if origin lacks the branch); the folder must be trusted by grok | `grok cloud get <bc-id>`; `grok cloud transcript <bc-id> --stdout` |
| Amp | `amp -ox "<prompt>" --project <owner>/<repo>`: returns at once with the thread URL, the orb runs async; the repo must be an Amp project (`amp projects create <repo-url>`) | `amp threads markdown <T-id>` |
| Codex | `codex exec --cloud --env <ENV_ID> "<prompt>"` needs a paid ChatGPT plan; on the free plan it fails with gRPC code 7, so Codex agents stay local | |

## `isolation: "remote"` is not proof of a cloud run

Claude Code's Agent tool `isolation: "remote"` has silently run on the local
machine in some builds. Use `claude --cloud` instead, or ask the agent to
include `uname -n` in its report and treat a local hostname as a local run.

## GitHub access

An agent that cannot push, open or merge a PR usually lacks GitHub access on
the service side, not in the repo: the service's GitHub App must be
*installed* (not only authorized) with access to the repository, and the
service account must have GitHub connected (Grok: grok.com dashboard,
Integrations).

When merging through a PR, use `gh pr merge --squash --delete-branch` (and
tell agents that merge their own PR to do the same) so the remote branch goes
with the merge.
