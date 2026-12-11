# RogChess: guía para agentes

Fichero común para cualquier agente (Claude Code, Codex...). Corto a propósito:
lo que manda va aquí; el historial y los planes van en `docs/`. Si cambias algo
que contradiga esto, actualízalo en el mismo cambio. Objetivo: menos de 30 KB.

## Qué es

Ajedrez roguelike: una run es una cadena de combates con tienda dentro de la
partida, tablero que se destruye desde el turno 30, reyes con pasiva, cartas,
gambits y jefes. Ante la duda sobre cómo debe comportarse una regla,
pregunta antes de inventarla.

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

### El core

| Clase | Fichero | Qué hace |
|---|---|---|
| `Bando` | `src/core/bando.gd` | `BLANCAS`/`NEGRAS`, `contrario()`, `adelante()`. Blancas = jugador, suben (y menor) |
| `Pieza` | `src/core/pieza.gd` | tipo, bando, `se_ha_movido` |
| `TableroEstado` | `src/core/tablero_estado.gd` | piezas por casilla, casillas bloqueadas, `mover()`, `rey_de()`, `copiar()` para simular |
| `Movimientos` | `src/core/movimientos.gd` | movimientos de peón, caballo, alfil, torre, reina y rey; jaque; legalidad; coronación |
| `Turno` | `src/core/turno.gd` | de quién es, movimiento normal, infantería y extras |
| `Tormenta` | `src/core/tormenta.gd` | la muerte súbita: anillos desde la ronda 30, uno cada 3 rondas |
| `Combate` | `src/core/combate.gd` | lo junta todo: `jugadas()`, `jugar()`, `terminar_turno()`, fin de partida |

Reglas propias que ya están (y tienen prueba): el peón avanza solo una
casilla y no hay captura al paso ni enroque; el rey rival no se captura; las
piezas comunes solo se mueven con la infantería; dar jaque cierra el turno de
las blancas; el ahogado pierde el turno (tablas solo si nadie puede mover); la
tormenta avisa una ronda y luego traga un anillo cada 3, rey incluido.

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

Fases 1 (esqueleto) y 2 (reglas base) hechas. Siguiente: fase 3, los datos.
El plan por fases está en `docs/PLAN.md`.
