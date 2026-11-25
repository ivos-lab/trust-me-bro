---
status: accepted
---

# Keep the client in GDScript for LAN and online play

Decided by the team on 24 November 2026. The Godot client in `game/` stays GDScript only, on the standard (non-.NET) Godot build, for LAN play and for online play through SpacetimeDB. The server module in `server/` stays C#. The game targets low-end Android phones, and no public project shows Godot C# with SpacetimeDB working on Android, while C# on Android costs a larger APK and a .NET setup for every teammate.

## Considered options

- **Hybrid: GDScript for the game, C# only for the SpacetimeDB connection.** Rejected. Every teammate would need the .NET editor and SDK, table rows need a C# layer to reach GDScript, and the only public example is a plugin abandoned in 2025.
- **All-C# client, matching the official SpacetimeDB Godot SDK and tutorial.** Rejected for the same Android and .NET costs, and because it rewrites the GDScript work.

Evidence: [SpacetimeDB client options research](../research/2026-11-24-spacetimedb-godot-client.md).

## Consequences

- Online play connects through a community GDScript SpacetimeDB SDK or a client the team writes, because the official SDK is C# only. Pin the SDK and server versions together, and test the connection on the team's phones before building on it.
- The game rules run in GDScript on the LAN host and in C# in the server module. Keep the GDScript rules in plain scripts, apart from scenes and networking, so the two stay easy to compare.
- The C# `shared/` rules library and the GdUnit4 C# adapter in the Testing Conventions draft do not apply to `game/`.
