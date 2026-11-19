# Source

Own active Godot scenes, scripts, and authored resources. Separating them from raw media in [`assets/`](../assets/README.md) makes the owner of each behavior clear as the project grows. Organize by responsibility, then keep a scene and its attached script together in that feature's folder.

- [`core/`](core/README.md): application composition and global systems.
- [`data/`](data/README.md): authored data and configuration.
- [`gameplay/`](gameplay/README.md): actors, interactions, and mechanics.
- [`levels/`](levels/README.md): local world layouts and settings.
- [`ui/`](ui/README.md): screens, widgets, and themes.
- [`debug/`](debug/README.md): development-only tools.

A future scene can use sibling files such as `player.tscn` and `player.gd`; a script does not need a scene if it has no scene to control. Keep feature-specific `.tres` resources nearby, shared data definitions in `data/`, and raw media in `assets/`. Small resources may remain embedded in their scene. Use `snake_case` for folder and GDScript filenames and `PascalCase` for node names; C# files normally follow their class names. These examples do not choose the production scripting language.
