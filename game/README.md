# Godot game client

This directory will be the Godot project root. When `project.godot` is added here, Godot will address its contents through `res://`. The folders below define ownership before scenes and scripts are implemented; this scaffold is not yet a runnable project.

```text
game/
├── assets/                 Raw images, audio, fonts, and other imported media
└── src/                    Scenes, scripts, and authored Godot resources
    ├── core/               Application composition and global systems
    │   └── main_game/      Main scene and its orchestration
    ├── data/               Authored game data and configuration
    ├── gameplay/           Actors, interactions, and mechanics
    │   └── player/         Reusable player scene and behavior
    ├── levels/             Level-local layouts and environment
    ├── ui/                 Interfaces and their themes
    └── debug/              Development-only tools
```

## Architecture

Place each scene beside its attached script and feature-specific resources. Add a feature folder when several related files need one home; do not split all scenes and scripts into separate trees. Keep raw source media in [`assets/`](assets/README.md) and active Godot files in [`src/`](src/README.md). A scene may embed a small resource instead of creating a file for it.

The future MainGame scene composes a level, actors, and UI as separate responsibilities. It handles their setup and transitions; the level supplies layout and markers, actors own behavior, and UI owns presentation. Child scenes should expose properties or signals instead of depending on unrelated scene paths. This is an architectural convention, not a fixed Godot node tree.

For placement details, see [`core/`](src/core/README.md), [`data/`](src/data/README.md), [`gameplay/`](src/gameplay/README.md), [`levels/`](src/levels/README.md), [`ui/`](src/ui/README.md), and [`debug/`](src/debug/README.md). Folder ownership here is distinct from Godot's `Node.owner` property.

Godot guidance: [project organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html), [scene organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html), and [Theme resources](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_theme_editor.html).
