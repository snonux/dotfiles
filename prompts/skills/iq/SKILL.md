---
name: iq
description: "Consult or maintain the user's IQ knowledge database: personal routines and habits, family, household, Bulgarian property, fitness, mind, career and salary research, site reliability engineering knowledge distilled from five SRE books (SLOs and error budgets, alerting, on-call, incidents and postmortems, toil, releases, system design under load, SRE organization), purchase decisions (next laptop, local AI hardware), the workstation earth (printer, yt-dlp, Kobo ebooks), or f3s homelab infrastructure (hosts, the OpenBSD router, LAN/DHCP, WireGuard, storage, k3s and hosted services). Use when user-specific context from IQ is relevant, when the user asks an SRE practice question or what the SRE books say, or when the user names IQ/f3s; do not load for unrelated generic questions."
---

# IQ knowledge database

Read `~/git/iq/AGENTS.md` first whenever this skill is selected, unless its
current contents have already been read in this conversation. It is the source
of truth for the database's navigation and maintenance conventions.

Follow progressive disclosure: root index → relevant topic index → needed leaf.
For infrastructure, use `topics/infra.md` → `infra/f3s.md` → one area → one topic.
For site reliability engineering questions, use `topics/sre.md` → one of its
finders (glossary for a term, concern for a problem, area for a subject, books
for a chapter) → one leaf. It holds what five books say, not the state of the
homelab; follow a leaf's "Sources" only when the leaf lacks the detail.
Files under an area's `history/` are dated receipts and closed logs: open them
only for how something was done, not for the current state.
Read additional files only when the task needs them; stop when the relevant
question is answered. Never preload the database, all area indexes, or unrelated
personal information. Use scoped search if the index does not identify a file.

Keep substantive knowledge in IQ, not in this loader skill. When updating it,
preserve dated evidence, distinguish intended changes from verified state,
update parent links, and run IQ's `./lint.sh`. Reading operational instructions
does not itself authorize deployment or configuration changes.

If the database is unavailable, report the missing path; do not silently use a
removed f3s skill or invent its contents.
