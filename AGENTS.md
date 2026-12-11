# RogChess v2: guía para agentes

Fichero común para cualquier agente (Claude Code, Codex...). Corto a propósito:
lo que manda va aquí; el historial y los planes van en `docs/`. Si cambias algo
que contradiga esto, actualízalo en el mismo cambio. Objetivo: menos de 30 KB.

## Qué es

Ajedrez roguelike: una run es una cadena de combates con tienda dentro de la
partida, tablero que se destruye desde el turno 30, reyes con pasiva, cartas,
gambits y jefes. El proyecto original (`VFIan-ops/rogchess`, rama
`claude/pensive-gates-hwumkx`) es la especificación: ante la duda, se porta
su comportamiento.

## Arquitectura

| Carpeta | Qué va |
|---|---|
| `src/core/` | reglas **sin nodos**: estado del tablero, movimientos, jaque, turnos, efectos, IA. Se prueban en headless |
| `src/data/` | tipos de recurso (`PiezaDef`, `CartaDef`, `GambitDef`, `ReyDef`...) |
| `datos/` | los `.tres` con los datos del juego. Balancear = editar aquí, no código |
| `src/combate/`, `src/run/`, `src/menus/` | escenas y su lógica de vista |
| `src/fx/` | efectos visuales, uno por fichero, escuchan señales del core |
| `src/ui/` | componentes reutilizables y el Theme |
| `src/autoload/` | `Debug` (y más adelante `Ajustes`, `Textos`, `Audio`, `Progreso`) |
| `assets/` | solo arte y audio **finales y a tamaño de juego** |
| `tests/unit/` | pruebas headless; `tests/escena/` las que necesitan ventana |

**Regla de oro:** el core no conoce nodos ni escenas. La vista lee el core y
escucha sus señales; nunca al revés.

## Convenciones

- Código y comentarios en castellano, sin tildes en el código. Los comentarios
  explican el porqué.
- Ficheros y carpetas en minúsculas, sin espacios ni tildes (`snake_case`).
- Tipado explícito: `var x: int = int(d.get("k", 0))`. Inferir de un Variant
  con `:=` no compila con los avisos como errores.
- Interruptores de depuración solo en el autoload `Debug`, nunca `@export` en
  una escena. En exportación se apagan solos.
- Un asset, una versión. Lo viejo se borra (git lo guarda). Los originales
  grandes y el audio en bruto viven fuera del repo.
- Arte al tamaño al que se ve: como mucho 2× su tamaño en pantalla.
- Builds fuera del repo (`../rogchess-builds/`).

## Pruebas

```bash
godot --headless --path . --script tests/correr_pruebas.gd
```

Cada fichero de `tests/unit/` tiene funciones `prueba_*()` que devuelven `""`
si va bien o el motivo del fallo. Salida: líneas `>>` y al final
`>> RESULTADO: bien` o `>> RESULTADO: MAL en N`. Escribe la prueba antes del
arreglo y mírala fallar.

## Estado

Fase 1 (esqueleto). El plan por fases está en `docs/PLAN.md`.
