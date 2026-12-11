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
| `Pieza` | `src/core/pieza.gd` | tipo, bando, `se_ha_movido`, `recien_desplegada` |
| `TableroEstado` | `src/core/tablero_estado.gd` | piezas por casilla, casillas bloqueadas, `mover()`, `rey_de()`, `copiar()` para simular |
| `Movimientos` | `src/core/movimientos.gd` | movimientos de peón, caballo, alfil, torre, reina y rey; jaque; legalidad; coronación |
| `Turno` | `src/core/turno.gd` | de quién es, movimiento normal, infantería y extras |
| `Tormenta` | `src/core/tormenta.gd` | la muerte súbita: anillos desde la ronda 30, uno cada 3 rondas |
| `Combate` | `src/core/combate.gd` | lo junta todo: `empezar()`, `jugadas()`, `jugar()`, `desplegar()`, `terminar_turno()`, fin de partida |
| `Economia` | `src/core/economia.gd` | oro, inventario (6 huecos), vender (mitad del precio), despliegue alrededor del rey |
| `IARival` | `src/core/ia_rival.gd` | la IA de las negras: `comprar()`, `desplegar()`, `elegir_jugada()`, `puntuar()`; dificultad FACIL, NORMAL o DIFICIL |
| `Tienda` | `src/core/tienda.gd` | 3 huecos por rareza según la ronda, sin repetidas; reroll de 10 que dobla y vuelve a 10 cada turno |

Reglas propias que ya están (y tienen prueba): el peón avanza solo una
casilla y no hay captura al paso ni enroque; el rey rival no se captura; las
piezas comunes solo se mueven con la infantería; dar jaque cierra el turno de
las blancas; el ahogado pierde el turno (tablas solo si nadie puede mover); la
tormenta avisa una ronda y luego traga un anillo cada 3, rey incluido.

Economía: oro inicial e ingreso por turno del rey (estándar 15/15); el del
rival lo pone `IARival.preparar()` según la dificultad (10/10, 14/14 o
15/18); el primer turno propio no cobra. Se despliega en las 8 casillas
alrededor del rey: vacías, sin tormenta y no amenazadas; el peón solo en su
mitad. Como mucho 2 despliegues por turno, y la pieza desplegada no se mueve
ese turno. La tienda se renueva al empezar cada turno de las blancas y solo
ofrece piezas que `Movimientos` sabe mover (`Movimientos.TIPOS`; las
especiales llegan en la fase 6).

IA, todavía sin cartas ni rasgos: FACIL juega al azar; NORMAL mira el cambio
en la casilla de destino; DIFICIL resta además la mejor captura que te deja.
Puntúa lo que come (x5), lo que amenaza (x2.5), el jaque (+25), avanzar,
acercarse a tu rey, no emparedar al suyo y la tormenta; si puede dar mate,
lo da. Antes de puntuar le deja sitio al rey cuando va justo y lo saca de la
tormenta. Tiene su propia `Tienda`: compra una pieza por turno (la de más
`PiezaDef.valor`, en escala x2) o ahorra, y despliega mirando al frente sin
tapar la última salida de su rey. `IARival.protegida()` existe porque
`Movimientos.ataca` no cuenta las casillas con pieza propia.

### Los datos

Todo lo que es balance vive en `datos/` como `.tres`, uno por cosa:
`datos/piezas/` (24), `datos/cartas/` (92), `datos/gambits/` (20),
`datos/reyes/` (15), `datos/sobres/` (12) y `datos/tienda.tres`. Los tipos
están en `src/data/` (`PiezaDef`, `CartaDef`, `GambitDef`, `ReyDef`,
`SobreDef`, `ReglasTienda`, `Rareza`). Se leen con `Catalogo`
(`Catalogo.pieza("reina").precio`), que es estático: vale en el core y en
las pruebas headless sin montar nada.

- **Balancear:** se editan los `.tres` en el Inspector de Godot. No hay
  generador: los `.tres` son la fuente de verdad.
