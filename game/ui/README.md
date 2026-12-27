# UI

Own HUDs, menus, overlays, screens, reusable widgets, and their presentation scripts. Keep a screen scene and attached script together; create feature folders as the UI grows.

A shared Godot Theme resource belongs here, for example `game_theme.tres`. A Theme used only by one screen belongs beside that screen, or can stay embedded in its scene. Raw font and image files used by a Theme belong in [`assets/`](../assets/README.md). Interactive game rules belong in [`gameplay/`](../gameplay/README.md), even when their scenes use UI nodes.

Godot reference: [Using the theme editor](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_theme_editor.html).

## Illustrative layout

```text
ui/
├── hud/            HUD scene, script, and local resources
├── menus/          Menu scenes and scripts
├── themes/         Shared Theme resources, such as a `.tres` file
└── ui_motion.gd    Shared moves for buttons, cards, panels and screen changes
```

A theme used by one screen may instead stay beside that screen or be embedded in its scene.
