---
name: make-release
description: Open the pull request that moves dev into main as a stable build, listing every issue it closes. Use when the person asks to make a release, ship a stable build, or merge dev into main.
---

# Make a release

A release is a pull request from `dev` into `main`. `main` holds only stable builds: what the team demos, playtests and hands in. Merging a release moves every issue it lists with `Closes` to Done in Linear, so the list must be complete.

1. Run `git fetch origin`. List the pull requests merged into `dev` since the last release with `git log --merges --oneline origin/main..origin/dev`.
2. Collect every `Closes IV-<n>` line from those pull requests with `gh pr view <number> --json body`.
3. Ask the person whether `dev` is stable: the game opens on a low-end Android phone, and network features passed a test on 4 to 6 phones. Name each check you could not confirm.
4. Draft the title, such as `Release: playtest build 2`. Write the body from `.github/PULL_REQUEST_TEMPLATE/release.md`: the build's purpose, every `Closes IV-<n>` line, a plain-language changelog, the stability checks, and known bugs as `Related to IV-<n>` lines so they stay open. If the template is missing, cover the same parts.
5. After the person approves, run `gh pr create --base main --head dev --title "<title>" --body-file <file>`. The release merges with a merge commit, and `dev` stays after the merge. The person who opens a pull request merges it, so leave the merge to them.

Done when the release pull request exists with every closed issue listed, or the person has its title and body.
