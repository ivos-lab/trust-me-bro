---
name: start-issue
description: Start work on a Linear issue (IV-<n>) - read it, create the branch from dev, and list what done means. Use when the person asks to start, pick up or work on an issue.
---

# Start an issue

1. Read the issue with `get_issue`, then its comments with `list_comments`; decisions often land in comments. Change nothing in Linear.
2. Name the branch `<type>/<short-name>`:
   - The type comes from the issue's label: Story is `feat`, Enabler is `chore`, Research is `research`, Bug is `fix`, Improvement is `improve`.
   - The short name is 2 to 4 lowercase words joined by hyphens that say what the branch does, such as `feat/create-room`.
   - Leave out the issue number. Linear's suggested branch name includes it, so ignore that suggestion.
3. Confirm the branch name with the person. If they have uncommitted changes, ask what to do with them first.
4. Run `git fetch origin`, then `git switch -c <branch> origin/dev`.
5. Before writing code, give the person:
   - The acceptance criteria as a checklist, plus the Definition of Done items that apply: it runs on a low-end Android phone, all text is in English, and network features are tested on 4 to 6 phones.
   - The scene files (`.tscn`) you expect to edit, as a draft comment for them to post on the issue. Team Conventions allow one editor per scene at a time.
   - Whether the issue needs a picture, such as an icon, prop, background or minigame scene. If it does, tell them to run `make-asset` before building that screen.
   - Any open question on the issue that blocks the work, and any game word the glossary does not cover.

Done when the branch exists on top of the latest `origin/dev`, and the person has the checklist and the draft comment.
