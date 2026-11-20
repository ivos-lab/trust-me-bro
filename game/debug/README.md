# Debug

Own development-only test scenes, inspection tools, and fixtures. Keep them separate from the normal game flow so their purpose is clear. Production scenes and gameplay code should not depend on them.

## Illustrative layout

```text
debug/
├── test_scenes/    Isolated scenes for manual development checks
└── tools/          Development inspection scripts
```

Create these only when their tools exist.
