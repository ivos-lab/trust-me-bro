# Levels

Own level scenes and objects local to their environment: TileMapLayers, terrain or geometry, collision and navigation layout, spawn or interaction markers, and environmental settings. Make a folder for a particular level when it has several related files; no specific level is assumed by this scaffold.

A level may instance a reusable gameplay scene to place it in the world. Its behavior stays in [`gameplay/`](../gameplay/README.md). Levels do not own the player, create or manage actors, switch the application state, or run global systems; [`core/main_game/`](../core/main_game/README.md) coordinates those responsibilities. Architectural ownership here is different from Godot's `Node.owner` property.

## Illustrative layout

```text
levels/
└── <level_name>/
    ├── <level_name>.tscn  Layout, TileMapLayers, and local objects
    └── <level_name>.gd    Optional level-local behavior
```

Create a level folder when its scene has several related files. Spawn markers can live in the level scene; the parent game composition reads them to place actors.
