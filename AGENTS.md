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
| `Pieza` | `src/core/pieza.gd` | tipo, bando, `se_ha_movido`, `recien_desplegada` y los estados de las habilidades (`veneno`, `sangra`, `congelada`, `presa`, `capturas`, `hilos`) |
| `TableroEstado` | `src/core/tablero_estado.gd` | piezas por casilla, casillas bloqueadas, `mover()`, `rey_de()`, `copiar()` para simular |
| `Movimientos` | `src/core/movimientos.gd` | movimiento y ataque de todas las piezas (`pseudo`, `ataca`); jaque; legalidad; coronación; `aplicar()` para hacer una jugada (también la captura saltando del peón chino) |
| `Turno` | `src/core/turno.gd` | de quién es, movimiento normal, infantería y extras |
| `Tormenta` | `src/core/tormenta.gd` | la muerte súbita: anillos desde la ronda 30, uno cada 3 rondas |
| `Combate` | `src/core/combate.gd` | lo junta todo: `empezar()`, `jugadas()`, `jugar()`, `desplegar()`, `terminar_turno()`, fin de partida |
| `Economia` | `src/core/economia.gd` | oro, inventario (6 huecos), vender (mitad del precio), despliegue alrededor del rey |
| `Habilidades` | `src/core/habilidades.gd` | los poderes de las piezas (estático): lo que pasa tras una jugada, las acciones en vez de moverse y lo que hace el paso del tiempo |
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
alrededor del rey y de cada abanderado propio: vacías, sin tormenta y no
amenazadas; el peón solo en su
mitad. Como mucho 2 despliegues por turno, y la pieza desplegada no se mueve
ese turno. La tienda se renueva al empezar cada turno de las blancas y solo
ofrece piezas que `Movimientos` sabe mover (`Movimientos.TIPOS`; ya son
todas).

IA, todavía sin cartas ni rasgos: FACIL juega al azar; NORMAL mira el cambio
en la casilla de destino; DIFICIL resta además la mejor captura que te deja.
Puntúa lo que come (x5), lo que amenaza (x2.5), el jaque (+25), avanzar,
acercarse a tu rey, no emparedar al suyo y la tormenta; si puede dar mate,
lo da. Antes de puntuar le deja sitio al rey cuando va justo y lo saca de la
tormenta. Tiene su propia `Tienda`: compra una pieza por turno (la de más
`PiezaDef.valor`, en escala x2) o ahorra, y despliega mirando al frente sin
tapar la última salida de su rey.

Cómo se mueven las piezas especiales:
- **asesino**: anda 1 en diagonal; come justo delante o justo detrás.
- **peón chino**: anda 1 en diagonal; come saltando en diagonal por encima.
- **abanderado**: anda 1 en las 8 direcciones; no come ni amenaza.
- **lobo**: anda 1 en recto; con 2 lobos en el tablero, en las 8; con 4,
  salta además 2 en diagonal.
- **baby alfil**: diagonal de 2 como mucho.
- **torre ornamentada**: hacia delante sin tope; a los lados y atrás, 2.
- **araña**: 1 en las 8 y salto de 2 en diagonal.
- **pegaso**: la L y un vuelo de exactamente 2 en recto.
- **arconte**: reina y una L que no salta (necesita uno de sus dos caminos
  libre).
- **rosa de los vientos**: 2 en las 8. Las piezas de `Movimientos.ROSA_GIRA`
  que tiene al lado (de cualquier bando) se giran: lo recto pasa a diagonal
  y al revés.
- **bruja** y **marionetista** como el rey; **emperador** como el alfil;
  **torre bastión** como la torre; los caballos evolucionados con la L (el
  caballo alfil y el caballo torre suman la diagonal o la recta).
- **grillete**: solo se mueve por su cadena, hasta 3 casillas hacia la presa,
  y se la come al llegar.

