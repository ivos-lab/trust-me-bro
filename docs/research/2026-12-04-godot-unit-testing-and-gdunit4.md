# Where should Trust Me Bro use unit tests, and does Godot 4.7 need GdUnit4 or only the built-in assert?

Researched 4 Dec 2026 to guide IV-176 (`[S-63] Set up GdUnit4 tests`) and team testing scope. Project target: Godot `4.7` in `game/project.godot` (the team edits with 4.7.2), GDScript-only client per [ADR 0001](../adr/0001-keep-the-client-in-gdscript.md). Frameworks checked on 4 Dec 2026: GdUnit4 (`godot-gdunit-labs/gdUnit4`, latest stable release v6.2.3 published 1 Nov 2026; `master` is the unreleased v7.0.0), `godot-gdunit-labs/gdUnit4-action` (`@v1`), GUT (`bitwes/Gut`, v9.7.x), and Godot 4 stable `@GDScript.assert()` docs. `(inference)` marks project conclusions; everything else comes from the cited sources.

## Answer

- **Yes, use unit tests for game rules and data, not for visuals.** Plain-GDScript rules (`LobbyRules`, reconnect and host-handover queues, role assignment, checks, verdicts, blue/red bar math, meeting votes, and win conditions) run fast with zero phone setup and protect core invariants such as never scoring without running a check and never leaking a player's role or a post's factuality `(inference)`.
- **Built-in `assert()` is not a unit test framework.** Godot's `assert()` is a runtime debug check that halts on the first failure, is stripped out of release builds, and has no test discovery, test isolation, reports, mocks, signal assertions, or CI exit codes. Keep `assert()` for internal invariants in game scripts; use a test framework for automated tests.
- **GdUnit4 is enough on its own — no second plugin is needed for `game/`.** GdUnit4 supports pure GDScript unit tests, parameterized and fuzzed tests, signal assertions, scene input simulation (`scene_runner`), orphan-node leak checks, headless CLI runs, and JUnit XML reports. Skip the GdUnit4 C# adapter because `game/` is GDScript-only ([ADR 0001](../adr/0001-keep-the-client-in-gdscript.md)).
- **Pin GdUnit4 v6.2.3 for Godot 4.7.2.** The GdUnit4 README compatibility table lists v6.2.x for Godot 4.5 to 4.7.1, and `master (v7.0.0)` for 4.7, 4.7.1 and 4.8.dev7. `master` is a development branch with no release tag, so it cannot be pinned. Neither row names 4.7.2, but v6.2.3 shipped on 1 Nov 2026, after Godot 4.7.2 (18 Aug 2026), and fixes a Godot 4.7 editor bug (inference: a patch release such as 4.7.2 keeps the 4.7 API). IV-176 confirms it by running the tests on 4.7.2.
- **CI support is ready when the team enables it.** `godot-gdunit-labs/gdUnit4-action` runs GdUnit4 headlessly in GitHub Actions and fails pull requests on non-zero exit codes. IV-176 keeps CI out of scope; IV-68 (`[S-5] CI rules (later)`) decides which checks run on pull requests.
- **Write tests when adding or fixing rules, not on every UI tweak.** Add unit tests in the same PR as any rule script or rule bug fix, plus one shared data-validation suite for all situation `.tres` files `(inference)`.

## Findings

### 1. Why built-in `assert()` is not enough

