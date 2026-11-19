# Player

Own the reusable player scene, its attached movement or input script, and player-specific supporting resources. With GDScript, a typical layout is `player.tscn` and `player.gd` as siblings; a saved resource such as `player_frames.tres` can sit beside them when used only here.

The level may provide a spawn marker, while the parent game composition creates and places the player. Raw character images belong in [`assets/`](../../../assets/README.md).

## Illustrative layout

```text
player/
├── README.md
├── player.tscn         Player scene
├── player.gd           Attached script, if using GDScript
└── player_frames.tres  Optional player-only animation resource
```

Only the README exists today.
