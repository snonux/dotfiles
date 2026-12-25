---
name: blog-writing-style
description: "De-LLM blog posts to sound authentically human. Rewrite text in .gmi.tpl and .gmi files to match the casual, personal style of older posts. Remove corporate/formal language, hedging, and over-explanation. Triggers on: de-llm, humanize text, fix writing style, blog style."
---

# Blog Writing Style (De-LLM)

Rewrite blog content to sound authentically human by removing LLM-generated patterns and matching the established voice from older posts (9+ months old). This skill humanizes text in `.gmi.tpl` template files and `.gmi` files that don't have a `.tpl` counterpart.

## When to Use

- Use when blog text sounds too formal, corporate, or LLM-generated
- Use when asked to "de-llm" or "humanize" blog content
- Use when reviewing writing style of foo.zone posts
- Use after composing or updating blog posts (reference from `gemtexter`'s compose-blog-post reference and `update-blog-post` skill)
- **DRAFT files**: Apply more thoroughly - they typically have more LLM patterns than published posts

## Reference Files

Detailed reference documentation is in the `references/` subfolder:

- [Signs of AI Writing](references/signs-of-ai-writing.md) — the deep, general-purpose reference based on Wikipedia's "Signs of AI writing" page (WikiProject AI Cleanup). Voice calibration, personality/soul injection, the 29 numbered AI patterns (content, language, style, communication, filler/hedging) with before/after examples, the full worked example, and the standard process/output format. Use this when you need the exhaustive pattern catalog.
- [Patterns & Rewrite Examples](references/patterns-and-examples.md) — the foo.zone-focused working set: the LLM tells to hunt for (opening structures, corporate/marketing language, hedging, over-explanation, formal transitions, passive constructions, third-person distance), the extra tells from the 2026 retrospective audit (series-opener puffery, fake-casual register, em-dash/"actually" density, label-colon bullets, Markdown leftovers, report skeletons, agent-report prose, explainer paragraphs under links, release-note justification tails, leaked-artifact and cross-reference errors), and concrete before/after rewrite pairs.
- [Structure, Readability & Visuals](references/structure-and-visuals.md) — section order so the reader can follow along, short bullets with details in sub-sections, explaining jargon, SVG diagrams over ASCII boxes, text output vs TUI screenshots, and a headless screenshot recipe.
- [Gemtext Authoring Conventions](references/gemtext-conventions.md) — shared foo.zone gemtext rules (file rules, format constraints, post structure, TOC, links, images/diagrams, multi-part series). Used by this skill, `gemtexter`'s compose-blog-post reference, and `update-blog-post`.

## Target Files

- All `*.gmi.tpl` files in `~/git/foo.zone-content/gemtext/gemfeed/`
- All `*.gmi` files that don't have a corresponding `.gmi.tpl` file
- Never modify `.gmi` files that have a `.gmi.tpl` counterpart (those are generated)
- **Note**: Standalone `.gmi` files are often older posts outside the target window and usually don't need changes
- `DRAFT-*` files are in scope too (both `DRAFT-*.gmi.tpl` and a standalone `DRAFT-*.gmi`). The 2026 audit found them to be the worst offenders: report skeletons, no first person, fabricated details. Review them first and most thoroughly.
- The generated `html/` and `md/` copies of a post are never edited; they refresh on the next Gemtexter run

## Instructions

### 1. Read Reference Posts First

Read 2-3 posts from 9+ months ago to absorb the authentic voice. Look at files dated before the current month minus 9. Examples of good reference posts:

- `2021-09-12-keep-it-simple-and-stupid.gmi.tpl`
- `2022-09-30-after-a-bad-nights-sleep.gmi.tpl`
- `2022-12-24-ultrarelearning-java-my-takeaways.gmi.tpl`

### 2. Don't Over-Edit

**Important**: Many published posts already have a natural human voice. Before making changes:

- Read the post first to assess its current state
- If it already sounds conversational and personal, leave it alone
- Focus on posts with obvious LLM patterns (formal openings, hedging, over-explanation)
- Technical posts with code examples are often already well-written

### 3. Identify LLM Patterns to Remove

Rewrite text that contains the LLM tells cataloged in
[references/patterns-and-examples.md](references/patterns-and-examples.md)
(opening structures, corporate/marketing language, hedging, over-explanation,
formal transitions, passive constructions, third-person distance). For the
exhaustive 29-pattern catalog with before/after examples, see
[references/signs-of-ai-writing.md](references/signs-of-ai-writing.md).

### 4. Apply Human Writing Patterns

**Voice:**
- Use "I" for personal experience and opinion
- Use "you" when addressing the reader directly
- Use contractions: don't, it's, I'm, you'll, they're
- State opinions directly: "I think", "Honestly", "Kind of", "Pretty much"

**Sentence structure:**
- Break long sentences into shorter ones
- Use dashes (—) for emphasis and asides
- Parenthetical asides for casual comments
- Mix sentence lengths for rhythm

**Tone:**
- Conversational but not juvenile
- Personal anecdotes and experience
- Occasional humor where appropriate
- Direct statements without hedging
- "Anyway," "So," "By the way," for natural flow

**Practical examples:**
- Draw from personal experience
- Use specific details over generalizations
- Show, don't tell

Concrete before/after rewrite pairs are in
[references/patterns-and-examples.md](references/patterns-and-examples.md).

### 5. Gemtext Format Constraints

Gemtext has no Markdown bold/italic and a fixed post structure. Follow the
shared foo.zone conventions in
[references/gemtext-conventions.md](references/gemtext-conventions.md) (file
rules, format constraints, TOC, links, images/diagrams).

### 5a. Structure, Readability and Visuals

A human has to be able to read the post top to bottom:

- Order the sections so each one builds on the previous one. Explain a concept before it's used, and fix stale "above/below" references after reordering.
- Keep bullet points short (one or two sentences). Move longer explanations into a `###` sub-section right after the list.
- Define jargon and abbreviations on first use.
- Prefer real SVG diagrams over ASCII box diagrams and text tables.
- Keep plain command output as text. Use real screenshots only for TUIs and colored dashboards.
- Group related phone and watch screenshots into compact rows of two or more;
  follow the screenshot-row guidance in the shared gemtext conventions.

Details, the headless screenshot recipe and examples are in
[references/structure-and-visuals.md](references/structure-and-visuals.md).

### 6. Preserve What Works

Do NOT change:
- Technical accuracy
- Code blocks and commands
- Links and URLs
- ASCII art (decorative pictures; explanatory box diagrams may become SVGs, see 5a)
- The core information being conveyed
- Personal anecdotes that already sound human
- Direct quotes from sources (only rewrite your own commentary)

### 7. Process Each File

1. Read the target `.gmi.tpl` or standalone `.gmi` file
2. Identify sections that sound LLM-generated
3. Rewrite using human patterns
4. Preserve all technical content, links, code blocks
5. Show a diff before writing
6. Write the updated file

### 8. Check for Leftover Errors, Not Just Style

LLM-assisted edits leave mistakes that a pure style pass misses. While rewriting, also check:
- Sign-off email addresses and names against what the other posts use (never leave an invented address)
- Leaked tooling text such as "(line 215)", "From notes: ...", `&lt;nil&gt;`, or a stray `*`
- Part-number cross-references in series posts ("Part 5" vs "Part 6")
- Lines corrupted by a bad paste (a word split by many spaces)
- Snippets and recipes that were never run as printed. Run every one of them, including the cleanup commands and multi-step recipes (e.g. a PID that means something else inside a container), and compare the real output with the post
- "Available since version X" claims. Check the changelog or test the old version in a container (Bash features, `kubectl` flags, kernel features)
- Slides, screenshots and captions that repeat a mistake which was fixed in the text
- Sections that contradict each other after several edit rounds. Don't guess which one is right; ask the author.

### 9. Retrospective Audits of All Posts

When asked to audit the whole blog for AI-sounding text:
1. Build the file list: all `*.gmi.tpl`, plus standalone `*.gmi` without a `.tpl` sibling (skip `gemfeed/index.gmi`, it is generated). About 120 files / 230k words in 2026.
2. Split it into date-ordered batches of about 27k words each and run one reviewer per batch in parallel. Each reviewer reads the reference files and three known-human posts first, reads every file completely, and writes proposals (line, severity, exact original text, why, proposed text) to a scratchpad file instead of editing.
3. Treat posts before Dec 2022 as human by definition. Only flag later insertions there; `git log -p` shows them. The oldest ~35 posts came back clean in 2026.
4. Expect the heaviest findings in the SRE series (2023-2026), the f3s series, "Random Weird Things" list posts, release notes, and DRAFT files.
5. Apply proposals per batch (one worker per proposals file), edit the `.gmi.tpl` sources only, and leave committing to the user unless they say otherwise. The user reviews the diff by hand.
6. Run the reviewers and apply workers as **cloud** agents by default ([cloud-agents](../cloud-agents/SKILL.md)): the sources are pushed to `snonux/foo.zone`, branch `content-gemtext` (checkout `~/git/foo.zone-content/gemtext`). Paste each its file list; point it at this skill in `https://github.com/snonux/dotfiles/tree/master/prompts/skills/blog-writing-style/`. Cloud reviewers return proposals in their report instead of a scratchpad file; cloud apply workers commit on their own branch, never `content-gemtext`, and the user reviews that branch's diff. Unpushed local edits keep the batch local.

### 10. Related Skills

When using `gemtexter`'s compose-blog-post reference or `update-blog-post`, apply this writing style proactively to ensure new content sounds human from the start. Reference this skill when writing or editing any blog content.

For the full Wikipedia-based pattern catalog (voice calibration, personality/soul, the 29 numbered AI patterns, and the complete worked example), see [references/signs-of-ai-writing.md](references/signs-of-ai-writing.md).
