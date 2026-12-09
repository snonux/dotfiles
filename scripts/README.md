# Scripts installed to my ~/scripts

Mostly quick-n-dirty ones!

`tests/run` runs the whole suite: every `tests/*.sh` and `tests/*.rb`, the
sandboxed e2e harnesses, and `shellcheck -x` over every Bash script. It
prints one line per check and exits non-zero if any fails. The live-S3
quicklog e2e touches production and is never run by it.

`ai-usage` prints a coloured terminal summary of subscription usage for
the signed-in ChatGPT account's Codex rate limits, the signed-in Claude
Code subscription (5-hour and 7-day windows), the signed-in Grok plan
(its weekly window, shared by the Grok CLI and the Grok Bot, plus any
pay-as-you-go spend), and the signed-in Amp account (its tier's agent
dollar balance and included orb hours per billing period, plus the
individual credit balance). Use `--format json` for machine-readable data
(one top-level `codex`, `claude`, `grok` and `amp` object each) or
`--format remaining` for one `label percent` line per window; `--format
tmux` renders those as one coloured tmux status segment. `--max-age
SECONDS` caches the output per format in `~/.cache/ai-usage/` and only
fetches again once it is older than that, which is how `tmux.conf`
refreshes its status bar every 5 minutes. Colours are automatic for a
terminal; use `--color always` or `--color never` to override that. Codex
limits come from the local Codex app server, so the ChatGPT credential is
never read; Claude limits come from the Anthropic usage API with Claude
Code's own OAuth token, which is never printed; Grok limits come from
`grok usage --json`, so the Grok credential is never read either; Amp
limits come from `amp usage`, so the Amp CLI does its own sign-in and its
API key is never read.

`harness-watch` keeps coding-agent harness panes in tmux running unattended.
It watches every pane of every tmux session whose name starts with `A-` and,
when a pane shows `Selected model is at capacity`, sends `continue` + Enter —
at most once per pane per 30 minutes. Subcommands: `start`, `stop`,
`status`, `once`. State and logs live in `~/.cache/harness-watch/`.
