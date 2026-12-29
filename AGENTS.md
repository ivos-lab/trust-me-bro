# trust-me-bro

Trust Me Bro is a 2D multiplayer social deduction game made for a capstone study. Four to six Grade 9 students play on their own Android phones over LAN. Citizens walk a small town, check posts at workstations and give verdicts, while a hidden Peddler plants fakes. At meetings, players argue with evidence cards and vote. [`GLOSSARY.md`](GLOSSARY.md) shows how these ideas fit together.

The game trains civic online reasoning: who is behind a post, what the evidence is, and what other sources say. Other fake-news games reward a correct label, so players guess and learn to doubt everything. This game **rewards the check**: points, cards and arguments come from checks a player actually ran. Everything else is open to ideas that make it fun, such as bluffing, luck, chaos and jokes. If a change would let a player score, win an argument or skip ahead without checking, raise it with the person before you build it.

## Where things are

- `game/`: the Godot 4 client, in GDScript only, for LAN and online play ([ADR 0001](docs/adr/0001-keep-the-client-in-gdscript.md)). Each folder's README says what the folder owns; read it before adding files there.
- `game/assets/STYLE.md`: colours, text sizes, buttons, shadows and motion. Read it before you build or change a screen.
- `server/`: the SpacetimeDB module in C#, for online play after LAN works. For server work, read SpacetimeDB's agent docs at https://spacetimedb.com/llms.txt and trust them over memory.
- [`GLOSSARY.md`](GLOSSARY.md): the game's words, for names in code, scenes, UI text and tests.
- `docs/adr/`: team decisions that are hard to reverse. Read the ones that touch your area.
- `docs/research/`: dated notes with sources, written with the `research` skill. Each one describes the day it was written.
- Linear: each issue's acceptance criteria, plus the Team Conventions, GDScript Code Conventions, Definition of Done and Testing Conventions documents. This file is the short version, and Linear wins when the two disagree.

## Check your work

Run these from the repo root. `godot` stands for your Godot 4 executable.

- `godot --headless --path game --import` imports assets. Run it on a fresh clone, and after you add files outside the editor, so that Godot writes their `.uid` files.
- `godot --headless --path game --quit-after 300` boots the main scene. A pass means zero `SCRIPT ERROR` lines in the output, not only exit code 0.
- `godot --headless --path game --check-only -s res://<path>.gd` parses one script. It can report a false "Identifier not found" for autoloads.
- Tests use GdUnit4 in `game/tests/`, as Testing Conventions describes.

A change is done when it meets the issue's acceptance criteria and the Definition of Done: it runs on a low-end Android phone, all text is in English, and anything that touches the network passes a test on 4 to 6 phones. Say which of these you could not check. Headless runs cannot judge layout or feel, so ask the person to look.

## Git

- Branch from `origin/dev` as `<type>/<short-name>`: `feat` for a story, `chore` for an enabler, `research`, `fix` for a bug, `improve` for an improvement. Leave the issue number out of the name.
- Commit as `type(scope): summary`. Types: `feat`, `fix`, `improve`, `chore`, `research`, `docs`, `test`, `ci`. Scopes: `game`, `server`, `assets`, `repo`, `bindings`, `deps`. The summary is an instruction, lowercase, with no period, at most 72 characters. One change per commit.
- To update a branch, merge `origin/dev` into it. Never rebase, never force-push, and never push to `main` or `dev`. Hooks block these in Claude Code and Codex.
- Pull requests go into `dev`, with one `Closes IV-<n>` line per issue, and merge with a merge commit. Ask before you push or open one.
- Read Linear freely. Change something there only when the person asks for that exact change.

## Godot

- Write Godot 4 code for the version in `config/features` of `game/project.godot`. Much GDScript online is Godot 3 (`yield`, `onready`, `export`, `KinematicBody2D`, `TileMap`), so check the class reference.
- Scene and resource files (`.tscn`, `.tres`) belong to the editor. Change them through the editor or a connected Godot MCP. If you must write one by hand, keep it minimal, then run the import command. Never resolve a merge conflict inside one: keep one side whole and redo the other side in the editor.
- Commit each `.uid` and `.import` file together with its file, and keep a file's UID once it has one. Move, rename and duplicate files inside the editor.
- Hidden information stays with whoever runs the match. Send roles, private cards and the Peddler's actions only to the player allowed to see them. A leaked role ends the match.
- Players use touch on a low-end Android phone: no hover, no right-click, no keyboard.

## GDScript

Before writing or editing `.gd` files in `game/`, read and follow the `GDScript Code Conventions` document in Linear. When this file and that document disagree, `GDScript Code Conventions` wins.

## Code that reads well

- Type every variable, parameter and return value.
- Name things with the glossary's words and the GDScript style guide. Data names lead with the noun (`posts_saved`); function names lead with a verb (`give_verdict()`).
- When a change adds or renames a game term, update `GLOSSARY.md` in the same pull request.
- Comments state a rule or invariant the code follows. The story of a change belongs in the commit message.
- Keep game rules in plain scripts that know nothing about nodes, screens or networking, so tests can call them and the C# server module can be checked against them. Scenes show the state and send the player's input.
- Make scenes work on their own: a parent passes in what a child needs, and a child reports up with signals.
- Situations, posts and sources are data files, not code.

## Skills

Shared skills live in `.agents/skills/`, where Codex reads them. Each has a pointer in `.claude/skills/` for Claude Code. Edit the `.agents/skills/` copy, and keep each description the same in both places.
