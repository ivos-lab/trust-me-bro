# Godot game client

This is the folder for the future Godot project. When `project.godot` is added here, Godot will use this folder as `res://`. The folders currently contain documentation only; there is no playable Godot project yet.

```text
game/
├── assets/            Images, audio, fonts, and other raw files
├── main/              Main scene and game setup
├── data/              Game data and settings
├── gameplay/          Actors and game mechanics
│   └── player/        Player scene and behavior
├── levels/            Maps and local environment
├── ui/                Menus, HUD, and themes
└── debug/             Development tools
```

## How the game is organized

The future Main scene brings a level, actors, and UI together. It handles their setup and scene changes. A level owns its map and local objects; gameplay scenes own actor and interaction behavior; UI scenes own what the player sees. Related scenes, scripts, and resources stay together in the folder that owns them. Raw media stays in `assets/`.

Each folder has a README with examples. The example files and extra folders in those READMEs are suggestions, not files that already exist. Folder responsibility is different from Godot's `Node.owner` property.

See [assets](assets/README.md), [main](main/README.md), [data](data/README.md), [gameplay](gameplay/README.md), [levels](levels/README.md), [UI](ui/README.md), and [debug](debug/README.md).

Godot guidance: [project organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html), [scene organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html), and [Theme resources](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_theme_editor.html).