- `@GDScript.assert(condition, message)` evaluates only in debug builds and when running from the editor. Exported release builds skip `assert()` calls and any code inside them; [Godot `@GDScript` docs](https://docs.godotengine.org/en/stable/classes/class_@gdscript.html).
- A failed `assert()` pauses execution in the editor debugger and aborts the call stack instead of recording one failure and continuing the remaining test cases; [Godot `@GDScript` docs](https://docs.godotengine.org/en/stable/classes/class_@gdscript.html).
- Godot ships no built-in GDScript unit test runner, test discovery, per-test setup/teardown lifecycle, JUnit XML reporter, mocking/spying tool, or orphan-node leak reporter `(inference)`.

### 2. How unit tests run in Godot 4 with GdUnit4

- **Installation and layout:** GdUnit4 installs as an editor plugin under `game/addons/gdUnit4/` and runs GDScript test suites placed in `game/tests/` that extend `GdUnitTestSuite`; [GdUnit4 repo](https://github.com/godot-gdunit-labs/gdUnit4).
- **Editor and CLI execution:** Developers run suites inside the Godot editor dock or from the command line using `addons/gdUnit4/runtest.cmd` (Windows), `addons/gdUnit4/runtest.sh` (macOS/Linux), or direct Godot CLI invocation against `res://addons/gdUnit4/bin/GdUnitCmdTool.gd` with `--headless`, `--path`, and `-a res://tests/`; [GdUnit4 command-line docs](https://godot-gdunit-labs.github.io/gdUnit4/).
- **Godot 4.7 compatibility:** the [GdUnit4 README](https://github.com/godot-gdunit-labs/gdUnit4/blob/master/README.md) table lists v6.1.x for Godot 4.5 to 4.6.3, v6.2.x for 4.5 to 4.7.1, and `master (v7.0.0)` for 4.7, 4.7.1 and 4.8.dev7. The latest release is [v6.2.3](https://github.com/godot-gdunit-labs/gdUnit4/releases/tag/v6.2.3) (1 Nov 2026), which includes "GD-1348: Fixing font size error on a fresh Godot 4.7 editor". v7.0.0 has no release yet.
- **Headless runs in v6.2.3:** the CLI runner refuses headless mode unless you pass `--ignoreHeadlessMode`, and warns that UI tests do not work headless because Godot does not deliver `InputEvent`s in headless mode; `addons/gdUnit4/src/core/runners/GdUnitTestCIRunner.gd` in v6.2.3. Pure rule tests are not affected (inference).
- **Android export hygiene:** Configure export preset exclude filters (`res://tests/*, res://addons/gdUnit4/*`) so neither tests nor the test plugin enter Android APKs; [GdUnit4 docs](https://godot-gdunit-labs.github.io/gdUnit4/). Note that `game/export_presets.cfg` does not exist on `origin/dev` yet.
- **Alternative checked (GUT):** [bitwes/Gut](https://github.com/bitwes/Gut/releases) (`v9.7.x`) supports Godot 4.7 (including fixes for Godot 4.7's stricter typed return checks on doubles) and is GDScript-only. Keep GdUnit4 as the default because the project paper, Testing Conventions, `AGENTS.md`, and IV-176 already select GdUnit4, and GdUnit4 ships a richer `scene_runner` and an official GitHub Action `(inference)`.

### 3. What GdUnit4 makes possible for `game/`

- **Pure GDScript unit tests:** Instantiate plain `RefCounted` classes (such as `LobbyRules` and `LobbyState` in `game/gameplay/lobby/`) directly in memory with a seeded `RandomNumberGenerator`, assert return values and state mutations, and run dozens of cases in milliseconds; [GdUnit4 repo](https://github.com/godot-gdunit-labs/gdUnit4), [`game/gameplay/lobby/lobby_rules.gd`](../../game/gameplay/lobby/lobby_rules.gd).
- **Parameterized tests and fuzzing:** Feed tables of inputs or generated fuzzed inputs into one test method to verify boundary cases (display name lengths, empty/malformed lobby codes, vote ties, timer edge cases) without copy-pasting tests; [GdUnit4 docs](https://godot-gdunit-labs.github.io/gdUnit4/).
- **Signal assertions (`assert_signal`):** Verify that child scenes or network transports emit exact signals with expected arguments (`parent passes in, child signals up` rule in [`AGENTS.md`](../../AGENTS.md)); [GdUnit4 docs](https://godot-gdunit-labs.github.io/gdUnit4/).
- **Scene interaction (`scene_runner`):** Load a `.tscn` scene in a test viewport, simulate touch/mouse/key actions, advance frames, and assert resulting state or signals; [GdUnit4 docs](https://godot-gdunit-labs.github.io/gdUnit4/).
- **Mocks and spies:** Stub or observe dependencies (for example, mocking `NetworkTransport` when testing UI or controller code without opening real sockets); [GdUnit4 docs](https://godot-gdunit-labs.github.io/gdUnit4/).
- **Orphan-node leak detection:** Automatically flags nodes created during a test that are never freed, catching memory leaks important on low-end Android phones; [GdUnit4 docs](https://godot-gdunit-labs.github.io/gdUnit4/).
- **Headless multi-peer LAN integration tests:** Create one host and 4–6 peers with `ENetMultiplayerPeer` on `127.0.0.1` inside one headless Godot process (each peer attached to its own branch and `SceneMultiplayer` instance) to verify join flow, hidden-information isolation, and shared state sync `(inference)`. The team's Testing Conventions draft plans LAN tests in this shape.

### 4. CI integration

- `godot-gdunit-labs/gdUnit4-action@v1` installs the configured Godot version on a GitHub Actions runner (`ubuntu-latest`), runs GdUnit4 against `res://tests`, exports JUnit XML reports, and fails the job on non-zero exit codes; [gdUnit4-action repo](https://github.com/godot-gdunit-labs/gdUnit4-action).
- Because `IV-176` notes that CI checks belong to IV-68, setting up clean headless CLI execution in IV-176 unblocks CI without adding premature workflow maintenance `(inference)`.

### 5. Recommended test scope and cadence for Trust Me Bro `(inference)`

| Tier | What to test | Why it earns its keep | When to write |
| --- | --- | --- | --- |
| **1. Pure game rules (must-have)** | `LobbyRules` (code generation with seeded RNG, join validation, capacity 4–6, start gating), drop/rejoin rules (IV-75), host-handover queue (IV-76), role assignment (1 Peddler, rest Citizens), checks -> results -> evidence cards, verdicts and blue/red bar math (including the rule that players cannot score without checking), Peddler fake upload and interfere rules, meeting vote tallies (ties, skip majority, Spectator transition), match timer pause/end, win conditions | Fast, deterministic, zero phone setup, catches logic regressions before 4–6 phone playtests, and doubles as the spec for the future C# `server/` module | Same PR as every new rule script and every rule bug fix |
| **2. Data and hidden-info guards (high value, low effort)** | Parameterized validation of every `.tres` under `game/data/situations/resources/` (valid segments, non-empty claims/posts, valid factuality, sources); unit tests on host-to-client state serializers proving roles, private evidence cards, and post factuality never enter another player's payload | Catches broken content files early and enforces the social-deduction rule that a leaked role ends the match | Once for situation data (automatically covers future `.tres` files); alongside every network message builder |
| **3. Selective scene and LAN integration (after loop stabilizes)** | Headless ENet tests on `127.0.0.1` with 1 host + 4–6 peers (join, hidden-info isolation, shared state sync, host handover); targeted `scene_runner` + `assert_signal` tests on critical touch screens (verdict controls, meeting vote screen) | Proves networking and scene wiring match the rules without needing 6 physical phones on every edit | After core LAN match loop works; before playtest milestones |
| **4. Parity tests (later, online phase)** | Replay the same seeded action log through GDScript rules (GdUnit4) and C# SpacetimeDB reducers (TUnit) and assert equal final state | Prevents LAN (GDScript) and online (C#) rules from drifting apart after ADR 0001 | Once `server/` C# reducers exist |
| **Skip (do not unit test)** | Layout, fonts, colors, animations, shaders, audio feel, touch ergonomics, thin click-to-signal wiring, Godot engine internals | Brittle in unit tests and cannot measure low-end Android feel; verify on real phones instead | Manual check on target phones |

## Sources checked

- Godot 4 stable docs: `@GDScript` (`assert()`) — https://docs.godotengine.org/en/stable/classes/class_@gdscript.html
- GdUnit4 repository and releases (`godot-gdunit-labs/gdUnit4`) — https://github.com/godot-gdunit-labs/gdUnit4 and https://github.com/godot-gdunit-labs/gdUnit4/releases
- GdUnit4 documentation (CLI runner, scene runner, signal assertions, mocking/spying, fuzzing, orphan detection, export filters) — https://godot-gdunit-labs.github.io/gdUnit4/
- GdUnit4 GitHub Action (`godot-gdunit-labs/gdUnit4-action`) — https://github.com/godot-gdunit-labs/gdUnit4-action
- GUT releases (`bitwes/Gut`) — https://github.com/bitwes/Gut/releases
- Repo files: [`AGENTS.md`](../../AGENTS.md), [`GLOSSARY.md`](../../GLOSSARY.md), [`docs/adr/0001-keep-the-client-in-gdscript.md`](../adr/0001-keep-the-client-in-gdscript.md), [`game/project.godot`](../../game/project.godot) (`origin/dev`), [`game/gameplay/lobby/lobby_rules.gd`](../../game/gameplay/lobby/lobby_rules.gd) (`origin/dev`), [`game/network/README.md`](../../game/network/README.md) (`origin/dev`)

## Open questions

- **CI trigger timing:** IV-68 decides whether GdUnit4 runs on every PR into `dev`, and whether headless LAN ENet tests run in CI or only locally.
