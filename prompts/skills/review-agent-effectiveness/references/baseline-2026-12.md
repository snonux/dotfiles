# Baseline 2026-12-21

The scan covered 3,043 local session files. It used the preceding 31 days of
Claude Code and Codex files by modification time and all available pi and
cursor-agent transcripts. See the [November baseline](baseline-2026-11.md)
and the [comparison method](method.md).

## HEADLINE

```text
claude sub-agents: 1463
claude skill words read per ask-using agent: 237
claude share of ask-using sub-agents reading 2-start-task.md: 0.001
claude tool error rate % worktree sub-agents: 4.3
claude tool error rate % other sub-agents: 1.6
claude sub-agents that ran ask done: 16
claude sub-agents that spawned agents: 9
claude ask annotate per finished task: 3.96
claude median ask info output chars: 1869
claude median minutes ask start to ask done: 30.0
codex sub-agents: 33
codex skill words read per ask-using agent: 2199
codex share of ask-using sub-agents reading 2-start-task.md: 0.030
codex tool error rate % worktree sub-agents: n/a
codex tool error rate % other sub-agents: 6.4
codex sub-agents that ran ask done: 19
codex sub-agents that spawned agents: 33
codex ask annotate per finished task: 1.56
codex median ask info output chars: 600
codex median minutes ask start to ask done: 20.6
cursor sub-agents: 430
cursor skill words read per ask-using agent: 1812
cursor share of ask-using sub-agents reading 2-start-task.md: 0.083
cursor tool error rate % worktree sub-agents: n/a
cursor tool error rate % other sub-agents: n/a
cursor sub-agents that ran ask done: 24
cursor sub-agents that spawned agents: 0
cursor ask annotate per finished task: 5.58
cursor median ask info output chars: n/a
cursor median minutes ask start to ask done: n/a
pi sessions: 648
pi ask annotate per finished task: 2.12
pi share of commits using git add -A: 0.427
all ask park calls: 127
all share of ask info calls using last:: 0.062
all share of ask stop calls with a note: 0.667
all share of ask done calls with a note: 0.428
all agents that read a card file: 155
```

The scanner now preserves Codex worker identity across repeated metadata,
and the report handles tools with zero workers. In the initial scan, later
metadata hid all 20 Codex workers from the report. The rerun above used the
corrected scanner and included sessions created during the review. The
median `ask info` output fell from 3,278 to 1,869 characters for Claude and
from 3,864 to 600 for Codex. The Codex sample fell from 1,036 workers to 33,
and the word-count measure uses current skill files.
