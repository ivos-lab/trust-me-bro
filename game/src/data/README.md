# Data

Own reusable authored definitions and configuration, such as Godot Resource classes and saved `.tres` or `.res` files that describe game content. Keep a resource beside a feature instead when only that feature uses it. Small resources can be embedded in a scene.

Changing runtime state belongs to the scene or system that manages it. Raw image, audio, and font files belong in [`assets/`](../../assets/README.md); level layout belongs in [`levels/`](../levels/README.md).

## Illustrative layout

```text
data/
├── characters/     Authored character definitions, if shared
└── settings/       Saved configuration resources, if needed
```

Use a subfolder only when several related definitions need one home.
