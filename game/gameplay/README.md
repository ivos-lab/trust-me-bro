# Gameplay

Own reusable actors, interactions, and game mechanics. A feature with a scene, attached script, and supporting resources can have its own folder, as shown in [`player/`](player/README.md). Add further feature folders only when real files need them.

Keep interactive behavior here even if its scene uses `Control` nodes. Put general menus, HUDs, and shared visual themes in [`ui/`](../ui/README.md); put the physical placement of reusable objects in [`levels/`](../levels/README.md).

## Illustrative layout

```text
gameplay/
├── lobby/          Node-free lobby state and rules: seats, drop grace, host handover
├── player/         Reusable player scene and behavior
├── npcs/           NPC scenes and behavior, if present
└── interactables/  Reusable interactive objects, if present
```

A feature folder can contain its `.tscn`, attached script, and local `.tres` resources together.
