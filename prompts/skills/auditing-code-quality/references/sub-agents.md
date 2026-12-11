# Audit passes in sub-agents (cloud or local)

Part of the [auditing-code-quality](../SKILL.md) workflow §2. The general rules
for cloud agents (when work may leave the laptop, the cloud/local notice before
each launch, the prompt, the launch commands, the fallback) live in the shared
[cloud-agents](../../cloud-agents/SKILL.md) skill. This file adds only what
is specific to an audit.

## Split the work

For large scopes, sub-agents review distinct modules or risks. Avoid
assigning overlapping full audits solely by skill name. Give each one the
[shared finding rules](report.md#shared-finding-rules), the findings and check
results so far, and the §5–6 ownership constraint: sub-agents report
findings; only the agent driving this skill files tasks, the closure gate and
the tagging task.

## Cloud by default

Audit passes need only the repository, so prefer **cloud** agents for them,
pass A's slow checks included (`go test -race`, `crap-check.sh --all`,
`staticcheck`, mutation testing). Keep a pass **local** when the
[cloud-agents](../../cloud-agents/SKILL.md#cloud-or-local) rules say so, and
in particular when:

- the repo has no GitHub remote, or `HEAD` is ahead of its upstream
  (`git rev-list --count @{u}..HEAD` is not 0) and pushing is not allowed: a
  cloud agent would audit a different commit;
- the checks need local services, hardware, root, or sibling checkouts.

Everything that touches `ask` or the audit tags stays with the local driver:
creating finding tasks (§4), the gate (§5), the tagging task (§6), and the
start tag. Cloud agents never create tasks or tags.

## The cloud prompt for an audit pass

On top of the [cloud-agents prompt rules](../../cloud-agents/SKILL.md#the-prompt):

- **Report only.** An audit pass changes no code. Its output is the finding
  list in the shared-rules format, with evidence (file:line, command output),
  as `AUDIT-REPORT.md` alone on branch `audit-report/<date>-<repo>-<pass>`
  ([return channel](../../cloud-agents/SKILL.md#the-prompt)). Delete the
  branch once the findings are filed: the task annotations carry the evidence.
  Split a large audit as passes A+B and pass C, one agent each per repo.
- **Scope as commits and paths, not tags.** The start tag is local-only and
  invisible to the agent. Give the audited commit hash, the previous marker's
  commit hash, and the file list (`git diff --name-only <marker> HEAD`).
- **The skills are in a public repo.** The cloud agent does not have the
  local skills. Point it at
  `https://github.com/snonux/dotfiles/tree/master/prompts/skills/`: tell it to
  read the skill files the pass needs there (for example
  `find-code-bugs/SKILL.md`, `100-go-mistakes/references/...`) and, for pass
  A, to clone the repo and run
  `prompts/skills/auditing-code-quality/scripts/crap-check.sh --all` from the
  audited checkout. Push pending skill changes first (**commit-skills**), or
  the agent reads stale rules.
- **Results so far.** Paste pass A's results and the findings already
  recorded, so a later pass does not repeat them.

## When a cloud pass returns

Treat its findings as claims. Confirm each one locally against the code (the
shared rules' evidence bar), merge it into the single finding list, then
continue with §3–6 locally.
