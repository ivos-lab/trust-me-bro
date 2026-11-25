---
name: research
description: Research a question against primary sources and save a dated, cited note in docs/research/. Use when the person asks to research a topic, compare tools or libraries, or check facts before a decision.
---

# Research a question

A research note is a dated snapshot. It records what the sources said on the day you read them, so a teammate can see why a decision went one way and when to check again. If your tool can run a background agent, give the reading to one so the main session can keep working.

1. Restate the question in one sentence, with the decision it feeds. If the question is vague, ask the person before you read.
2. Read primary sources: official docs, release notes, source code, issue trackers, specs and this repo's own files. Use a blog or forum post only when no primary source covers the point, and say so in the note.
3. For anything versioned, record the version and the date you read it. When sources disagree, write down both sides and say which one you trust and why.
4. Write the note to `docs/research/YYYY-MM-DD-<slug>.md`, with today's date and a short slug such as `2026-11-24-spacetimedb-godot-client`. Use the shape below.
5. Give the person the answer in 3 to 6 bullets, the note's path, and any open question that blocks the decision. A Linear research issue keeps its output on the issue, so add a short summary they can post there.

## Note shape

```md
# <Question>

Researched <date>. <Versions and dates that matter.>

## Answer

<The short answer in plain language: what is known, what is uncertain, and the decision it supports.>

## Findings

- <Claim>; <link to the source>

## Sources checked

- <Each primary source you read>

## Open questions

- <What stays unresolved, or "None">
```

## Rules for every note

- Link the source of every claim that matters. Quote only where the exact wording matters; paraphrase the rest.
- Mark your own conclusions with "(inference)".
- Cite public sources and paths inside this repo only, because every teammate reads the note.
- Leave an older note as it is. When the facts change, write a new dated note and link the older one.

Done when the note exists in `docs/research/` and the person has the bullets and the path.
