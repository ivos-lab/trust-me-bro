# SpacetimeDB client options for a Godot 4 mobile game

Researched 24 Nov 2026 for the client-language decision. Versions on that day: SpacetimeDB v2.16.1 (released 2026-11-20), NuGet `SpacetimeDB.ClientSDK.Godot` 2.16.1, Godot 4.7.2-stable (2026-08-18). The `stable` Godot docs are 4.7. SpacetimeDB docs pages carry the label "Version: 2.0.0" even though the current release is 2.16.1, so the docs label lags the release number. Repo stars and dates come from the GitHub API on 24 Nov 2026. "(inference)" marks my reasoning; everything else comes from the cited source.

## Answer

- **Official support is C# only.** SpacetimeDB lists four client SDKs: Rust, C#, TypeScript and Unreal (C++ and Blueprint). Unity and Godot reuse the C# SDK code. The first-party Godot SDK shipped in v2.3.0 (2026-05-27). It requires Godot 4.6.2 .NET or later. There is no official GDScript SDK, and SpacetimeDB declined a GDScript demo because it was built on a community SDK.
- **The C# SDK is built to run inside Godot .NET.** It parses messages on its own thread. `FrameTick()` applies updates on the main thread, called from `STDBUpdateManager._Process`. Nobody documents running it on Android: not Clockwork Labs, not the community. Godot still calls C# on Android "experimental" and cannot export C# to the web.
- **Two community GDScript SDKs exist, and both are risky.** flametime's SDK has 292 stars, several contributors and its last release on 2026-07-18. plaught-armor's hard fork has 9 stars and one maintainer, and is tested up to SpacetimeDB 2.10. Both trail the 2.16 server, they disagree on which wire protocol still works, and neither documents an Android test. A student team can use one only by pinning the server version and testing on real phones early (inference).
- **No precedent exists for Godot plus SpacetimeDB on Android or any mobile platform.** Public Godot precedents are desktop or web only: the official Blackholio demo (all C#), SandboxRPG (all C#), metin2-godotime (GDScript SDK, Web and Linux builds), Rust GDExtension demos and one stale hybrid plugin from 2025. BitCraft, SpacetimeDB's flagship game, uses Unity and runs on PC.
- **Decision this supports:** to keep the rules in one place, the simplest option is to run SpacetimeDB on a laptop for LAN play too (option D). That option still depends on a client SDK working on the team's phones, which no one has shown. Hybrid (B) and all-C# (C) make every teammate use the .NET editor, rely on Godot's experimental C# Android support and lose web export. A one-day Android connection test should come before any choice (inference).

## Findings

### 1. Official SDKs and Godot .NET

- The client SDK list is Rust, C#, TypeScript and Unreal. Unity appears under C#. Godot is not on either page; [Clients](https://spacetimedb.com/docs/clients), [Language support](https://spacetimedb.com/docs/intro/language-support) (docs v2.0.0). **Sources disagree:** the Godot tutorial and the NuGet package exist, but these overview pages leave Godot out.
- v2.3.0 (2026-05-27) brought "first-party Godot support" as "a complete C# SDK integration"; [release v2.3.0](https://github.com/clockworklabs/SpacetimeDB/releases/tag/v2.3.0).
- The tutorial requires "Godot 4.6.2 .NET Version or later" and the .NET SDK. Its project file targets `net8.0`, switching to `net9.0` for Android; [Godot tutorial](https://spacetimedb.com/docs/tutorials/godot), [part 2](https://spacetimedb.com/docs/tutorials/godot/part-2), [Blackholio `blackholio.csproj`](https://github.com/clockworklabs/SpacetimeDB/blob/master/demo/Blackholio/client-godot/blackholio.csproj).
- NuGet `SpacetimeDB.ClientSDK.Godot` 2.16.1 (2026-11-20) targets net8.0 and depends on GodotSharp >= 4.6.2. Its README says "The Godot SDK uses the same code as the C# SDK"; [NuGet](https://www.nuget.org/packages/SpacetimeDB.ClientSDK.Godot/). The plain C# SDK targets .NET Standard 2.1; [NuGet](https://www.nuget.org/packages/SpacetimeDB.ClientSDK/).
- **Threading:** "It is not advised to run `FrameTick` on a background thread", and "the SDK already does most of the work for parsing messages on a background thread". In Godot, you either register with `STDBUpdateManager.Add(conn)` or call `FrameTick()` from your own `_Process`; [C# SDK reference](https://spacetimedb.com/docs/clients/c-sharp). In the source, `STDBUpdateManager` is a Node that calls `FrameTick()` for each connection in `_Process`. The client starts a "SpacetimeDB Network Thread" on every platform except Unity WebGL; [STDBUpdateManager.cs](https://github.com/clockworklabs/SpacetimeDB/blob/master/sdks/csharp/src/STDBUpdateManager.cs), [SpacetimeDBClient.cs](https://github.com/clockworklabs/SpacetimeDB/blob/master/sdks/csharp/src/SpacetimeDBClient.cs).
- **Transport:** the SDK uses .NET `ClientWebSocket` with the `v2.bsatn.spacetimedb` subprotocol. Its browser code covers Unity WebGL only (`#if UNITY_WEBGL`); there is no Godot web path; [WebSocket.cs](https://github.com/clockworklabs/SpacetimeDB/blob/master/sdks/csharp/src/WebSocket.cs).
- **Android:** neither the SDK docs, the README nor any release note mentions Android for Godot. A search of SpacetimeDB issues for "godot android" returns nothing. SpacetimeDB's CI runs a Godot test suite, and none of its issues mention Android (issues [#5923](https://github.com/clockworklabs/SpacetimeDB/issues/5923), [#5311](https://github.com/clockworklabs/SpacetimeDB/issues/5311)). As far as public sources show, it is untested on Android (inference).

### 2. Community GDScript and GDExtension SDKs

| SDK | Stars / last push | Versions | Coverage | Status |
|---|---|---|---|---|
| [flametime/Godot-SpacetimeDB-SDK](https://github.com/flametime/Godot-SpacetimeDB-SDK) (MIT, GDScript) | 292 / 2026-08-29; release v0.3.3 2026-07-18 | README: Godot 4.6.1+, SpacetimeDB 2.3.0+ | Subscriptions, reducers, BSATN codegen from a live server, tokens, GZIP (no Brotli), `threading = false` for web | **Several active contributors** (xDovos 217, l3dotdev 186, flametime 135 commits). Its quickstart still says "last tested" with 4.4.1 and SpacetimeDB 1.2.0, which disagrees with the README. Tables without a primary key are not cached |
| [plaught-armor/Godot-SpacetimeDB-SDK](https://github.com/plaught-armor/Godot-SpacetimeDB-SDK) (MIT, hard fork) | 9 / 2026-09-25; release v2.8.0 2026-08-28 | Godot 4.6+, SpacetimeDB 2.2.0 to 2.10.0 | v3 protocol, subscriptions, reducers, procedures, auth token exchange, reconnect, background BSATN parsing | **One maintainer.** The [asset store page](https://store.godotengine.org/asset/plaught-armor/spacetimedb-sdk/) marks 2.8.0 "unstable" and says "Built with AI assistance". The page claims web export and does not mention Android |
| [Naloween/SpacetimeDB-Godot-Plugin](https://github.com/Naloween/SpacetimeDB-Godot-Plugin) (MIT, C# wrapper for GDScript) | 18 / 2025-03-21 | SpacetimeDB 1.0 era | Autoload node emits table signals to GDScript | **Stale.** Its README says row types "cannot be transfered to GdScript" (rows arrive as untyped `Object`), and `Identity` fields do not cross |
| Rust GDExtension demos: [2-3-5-41/spacetime-gd-example](https://github.com/2-3-5-41/spacetime-gd-example), [kdletters/Godot-Rust-SpacetimeDB](https://github.com/kdletters/Godot-Rust-SpacetimeDB) | 9 / 2025-04-15; 1 / 2026-03-03 | not stated | Demos built on the Rust SDK through godot-rust | Examples, not SDKs. Android builds would need Rust cross-compiling (inference) |

- **The two GDScript SDKs disagree on the wire protocol.** The fork's README says "The legacy v2 sub-protocol was dropped in 2.0". On 2026-06-29, flametime's main contributor wrote that flametime still lacks v3. The current server source defines v1, v2 and v3 protocols, and the official C# SDK still asks for v2; [v2.rs](https://github.com/clockworklabs/SpacetimeDB/blob/master/crates/client-api-messages/src/websocket/v2.rs), [PR #5453 thread](https://github.com/clockworklabs/SpacetimeDB/pull/5453). The source code suggests v2 still works, but test it against the server version you pin (inference).
- SpacetimeDB closed the GDScript Blackholio client ([PR #5453](https://github.com/clockworklabs/SpacetimeDB/pull/5453), 2026-07-07) because "this is built on a community SDK rather than a SpacetimeDB SDK". In 2025 and Jan 2026 it said Godot had no timeline; [issue #2592](https://github.com/clockworklabs/SpacetimeDB/issues/2592).
- flametime's example project has an Android export preset (arm64 only, internet permission off). That shows nobody has tested Android networking with it (inference); [export_presets.cfg](https://github.com/flametime/Godot-SpacetimeDB-SDK/blob/0.2/godot-client/export_presets.cfg).

### 3. Precedents

- **Official:** Blackholio `client-godot` is all C# (no `.gd` files), last changed 2026-10-07; [demo/Blackholio](https://github.com/clockworklabs/SpacetimeDB/tree/master/demo/Blackholio). The same folder has Unity, Unreal and TypeScript clients.
- **BitCraft:** "The BitCraft client is developed using the Unity game engine", and the game is sold on PC through Steam; [BitCraft about](https://bitcraftonline.com/about). Only its server code is public; [BitCraftPublic](https://github.com/clockworklabs/BitCraftPublic).
- **Mobile, any engine:** Lightfox Games shipped DeliveryZ "to the App Store" on SpacetimeDB. The press release does not name the engine; [gamespress](https://gamespress.com/Clockwork-Labs-Releases-SpacetimeDB-10-the-production-backend-for-BitC).
- **Community Godot projects** (GitHub search, 24 Nov 2026):
  - **All C#:** [JonasWIP/SandboxRPG](https://github.com/JonasWIP/SandboxRPG): 278 `.cs` files in the client, `.gd` only in the GdUnit4 addon, Godot 4.6.1 Mono, ClientSDK 2.0.1, 5 stars. Also [StdbCraft](https://github.com/JulienLavocat/StdbCraft) (2024).
  - **GDScript SDK:** [metin2-godotime](https://github.com/a9rgeapB/metin2-godotime): "Godot .NET is unnecessary: a pinned MIT GDScript SDK handles networking", Godot 4.7.2 standard, SpacetimeDB 2.8.3, Web and Linux builds, 0 stars. Also the plaught-armor GDScript Blackholio.
  - **Hybrid:** only the stale Naloween plugin and [mtaubert's network manager](https://github.com/mtaubert/spacetimedb-network-manager-godot) (2025).
- **No precedent exists for a Godot plus SpacetimeDB game on Android or any phone.** I could not search the SpacetimeDB Discord.

### 4. Godot facts: hybrid or all C#

- **(a) Android, versions 4.3 to 4.6:**
  - 4.3 docs: Android is "experimental", only `arm64` and `x64` are supported, and projects need .NET 7+; [4.3 C# docs](https://docs.godotengine.org/en/4.3/tutorials/scripting/c_sharp/index.html).
  - 4.4: [PR #88803](https://github.com/godotengine/godot/pull/88803) added "support for all Android architectures (arm32, arm64, x32, and x64)" and fixed an HTTPS crash in `HttpClient` on Android ([#84559](https://github.com/godotengine/godot/issues/84559)). The docs dropped the architecture limit at the same time; [docs PR #10427](https://github.com/godotengine/godot-docs/pull/10427).
  - 4.5: a NativeAOT option for Android ([PR #97908](https://github.com/godotengine/godot/pull/97908)) answered a 4.3 report of a ~26 s cold start on a Pixel 4a, a game near 250 MB that the reporter blamed on JIT ([#97775](https://github.com/godotengine/godot/issues/97775)). This is one user's report, not a benchmark.
  - Current docs: "exporting to Android requires .NET 9 or later", and Android support "is currently experimental"; [C# basics](https://docs.godotengine.org/en/stable/tutorials/scripting/c_sharp/c_sharp_basics.html), [C# platform support](https://docs.godotengine.org/en/stable/tutorials/scripting/c_sharp/index.html).
  - **APK size:** on 4.6-stable, a C# release APK came to 96.8 MiB. Removing debug and static libraries brought it to about 31 MB ([#115679](https://github.com/godotengine/godot/issues/115679)). The fix ([PR #122774](https://github.com/godotengine/godot/pull/122774), merged 2026-09-03) is on the **4.8** milestone, so 4.7.x likely still ships the bloat (inference).
  - A 4.6-dev bug froze every Android C# project; it was closed before 4.6-stable ([#112397](https://github.com/godotengine/godot/issues/112397)). I found no official size or startup comparison between GDScript and C# APKs.
- **(b) Web:** "Currently, projects written in C# cannot be exported to the web platform" (4.7 docs). The .NET web export PR ([#106125](https://github.com/godotengine/godot/pull/106125)) is still an open draft, last updated 2026-10-11.
- **(c) Cross-language scripting** ([docs 4.7](https://docs.godotengine.org/en/stable/tutorials/scripting/cross_language_scripting.html)):
  - GDScript calls C# methods and properties directly. C# reaches GDScript only through string-named `Call()`, `Get()` and `Set()`; a missing argument "will fail silently".
  - A value set on the GDScript side must be one of the "types the GDScript side knows about" (built-in types or `Object` subclasses).
  - Neither language can inherit from the other.
  - Connecting from C# to a GDScript signal works only with `Connect`.
  - SDK row types are plain C# classes, so a hybrid needs a C# bridge that converts rows to Dictionaries, Resources or nodes. Naloween hit the same wall (inference).
- **(d) Editor:** "You must use the .NET edition of the Godot editor to script in C#" and "You can use multiple languages in a single project"; [Scripting languages](https://docs.godotengine.org/en/stable/getting_started/step_by_step/scripting_languages.html). The .NET download needs the .NET SDK, and store versions lack C#; [download page](https://godotengine.org/download/windows/). So in a hybrid project, every teammate who opens, runs, tests or exports the game needs the .NET editor and the .NET SDK. The headless checks in `AGENTS.md` would also need the .NET binary (inference).

### 5. Keeping rules in one place

- **Godot LAN:** Godot's high-level multiplayer uses ENet over UDP. "The server's ID is always 1", authority belongs to the server by default, and `call_local` covers "when the server is also a player". Android needs the INTERNET permission. Godot advises you to "treat all client input as untrusted"; [High-level multiplayer](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html).
- **SpacetimeDB model:** it lets "you run your application logic inside the database", so you "no longer need to deploy a separate web or game server"; [What is SpacetimeDB](https://spacetimedb.com/docs/intro/what-is-spacetimedb). Tables are private by default, and a view can return only the caller's rows through `ctx.sender()`. That covers hidden roles; [Access permissions](https://spacetimedb.com/docs/tables/access-permissions).
- **Running locally:** "The server listens on port 3000 by default", "SSL is not supported in standalone mode", and it runs in the foreground; [Getting started](https://spacetimedb.com/docs/). By default, the code binds `0.0.0.0:3000`, which means every network interface; [start.rs](https://github.com/clockworklabs/SpacetimeDB/blob/master/crates/standalone/src/subcommands/start.rs). The CLI installs on Windows, macOS and Linux; [install](https://spacetimedb.com/install). The self-hosting guide covers only an Ubuntu server with a domain and nginx, not a LAN; [Self-hosting](https://spacetimedb.com/docs/how-to/deploy/self-hosting). Phones on the same hotspot could likely reach `ws://<laptop-ip>:3000`, subject to the laptop's firewall (inference).
- **Licence:** BSL 1.1 lets you use SpacetimeDB "with no more than one SpacetimeDB instance in production". It changes to AGPL with a linking exception on 2031-11-22; [LICENSE.txt](https://github.com/clockworklabs/SpacetimeDB/blob/master/LICENSE.txt). Several classroom laptops plus Maincloud may or may not count as more than one instance.
- **Shared C# library:** Blackholio's C# module is a normal SDK-style project (`net8.0;net10.0`, `RuntimeIdentifier` `wasi-wasm`); [StdbModule.csproj](https://github.com/clockworklabs/SpacetimeDB/blob/master/demo/Blackholio/server-csharp/StdbModule.csproj). A `ProjectReference` to a plain rules library is ordinary MSBuild. However, no SpacetimeDB doc confirms it, and WASI would rule out threads, sockets and file access in that library (inference, unverified).

## Options

| Option | Rules live | Client build | Pros | Cons | Precedent |
|---|---|---|---|---|---|
| **A. GDScript client, rules twice** | GDScript (LAN host phone) and C# (module); shared test cases check both | Standard Godot; online via a community GDScript SDK | No .NET; all Android architectures; web export possible; matches `AGENTS.md` today | Two rule sets drift; parity tests needed (inference); community SDK risk; hidden roles sit on the host phone | metin2-godotime (Web and Linux only) |
| **B. Hybrid** | One C# rules library, used by the LAN host in Godot and by the module (unverified) | Godot >= 4.6.2 .NET plus .NET SDK for every teammate | Official SDK; rules once, if the module build accepts the library | Experimental Android; no web; APK bloat until 4.8; a C# bridge for rows; GDScript must call C# for every rule | Naloween plugin only (stale, desktop) |
| **C. All-C# client** | C# library plus module, as in B | Godot >= 4.6.2 .NET for all | Matches the official tutorial and Blackholio; typed rows; no language boundary | Rewrites GDScript work and GdUnit4 tests; same Android and web costs as B; Godot recommends GDScript to beginners | Blackholio, SandboxRPG (desktop) |
| **D. SpacetimeDB is the only authority, LAN too** | C# module only | GDScript plus a community SDK, or C# as in B or C | One rule set; hidden info in private tables, not on a phone; classroom and online share one code path | Needs a laptop and hotspot each session; plain `ws://`; licence question; every action waits for a round trip to the laptop (inference); the SDK must work on Android | None for a classroom LAN; BitCraft keeps all logic in the module online |

## Sources Checked

- SpacetimeDB docs (label v2.0.0): Clients, Language support, C# SDK reference, Godot tutorial parts 1 and 2, Getting started, Self-hosting, Access permissions, What is SpacetimeDB, install page.
- clockworklabs/SpacetimeDB: releases v2.3.0 and v2.16.1, `sdks/csharp` source and `.csproj`, `demo/Blackholio`, `start.rs`, websocket `v1`/`v2`/`v3.rs`, LICENSE.txt; issues #2592, #3075, #4830, #5211; PR #5453.
- NuGet: SpacetimeDB.ClientSDK, SpacetimeDB.ClientSDK.Godot (version history to 2026-11-20).
- Community repos via the GitHub API: flametime, plaught-armor, Naloween, mtaubert, SandboxRPG, metin2-godotime, 2-3-5-41, kdletters; the Godot Asset Store listing.
- Godot docs (4.3, 4.4, 4.5, stable 4.7): C# index, C# basics, Cross-language scripting, Scripting languages, High-level multiplayer. godotengine/godot PRs #88803, #97908, #122774, #106125; issues #97775, #115679, #112397, #84559. Docs PR #10427. Download page.
- BitCraft about page, BitCraftPublic README, SpacetimeDB 1.0 press release (gamespress). The medium.com copy returned 403.

## Open Questions

- **Blocking:** does either the official C# Godot SDK (Godot 4.6.2+ .NET) or a GDScript SDK connect, subscribe and call reducers on the team's actual low-end Android phones over a hotspot? No public source answers this.
- Does `spacetime build` accept a C# module that references a shared rules library? Which .NET APIs survive `wasi-wasm`?
- Which GDScript SDK works with the server version the team pins, given the v2/v3 protocol disagreement? Pin both, then test.
- Does a facilitator laptop running `spacetime start` handle 4 to 6 phones with acceptable latency? Do several classroom laptops plus Maincloud fit the BSL "one instance in production" grant? Ask Clockwork Labs.
- Does Android allow plain `ws://` from Godot's `WebSocketPeer` and from .NET `ClientWebSocket` without a network security config? Godot's manifest sets no cleartext flag; test on a device.
- How large and slow to start is a C# APK on 4.7.x compared with a GDScript APK on the same phone? No official measurement exists.
