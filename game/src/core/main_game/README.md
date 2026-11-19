# MainGame

Own the future main scene, its attached script, and helpers used only by that composition. A simple file layout is `main_game.tscn` beside `main_game.gd` if GDScript is chosen. This separate folder is a team convention for keeping the composition files together, not a Godot requirement.

MainGame can instantiate or switch a level, create and place actors using level markers, and connect UI to game events. It coordinates those parts without taking over actor behavior, level geometry, or UI presentation. Add nodes and scripts only when the real game needs them.

## Illustrative layout

```text
main_game/
├── README.md
├── main_game.tscn   Main composition scene
└── main_game.gd     Its attached script, if using GDScript
```

The scene and script are examples; neither has been created yet.
