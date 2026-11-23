# Main

Own the future main scene and its script. Main sets up the level, creates and places actors using level markers, and connects the UI to game events. It coordinates these parts; actor behavior belongs in [gameplay](../gameplay/README.md), map layout in [levels](../levels/README.md), and screens in [UI](../ui/README.md).

If the game later needs a script that stays available across scenes, keep it here when it manages the whole game. Keep scripts used by one feature with that feature. Add an autoload only when it is needed.

## Example files

```text
main/
├── README.md
├── main.tscn    Main scene
└── main.gd      Attached script, if using GDScript
```

The scene and script are examples; they have not been created yet.
