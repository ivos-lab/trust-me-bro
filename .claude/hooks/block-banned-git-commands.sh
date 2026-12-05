#!/usr/bin/env bash
# Blocks the git commands Team Conventions ban: rebasing,
# force-pushing, and pushing to the long-lived branches (main, dev)
# Claude Code runs this before a Bash or PowerShell call that starts with git
# (the "if" filters in .claude/settings.json) and passes the call as JSON on stdin.
# Exit code 2 blocks the call and shows the message on stderr to the agent.
# If the script itself fails, "onFailure": "block" blocks the call too.
# Plain bash and grep only, so it runs in Git Bash on Windows without jq.

IFS= read -r -d '' input

# Most calls never mention git. Bash builtins settle those without starting
# another process, which keeps the hook fast on Windows.
case "$input" in
  *git*) ;;
  *) exit 0 ;;
esac

# The "command" value of the JSON input, quotes included and still JSON-escaped.
command=$(printf '%s' "$input" | grep -oE '"command"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' | head -n 1)
[ -z "$command" ] && exit 0

# A git call starts the command or follows ; & | ( or an escaped newline,
# so "git rebase" inside a quoted commit message or prompt does not count.
command_start='(:[[:space:]]*"[[:space:](]*|[;&|(][[:space:]]*|\\n[[:space:]]*)'
# Options that may sit between "git" and its subcommand, such as -C game or --no-pager.
git_options='([[:space:]]+(-[Cc][[:space:]]+[^[:space:]]+|--[[:alnum:]-]+(=[^[:space:]]+)?|-P))*'
git_call="${command_start}git${git_options}[[:space:]]+"
# A word ends at a space, a shell separator, a JSON escape such as \n, or the closing quote of the command string.
word_end='([[:space:]");&|]|\\)'
protected_branch='(main|dev)'

block() {
  echo "Blocked by team rule: $1 Team Conventions in Linear explain why." >&2
  exit 2
}

matches() {
  printf '%s' "$command" | grep -qE "$1"
}

if matches "${git_call}(rebase|pull[^|;&]*[[:space:]](--rebase|-r))${word_end}"; then
  block "never rebase. To update your branch, run: git fetch origin && git merge origin/dev"
fi

if matches "${git_call}push[^|;&]*[[:space:]](--force[^[:space:]\"]*|-[[:alnum:]]*f[[:alnum:]]*|\\+[^[:space:]\"]+|--mirror|--all)${word_end}"; then
  block "never force-push, and push one branch at a time."
fi

if matches "${git_call}push[^|;&]*[[:space:]:/]${protected_branch}${word_end}"; then
  block "never push to main or dev. Push your own branch and open a pull request into dev."
fi

# A bare "git push" pushes the current branch, so check which branch is checked out.
if matches "${git_call}push${word_end}"; then
  current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
  if printf '%s' "$current_branch" | grep -qxE "$protected_branch"; then
    block "you are on $current_branch, and nobody pushes to it. Switch to your own branch first."
  fi
fi

exit 0
