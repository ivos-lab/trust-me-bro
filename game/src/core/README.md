# Core

Own application-level composition and systems whose lifetime genuinely spans scenes. Put the future MainGame scene and its orchestration in [`main_game/`](main_game/README.md). If an autoload is needed, its script belongs here; ordinary reusable behavior does not become an autoload merely because it is shared.

Feature behavior belongs in [`gameplay/`](../gameplay/README.md), authored definitions in [`data/`](../data/README.md), and presentation in [`ui/`](../ui/README.md).

## Illustrative layout

```text
core/
├── main_game/      Main scene and its orchestration
├── autoloads/      Scripts registered as autoloads, if needed
└── transitions/    Scene transition code, if it grows beyond MainGame
```

Only create `autoloads/` or `transitions/` when the corresponding responsibility exists.
