# Assets

Own imported source media: images and textures, audio, fonts, and similar files used by the game. Add subfolders around a real asset family or feature when needed. Godot imports these files from inside the project.

Godot scenes, GDScript, and authored `.tres` resources belong in the folder that owns them under [`game/`](../README.md). For example, a raw font belongs here, while a Theme resource that uses it belongs under `ui/`.

## Illustrative layout

Create these subfolders only when their files exist:

```text
assets/
├── audio/          Music and sound source files
├── fonts/          Font files used by UI themes
└── textures/       Imported 2D images and textures
```
