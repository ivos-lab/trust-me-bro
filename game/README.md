# Godot game client

This is the Godot project. `project.godot` lives here, so Godot uses this folder as `res://`. The gameplay folders contain documentation only; there is no playable game yet.

```text
game/
├── addons/            Editor plugins (Godot AI, GdUnit4)
├── assets/            Images, audio, fonts, and other raw files
├── main/              Main scene and game setup
├── data/              Game data and settings
├── gameplay/          Actors and game mechanics
│   └── player/        Player scene and behavior
├── levels/            Maps and local environment
├── network/           Multiplayer transports and LAN discovery
├── ui/                Menus, HUD, and themes
├── debug/             Development tools
└── tests/             GdUnit4 test suites
```

## Godot AI plugin

`addons/godot_ai/` holds the [Godot AI](https://github.com/hi-godot/godot-ai) editor plugin (v4.4.2). It lets AI assistants such as Claude Code and Codex work with the open Godot editor over MCP.

1. Install Godot 4.7 or later and [uv](https://docs.astral.sh/uv/). The plugin uses uv to start its MCP server.
2. Open `game/` in Godot and enable the plugin in **Project > Project Settings > Plugins > Godot AI**.
3. In the **Godot AI** dock, pick your MCP client and press **Configure**.

Don't edit files in `addons/godot_ai/`. Update the plugin by replacing the whole folder with a new release.

## GdUnit4 plugin

`addons/gdUnit4/` holds the [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) unit testing plugin (v6.2.3). Test suites live in `tests/`. For their layout and the headless command, see [tests/README.md](tests/README.md).

Don't edit files in `addons/gdUnit4/`. Update the plugin by replacing the whole folder with a new release.

## How the game is organized

The future Main scene brings a level, actors, and UI together. It handles their setup and scene changes. A level owns its map and local objects; gameplay scenes own actor and interaction behavior; UI scenes own what the player sees. Related scenes, scripts, and resources stay together in the folder that owns them. Raw media stays in `assets/`.

Each folder has a README with examples. The example files and extra folders in those READMEs are suggestions, not files that already exist. Folder responsibility is different from Godot's `Node.owner` property.

See [assets](assets/README.md), [main](main/README.md), [data](data/README.md), [gameplay](gameplay/README.md), [levels](levels/README.md), [network](network/README.md), [UI](ui/README.md), [debug](debug/README.md), and [tests](tests/README.md).

Godot guidance: [project organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html), [scene organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html), and [Theme resources](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_theme_editor.html).