- **Ids:** minúsculas, sin tildes ni eñes, `+` como `_mas`, gambits en
  snake_case (`arana`, `cura_mas`, `rex_moritur`). El id de una pieza es el
  tipo que usa el core.
- **Rarezas:** `comun`, `rara`, `epica`, `legendaria`. Usa siempre las
  constantes de `Rareza`, nunca el texto a mano.
- **Comunes:** son las piezas de rareza común en los datos. `Turno` lo
  pregunta a `Catalogo`; no hay otra lista.
- **Textos:** en castellano dentro de los datos; son la clave de traducción.
  El inglés está en `i18n/textos.csv` (columnas `keys,en`). Godot lo importa
  solo a `textos.en.translation`, que no se sube al repo. Para traducir un
  texto nuevo, añade una fila al CSV con el texto en castellano exacto.

### El combate en pantalla

`src/combate/combate.tscn` es la escena principal por ahora.

| Fichero | Qué hace |
|---|---|
| `combate_escena.gd` | monta un `Combate`, conecta señales y saca mensajes. El rival lo juega `IARival` con pausas (`dificultad` exportada, NORMAL por defecto); con `rival_al_azar = false` se juega a dos con el ratón |
| `tablero_vista.gd` | `TableroVista`: casillas, marcas y tormenta en `_draw`; piezas como `Sprite2D` con y_sort; `pulsar(casilla)` es el clic (público para las pruebas) |
| `hud_combate.gd` | `HudCombate`: panel izquierdo, mensajes y cartel final. Los nodos están en la escena, el script solo los rellena |
| `panel_tienda.gd` | `PanelTienda`: oro, los 3 huecos y CAMBIAR (panel derecho) |
| `panel_inventario.gd` | `PanelInventario`: 6 huecos, VENDER y despliegues; elegir un hueco pone el tablero en modo despliegue (`TableroVista.preparar_despliegue`) |
| `montajes.gd` | posiciones de salida: `inicio()` (los reyes solos, la de RogChess) y `clasico()` (para pruebas) |

Arte: `assets/arte/piezas/<tipo>_<bando>.png` (72×120, misma caja para todos
para que apoyen igual) y `assets/arte/tablero/`.

Fuente: `assets/fuentes/rogchess_jersey.ttf` ("RogChess Jersey"), la única
del juego; va en `gui/theme/custom_font`. Es Jersey 10 (The Soft Type
Project, licencia SIL OFL 1.1 en `assets/fuentes/OFL.txt`) escalada al
115 % y con la familia renombrada; los contornos son los originales. Se
importa **sin antialiasing**, para que se vea nítida como el pixel art.

### Idioma

- Por defecto castellano (`Ajustes.IDIOMA_DEFECTO`), aunque el sistema esté en
  inglés. `project.godot` tiene `locale/fallback="es"`: con el `"en"` por
  defecto de Godot, cualquier texto saldría en inglés en una máquina inglesa.
- Texto nuevo en pantalla: escríbelo en castellano con `tr()` y añade su fila
  a `i18n/textos.csv`.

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

Cada fichero de `tests/unit/` tiene funciones `prueba_*()` que devuelven
`"bien"` si va bien o el motivo del fallo. **`"bien"` y no `""`**: una función
`-> String` que se rompe a mitad devuelve `""` sin avisar, y con `""` como
éxito una prueba rota saldría en verde. Las pruebas pueden montar escenas
(`prueba_combate_escena.gd`): el lanzador espera un fotograma antes de
empezar para que tengan raíz. Salida: líneas `>>` y al final
`>> RESULTADO: bien` o `>> RESULTADO: MAL en N`. Escribe la prueba antes del
arreglo y mírala fallar.

## Estado

Fases 1 (esqueleto), 2 (reglas base), 3 (datos), 4 (tablero, tienda e
inventario en pantalla) y 5 (IA del rival) hechas. Siguiente: fase 6,
reyes, piezas especiales, cartas y gambits.
El plan por fases está en `docs/PLAN.md`.
