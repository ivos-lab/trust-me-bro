# trust-me-bro

A 2D Multiplayer Social Deduction Game for Practicing Fact-checking Skills Among Junior High School Students.

## Project Structure

- **`game/`** – Godot game client, including scenes, scripts, and assets.
- **`server/`** – SpacetimeDB backend, handling game logic, multiplayer synchronization, and database operations.

## Working with AI agents

The repo is set up for Claude Code and Codex, and for T3 Code, which runs them. [`AGENTS.md`](AGENTS.md) holds the rules every agent reads.

- **Linear access**: in Claude Code, approve the `linear` server when asked, then sign in through `/mcp`. In Codex, trust the project, then run `codex mcp login linear`. Each person signs in with their own account.
- **Guardrails**: Claude Code (`.claude/hooks/`) and Codex (`.codex/rules/`) block rebasing, force-pushing and pushing to `main` or `dev`. The Claude Code hook needs Claude Code 2.1.295 or later. Codex loads its rules only in a trusted project.
- **Shared skills**: `start-issue`, `open-pull-request`, `make-release` and `research`, in [`.agents/skills/`](.agents/skills/).
- **Personal setup stays out of the repo**: your own skills and local settings (`.claude/settings.local.json`, `CLAUDE.local.md`, `AGENTS.override.md`).
