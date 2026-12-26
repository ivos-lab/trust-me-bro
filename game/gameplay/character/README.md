# Player

Own the reusable character scene, its attached movement or input script, and character-specific supporting resources. The glossary calls the town resident a player appears as a character, so the files use that name.

The level may provide a spawn marker, while the parent game composition creates and places each character. Raw character images belong in [`assets/`](../../assets/README.md).

## Layout

```text
player/
├── README.md
├── character.tscn      Character scene: body, camera, sprite and collision
└── character.gd        Character script: moves only when it is this phone's character
```

A saved resource such as `character_frames.tres` can sit beside them when used only here.
