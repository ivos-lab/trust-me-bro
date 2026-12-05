---
name: open-pull-request
description: Prepare and open a pull request into dev that follows Team Conventions. Use when the person asks to open or prepare a pull request, or says the work on a branch is done.
---

# Open a pull request

1. Check the branch. It is not `main` or `dev`, and its name is `<type>/<short-name>`.
2. Check the commits with `git log --oneline origin/dev..HEAD`. Each one reads `type(scope): summary` and does one thing. If a commit breaks the rule and is not pushed yet, offer to fix it. A pushed commit stays as it is, because rewriting it needs a force-push.
3. Bring in the latest `dev` with `git fetch origin` and `git merge origin/dev`. Resolve conflicts by the rules in `AGENTS.md`. Then run the checks in `AGENTS.md`.
4. Check the size with `git diff --stat origin/dev...HEAD`. Team pull requests stay at 450 changed lines or fewer. If this one is bigger, tell the person and suggest where to split it.
5. Write the title in the commit format, such as `feat(game): add lobby code screen`.
6. Write the body from `.github/PULL_REQUEST_TEMPLATE/<type>.md`, where `<type>` is the branch type. Fill every section, and tick only the boxes that are true. Leave a check you could not run unticked and say why, such as no real phone or no 4-to-6-phone network test. If the template is missing, write what changed and why, how you checked it, the scene files you changed, and the linked issues.
7. Link issues with one `Closes IV-<n>` line each. To mention an issue without closing it, write `Related to IV-<n>`.
8. Show the person the title and body, and ask who should review. After they approve, push the branch and run `gh pr create --base dev --title "<title>" --body-file <file> --reviewer <name>`.

Done when the pull request exists with base `dev`, its `Closes` lines and a reviewer, or the person has the title and body to open it themselves.
