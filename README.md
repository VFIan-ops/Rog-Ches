# RogChess

Ajedrez roguelike en pixel art, Godot 4.5.1 (GDScript). Este repo es la
reescritura ordenada del proyecto original (`VFIan-ops/rogchess`, que queda
como referencia de cómo debe comportarse cada cosa).

## Abrir y probar

```bash
godot --headless --path . --import                       # primera vez
godot --headless --path . --script tests/correr_pruebas.gd # pruebas unitarias
```

Las pruebas también corren solas en GitHub Actions en cada push.

## Exportar

Las builds van **fuera** del proyecto, a `../rogchess-builds/`. Nunca dentro
del repo.

El preset `Web` (en `export_presets.cfg`) deja `index.html` en la raiz de
`../rogchess-builds/web/`, sin hilos para que funcione en un hosting estatico
y con el canvas adaptado a la ventana:

```bash
godot --headless --path . --export-release "Web" ../rogchess-builds/web/index.html
```

Más contexto en [AGENTS.md](AGENTS.md) y el plan en [docs/PLAN.md](docs/PLAN.md).