Solo corona el peón. `ataca()` no es `pseudo()`: peón, asesino, peón chino y
abanderado andan a un sitio y amenazan otro. Para hacer una jugada usa
siempre `Movimientos.aplicar()`, no `TableroEstado.mover()`.
`TableroEstado` avisa la captura antes que el movimiento, para que la vista
aún vea a la víctima en su casilla.

Habilidades (`Habilidades`, llamadas desde `Combate`):
- **Tras cada jugada** (`tras_jugada()`): la araña envenena a la rival que
  pisa o cruza una casilla que amenaza (el rey no); el emperador congela a
  las rivales de su alrededor; la torre bastión empuja 1 hacia fuera a las de
  su alrededor (si una rival cae del tablero, muere); los lobos, con manada
  de 3, hacen sangrar a las rivales vecinas; la bruja deja un peón al comer;
  el pegaso gana un movimiento extra al comer; los aprendices (baby alfil y
  torre ornamentada) ascienden a alfil y torre a las 3 capturas.
- **Acciones en vez de moverse** (`Combate.acciones()` y `hacer_accion()`):
  el asesino ejecuta a una rival vecina tocada (envenenada, sangrando,
  congelada o encadenada); el grillete encadena a la primera rival de cada
  línea; el marionetista carga 1 hilo por turno y con 3 mueve a una rival a
  2 casillas o menos (`destinos_hilos()` y `usar_hilos()`), también para
  que se coma a una de las suyas.
- **Peón chino**: tras comer saltando puede seguir saltando en el mismo
  turno (`Combate.cadena`; `terminar_cadena()` para parar).
- **El tiempo**: el veneno baja 1 al empezar cada ronda y a 0 mata (5
  rondas; el sangrado, 3); la congelación baja al acabar cada turno de su
  dueño.
- La presa no guarda a su grillete: dos referencias cruzadas entre
  `RefCounted` no se liberan nunca. `Habilidades.encadenada()` lo calcula
  buscando.
- Simplificaciones: la congelación es de piezas, no de casillas; los hilos
  no disparan `tras_jugada()`; los poderes del caballo guerrero y del
  arquero llegan con las cartas.
- Señales de `Combate` para la vista: `cambiada`, `estado_cambiado`,
  `accion_hecha` y `aviso`. La IA también usa las acciones
  (`IARival.hacer()`).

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
| `tablero_vista.gd` | `TableroVista`: casillas, marcas y tormenta en `_draw`; piezas como `Sprite2D` con y_sort; `pulsar(casilla)` es el clic (público para las pruebas). Dibuja también los estados: veneno (círculo verde con las rondas), congelada (casilla azulada), cadenas (raya discontinua), ejecutables (X roja) y el contador de los aprendices |
| `hud_combate.gd` | `HudCombate`: panel izquierdo, mensajes y cartel final. Los nodos están en la escena, el script solo los rellena |
| `panel_tienda.gd` | `PanelTienda`: oro, los 3 huecos y CAMBIAR (panel derecho) |
| `panel_inventario.gd` | `PanelInventario`: 6 huecos, VENDER y despliegues; elegir un hueco pone el tablero en modo despliegue (`TableroVista.preparar_despliegue`) |
| `montajes.gd` | posiciones de salida: `inicio()` (los reyes solos, la de RogChess) y `clasico()` (para pruebas) |

Arte: `assets/arte/piezas/<tipo>_<bando>.png` (72×120, misma caja para todos
para que apoyen igual; la araña, 100×120, y la rosa de los vientos, 76×120,
son más anchas y tienen la caja ensanchada por igual a los dos lados) y
`assets/arte/tablero/`.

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
inventario en pantalla), 5 (IA del rival), 6a (movimiento de las piezas
especiales) y 6b (habilidades de las piezas) hechas. Siguiente: fase 6c, los
15 reyes; luego cartas y gambits.
El plan por fases está en `docs/PLAN.md`.
