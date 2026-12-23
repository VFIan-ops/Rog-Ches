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
| `src/jefes/` | la puesta en escena de los jefes: su sala, su objeto en la mesa, su presentación y su ficha |
| `src/fx/` | efectos visuales: `Fx` (estático) con `estallido`, `anillo`, `destello`, `temblor` y `rebote` (`parar_rebote` lo corta); nodos que se borran solos |
| `src/ui/` | componentes reutilizables y el Theme |
| `src/audio/` | `Sonido` (estático): por donde se piden los sonidos |
| `src/autoload/` | `Debug`, `Ajustes` (idioma, pantalla completa, volumen, temblor y las teclas del combate: `ATAJOS`, `teclas`, `asignar_tecla` (intercambia si ya era de otro), señal `teclas_cambiadas`), `Audio` (hace sonar lo que pide `Sonido`) y `Transicion` (fundido entre pantallas y tema común) |
| `assets/` | solo arte y audio **finales y a tamaño de juego** |
| `tests/unit/` | pruebas headless; `tests/escena/` las que necesitan ventana |

### El core

| Clase | Fichero | Qué hace |
|---|---|---|
| `Bando` | `src/core/bando.gd` | `BLANCAS`/`NEGRAS`, `contrario()`, `adelante()`. Blancas = jugador, suben (y menor) |
| `Pieza` | `src/core/pieza.gd` | tipo, bando, `se_ha_movido`, `recien_desplegada`, `protegida` y los estados de las habilidades (`veneno`, `sangra`, `congelada`, `presa`, `capturas`, `hilos`) |
| `TableroEstado` | `src/core/tablero_estado.gd` | piezas por casilla, casillas bloqueadas, `terreno` (casilla → muro, agua, pantano, templo, oro, hielo o portal; muro y agua no se pisan), `portales` (portal → gemelo), `zona_volcan` y `calientes`, `niebla` (casillas tapadas) y `huecos` (casillas que no existen: `dentro()` da false), `mover()`, `rey_de()`, `copiar()` para simular; el movimiento y la pasiva del rey de cada bando (`poner_rey()`, `mov_rey`, `pasiva_rey`) |
| `Movimientos` | `src/core/movimientos.gd` | movimiento y ataque de todas las piezas (`pseudo`, `ataca`), también del rey según su clase (`_rey`); jaque; legalidad; coronación; `aplicar()` para hacer una jugada (también la captura saltando del peón chino) |
| `Turno` | `src/core/turno.gd` | de quién es, movimiento normal, infantería, extras y extras de caballo |
| `Tormenta` | `src/core/tormenta.gd` | la muerte súbita: anillos desde la ronda 30, uno cada 3 rondas |
| `Forma` | `src/core/forma.gd` | el tablero de cada combate: lado 6-10 y forma (cuadrado, octógono sin esquinas, estrecho y ancho, estos dos desde 8); `medidas()`, `huecos()`, `texto()` ("9×9 OCTÓGONO") y `sortear()` |
| `Terreno` | `src/core/terreno.gd` | los campos y sus reglas: llanura, plaza de oro (+2 por pieza al empezar tu turno), fortaleza (muros), río (agua con puentes), pantano (envenena), templo (cura), volcán (cada 4 rondas avisa de 4 casillas y a la siguiente arden: señal `erupcion` de `Combate`), hielo (resbala), santuario (portales: `donde_acaba()`; las líneas los cruzan en `Movimientos._deslizar`: salen por el gemelo y siguen; con una rival en el gemelo se come allí, con una propia la línea acaba en el portal. `Combate.jugar` deja en `TableroEstado.cruce` el portal que cruza la jugada, `Movimientos.portal_cruzado()`, para que la vista la dibuje entrando y saliendo) y niebla (`visibles()`; la IA juega sobre `vista()`). Las colocaciones (`TerrenoMapas.MAPAS`, diez por campo, la mitad de arriba de un 8x8, girada para la otra mitad) se adaptan a cada medida; `poner()`, `sortear()` (solo colocaciones que dejen algo en esa forma), `de_casilla()`, `valor_ia()` |
| `Combate` | `src/core/combate.gd` | lo junta todo: `poner_rey()`, `empezar()`, `jugadas()`, `jugar()`, `desplegar()`, `usar_carta()`, `comprar_sobre()`, `terminar_turno()`, fin de partida |
| `Economia` | `src/core/economia.gd` | oro, inventario de piezas (6 huecos), vender (mitad del precio), despliegue alrededor del rey, inventario de cartas (6 huecos) y la bandeja de las que no caben (`asegurar_en_inventario`, `traer_a_la_mano`, `apartar_sobrantes`, `vender_una`) |
| `Habilidades` | `src/core/habilidades.gd` | los poderes de las piezas (estático): lo que pasa tras una jugada, las acciones en vez de moverse y lo que hace el paso del tiempo; `por_que_quieta()` dice por qué una pieza tuya no puede hacer nada (congelada, encadenada, recién desplegada, sin movimientos de su clase...) |
| `Reyes` | `src/core/reyes.gd` | lo que hace cada clase de rey (estático): ataques y pasivas. La lista de cada uno está en su cabecera |
| `Cartas` | `src/core/cartas.gd` | lo que hace cada carta (estático): `objetivos()`, `puede_usar()`, `usar()` |
| `EfectosActivos` | `src/core/efectos_activos.gd` | `de(combate, bando, mira)`: todo lo que está activo en un bando (cartas que duran, las que se quedan en una pieza o en el tablero, el turno que se pierde y la pasiva del rey) con su clase, lo que le queda y lo que hace, contado desde el lado de quien mira. Una carta nueva que dure necesita aquí sus dos textos (`CARTA`) |
| Sinergias | `ReyDef.sinergia_cartas` y `sinergia_textos` | las cartas que mejora cada rey. Las reglas preguntan `Combate.mejorada(bando, id)` (o `TableroEstado.mejorada`, desde `Movimientos`); los turnos, con y sin mejora, en `Cartas.TURNOS`. Lo que se lee sale de `CartaDef.de_rey(rey)`, que devuelve la carta con el texto de la mejora. Una mejora nueva necesita las dos entradas en el `.tres` y su prueba en `prueba_sinergias.gd` |
| `Gambits` | `src/core/gambits.gd` | lo que hace cada gambit (estático): huecos, anulación del Vidente y cuándo actúa cada uno |
| `IARival` | `src/core/ia_rival.gd` | la IA de las negras: `comprar()`, `desplegar()`, `elegir_carta()` (la próxima que usaría, sin gastarla: la escena la enseña antes), `elegir_jugada()`, `puntuar()`; dificultad FACIL, NORMAL o DIFICIL |
| `Tienda` | `src/core/tienda.gd` | 3 huecos de pieza por rareza según la ronda, sin repetidas, y 2 de sobre; reroll de 10 que dobla y vuelve a 10 cada turno. Eventos (`tomar_eventos()`, `evento_en()`): al empezar tu turno, un 10 % de que vuelva a mitad de precio la baja más cara de la ronda, tuya (CAÍDO, primer hueco) o del rival (DESERTOR, segundo); salen de `Combate.bajas_ronda` |
| `Mercado` | `src/core/mercado.gd` | el Mercado Negro (estático): abre cuatro rondas de cada seis (4-7, 10-13...; `quedan(turno)` dice cuántas le faltan) con un trueque (`Tienda.trueque`) de una o dos piezas tuyas por una de una rareza más; el arconte pide una reina o dos épicas iguales. Es el único sitio, con las cartas, donde salen los caballos evolucionados y el arconte (`PiezaDef.en_tienda = false`). `Combate.eventos_tienda = false` apaga mercado y eventos (el tutorial) |
| `Misiones` | `src/core/misiones.gd` | las tres misiones del combate, solo del jugador (`Combate.misiones`; null en el tutorial). Escuchan las señales del combate y, lo que no tiene una propia (congelar, envenenar, tirar del tablero), `Combate.suceso(bando, que, cuantas)`. Al cumplirse pagan oro y `renovar()` pone otra; `cambiar(i)` la cambia por 5 de oro. No encargan lo imposible: las de una pieza piden que tu tienda la ofrezca. Una nueva: su línea en `LISTA` (texto, oro, qué cuenta, cuántas) |
| `Registro` | `src/core/registro.gd` | lo que va pasando en la partida, en frases por turnos (`lineas`, señal `apuntado`): escucha a `Combate` y al tablero. Solo cuenta lo que ve el jugador: en la niebla "algo se mueve" y las disfrazadas por Hypnosis no tienen nombre. Se guarda con el combate; en el tutorial no hay. Se conecta al tablero con métodos, no con lambdas, o se retendrían el uno al otro |
| `CombateGuardado` | `src/core/combate_guardado.gd` | el combate a medias, para el disco (estático): `guardar(combate, ia, cuentas)` y `cargar(datos)`. Recorre las variables de script de cada objeto, así que una variable nueva se guarda sola; las `Pieza` van por número y los dados, con su estado. Si cambia lo que significa un dato, sube `VERSION`. Un objeto nuevo colgado de `Combate` hay que añadirlo en `_objetos()` |

Reglas propias que ya están (y tienen prueba): el peón avanza solo una
casilla y no hay captura al paso ni enroque; el rey rival no se captura
(salvo con el gambit Rex Moritur); las
piezas comunes solo se mueven con la infantería; dar jaque cierra el turno de
las blancas; el ahogado pierde el turno (tablas solo si nadie puede mover); la
tormenta avisa una ronda y luego traga un anillo cada 3, rey incluido.

Economía: oro inicial e ingreso por turno del rey (estándar 15/15); el del
rival lo pone `IARival.preparar()` según la dificultad (10/10, 14/14 o
15/18); el primer turno propio no cobra. Se despliega en las 8 casillas
alrededor del rey y de cada abanderado propio: vacías, sin tormenta y no
amenazadas; el peón solo en su mitad. Como mucho 2 despliegues por turno (3
con la Horda: `Economia.limite_despliegues` es por bando), y la pieza
desplegada no se mueve ese turno. La tienda se renueva al empezar cada turno de las blancas y solo
ofrece piezas que `Movimientos` sabe mover (`Movimientos.TIPOS`; ya son
todas).

IA: FACIL juega al azar; NORMAL mira el cambio
en la casilla de destino; DIFICIL resta además la mejor captura que te deja.
Puntúa lo que come (x5), lo que amenaza (x2.5), el jaque (+25), avanzar,
acercarse a tu rey, no emparedar al suyo y la tormenta; si puede dar mate,
lo da. Antes de puntuar le deja sitio al rey cuando va justo y lo saca de la
tormenta. Tiene su propia `Tienda`: compra una pieza por turno (la de más
`PiezaDef.valor`, en escala x2) o ahorra, y despliega mirando al frente sin
tapar la última salida de su rey. Si le sobra oro compra un sobre
(`IARival.comprar_sobre()`) y usa sus cartas (`usar_cartas()`), menos las de
azar o de tienda (`Cartas.IA_EVITA`), que no sabe aprovechar; si la carta
pide pieza, elige la de más valor. En la escena las usa de una en una: cada
una se enseña en grande (`AnuncioCarta`) antes de que haga su efecto.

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
  que tiene al lado (de cualquier bando) se giran (`esta_girada`): lo recto
  pasa a diagonal y al revés. El tablero lo marca (`RosaVista`).
- **bruja** y **marionetista** como el rey; **emperador** como el alfil;
  **torre bastión** como la torre; los caballos evolucionados con la L (el
  caballo alfil y el caballo torre suman la diagonal o la recta; el caballo
  guerrero mata a una rival de al lado y el arquero dispara a 2 casillas,
  recto o en diagonal, los dos sin moverse y cada turno).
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
  no disparan `tras_jugada()`.
- Señales de `Combate` para la vista: `cambiada`, `estado_cambiado`,
  `accion_por_hacer` (antes de hacerla, para animarla), `accion_hecha`,
  `barajando` (Turbatio, antes de quitar y poner), `gambit_salta` (efecto,
  bando y casillas de Gelu, Fulgur, Mercenarius, Vidua, Sacro, Tandem, Rex
  Moritur, Toxicum, Candidum/Nigrum (`tributo`), Vindicta y Tabula Possesum, que dice qué hace: `tabula_come`,
  `tabula_veta` o `tabula_revive`) y `aviso`. La IA también usa las acciones
  (`IARival.hacer()`).

Reyes (`Reyes`; qué hace cada uno, en la cabecera de `reyes.gd`):
- `Combate.poner_rey(bando, id, con_oro)`, antes de `empezar()`, guarda el
  id en `Combate.reyes` y pone el movimiento y la pasiva en `TableroEstado`
  (ahí porque `Movimientos._rey` los necesita para el jaque), el oro, el tope
  de despliegues y el reroll gratis del Vidente
  (`Tienda.primer_reroll_gratis`). El rival estándar se queda con el oro de
  la dificultad (`con_oro = false`).
- Las cuentas de las pasivas van en `Combate` (`turnos_propios`,
  `capturas_rey`, `bajas_rey`, `ultimo_ataque_rey`, `fortaleza_anterior`) y
  el azar de las reglas en `Combate.azar`, al que las pruebas ponen semilla.
- `Pieza.protegida` (Fortaleza, Baluarte): no se captura, no se ejecuta, no
  se cae del tablero ni se come con los hilos; se quita cuando a su bando le
  vuelve el turno. El veneno sí la mata. Para saber si algo se puede comer
  usa `Movimientos.intocable(t, casilla)`, que junta la protegida, la fuente
  y las piezas junto a un tótem de su bando; no mires `protegida` a pelo.
- El golpe del Verdugo y el disparo del Vidente son acciones del rey
  (`Reyes.GOLPE`, `Reyes.DISPARO`), un turno sí y otro no: si fueran cada
  turno, el rey limpiaría justo a las piezas que vienen a darle mate.
- `Turno.extras_caballo` (la carga del Rey Caballero) solo vale para
  caballos.
- El peón del Nigromante espera en `Combate.peones_pendientes` y sale al
  acabar la jugada (`Reyes.resolver_pendientes()`), no en mitad de la
  captura.
- `Combate` escucha `pieza_capturada` con un método: una lambda con `self`
  haría un ciclo y no se liberaría nunca.
- Los gambits del Soberano (3 huecos) y la anulación del Vidente están en
  `Gambits`.

Gambits (`Gambits`, en `src/core/gambits.gd`, estático):
- Los activos están en `TableroEstado.gambits` (bando → ids;
  `tiene_gambit()`) porque Rex Moritur cambia el jaque: con él
  `Movimientos.en_jaque()` es siempre falso, su rey sí se puede comer y ese
  bando solo pierde cuando no le queda ninguna pieza (`Gambits.vivo()`, que
  usa `Combate._revisar_reyes()`).
- Se ponen con `Combate.poner_gambits(bando, ids)` después de `poner_rey()`
  (2 huecos, 3 con el Soberano) y antes de `empezar()`, que es donde el
  Vidente anula uno (`Combate.gambits_anulados`).
- Cuándo actúan: `Gambits.al_empezar_turno()` (Alea, Candidum, Nigrum,
  Tandem Conatus, Vindicta y los de cada N turnos de `Gambits.PERIODO`,
  contados en `Combate.contador_gambits`); `Gambits.tras_captura()`, desde
  `Combate.jugar()` (Mercenarius, Sacro, Sanguis, Fulgur, Exitum,
  Instabilis); `Gambits.al_perder()` (Vidua, Vindicta, Rex Moritur).
- `TableroEstado.vetadas` (bando → casillas que no puede pisar ese turno:
  Sacro, Tabula Possesum) lo mira `Movimientos.legales()` y se vacía al
  acabar el turno de ese bando. Meteor rompe la casilla para siempre
  (`TableroEstado.bloquear()`).
- Vulnus va en `Cartas._curar()`. Hypnosis solo cambia la vista
  (`TableroVista._textura_vista()`: las piezas del rival que lo lleva se ven
  como otras).

Cartas (`Cartas`):
- Funcionan las 92. Se metieron por tandas: `Cartas.IMPLEMENTADAS` es la
  lista de las que funcionan y los sobres solo reparten esas.
- `Cartas.OBJETIVO` dice qué cartas piden casilla: "propia", "rival" o
  "vacia" (una casilla de despliegue libre: Tótem, Fuente). `objetivos()` da
  las casillas válidas, `puede_usar()` el motivo si no se puede (y entonces
  no se gasta) y `usar()` hace el efecto.
- Cartas de dos casillas (`Cartas.SEGUNDO`: Duelo, Intercambio Forzado,
  Sacrificio Estratégico, Redirección Rápida, Ojo del Vidente):
  `objetivos2()` da las segundas y se juegan con
  `Combate.usar_carta(i, primera, segunda)`. En pantalla `TableroVista`
  guarda la primera en `_primero_carta` y avisa con `carta_pide_segundo`.
- El tótem y la fuente son piezas de tipo `totem` y `fuente`
  (`Pieza.es_objeto()`): no se mueven, son inmunes, no cuentan como baja ni
  van al cementerio, y las cartas no las eligen.
- Lo que pasa tras una jugada por las cartas (`Cartas.tras_jugada()`:
  Ascenso en Campaña, Rebote, Rosas con Espinas, Nigromancia, mercenarios y
  Última Defensa, que corta el turno) se llama desde `Combate.jugar()`. Las
  explosiones de Último Aliento esperan en `Combate.explosiones` a
  `Cartas.resolver_pendientes()`, como el peón del Nigromante.
- Dónde está cada regla especial: Prioridad Alterada en
  `Habilidades.puede_actuar()` (`Cartas.frenada()` con
  `Combate.ultima_movida`); Fortificación Real en
  `Movimientos.deja_rey_a_salvo()`; Impulso Táctico en `Combate.jugadas()`,
  que quita las capturas del movimiento de más; Mal de Ojo en
  `Combate.jugar()`.
- `Combate.usar_carta()` mira el turno, el tope de 2 por turno
  (`Cartas.LIMITE_POR_TURNO`) y la cadena del peón chino. Quita la carta
  antes del efecto (Fortuna necesita el hueco) y la devuelve si falla. Cruz y
  el dado de perder el turno ponen `Combate.acabar_turno_tras_carta`.
- Las piezas que salen por una carta van a las casillas de despliegue y no se
  mueven ese turno.
- Inventario de cartas: 6 huecos en `Economia.cartas`; se venden por rareza
  (5, 10, 20 o 50).
- Precio de los sobres: 10 el inicial, 35 Stargazer, 40 los temáticos, 70
  Blessed Ascension y 120 Crown of Legends.
- Sobres: 2 huecos en `Tienda.sobres`, con su propio dado (`rng_sobres`) para
  que no cambien las piezas de una semilla. `Tienda.abrir()` respeta la
  garantía, el tema y las etiquetas del sobre. Lo que no cabe en el
  inventario espera en la bandeja (`Economia.bandeja`): de ahí se guarda
  cuando hay sitio (`sacar_de_bandeja`) o se vende todo (`vender_bandeja`), y
  mientras quede algo no se compra otro sobre. La IA, al empezar sus compras,
  guarda lo que le cabe y vende el resto.
- `Combate.corona_a` es por bando (Promoción Exclusiva, Fiebre del Arconte).
- Efectos que duran: viven en `TableroEstado.efectos` (bando → id →
  `{turnos, espera, n}`) porque algunos cambian cómo se mueven las piezas, y
  se ponen con `Combate.poner_efecto(bando, id, turnos, espera)`. `turnos`
  0 = solo este turno (se quita en `terminar_turno()`), -1 = para siempre, N
  = se cuenta al empezar cada turno propio; primero baja `espera` ("tu
  próximo turno"). Al acabarse llama a `Cartas.al_expirar()`. `n` cuenta las
  veces que se ha jugado (el Broche se acumula). Se pregunta con `activo()`,
  y así lo miran `Movimientos` (Tregua, Peón Rápido, Regla Flexible, Campo
  Encantado, Infiltración) y `Habilidades`.
- Rebajas: `Combate._actualizar_tienda()` pone `Tienda.descuento` y
  `Tienda.rebaja` en la tienda del bando que juega la carta
  (`Combate.tienda_de()`; la del rival es `tienda_rival`, la de la IA).
  `Tienda.gratis` marca el hueco del Mercader de Sombras, que no se tira al
  renovar.
- `Combate.cementerio` guarda los tipos (no el rey) que caen de cada bando,
  para Lázaro y la Marcha de los Caídos; `turnos_perdidos` hace saltar turnos
  enteros (Pacto Oscuro, Fallo Crítico). Si quedan dos turnos seguidos del
  rival, `CombateEscena._esperar_rival` corta las acciones pendientes del
  primero al cambiar de ronda. `movidas_turno` impide repetir pieza con
  Asalto Coordinado.
- Estados de `Pieza` que ponen las cartas: `de_oro`, `recompensa`, `inmune`
  (no se envenena, no sangra ni se congela), `alfa`, la bomba, el Mal de Ojo
  y el mercenario. La vista los marca: punto dorado, borde naranja con $,
  círculo claro, la bomba atada con los turnos que le quedan (`BombasVista`),
  marco morado con "!" y una "M" con su número.

### La run

En `src/run/`, sin nodos salvo la pantalla:

| Fichero | Qué hace |
|---|---|
| `rivales.gd` | `Rivales`: las 10 plantillas de rival (`PLANTILLAS`: piezas favoritas fijas y con probabilidad, y el peso de cada gambit). `rodar(id, amenaza, nivel, rng)` da una tirada concreta: la amenaza (1-3) es lo que promete la ficha, y el nivel de fuerza (1-5, `NIVELES_FUERZA`) fija la dificultad de la IA, la rareza máxima de su tienda y los gambits. `rodar_jefe(rey, nivel_jefe, rng)`: 4 favoritas (alguna legendaria) y 2 gambits fuertes (3 con el Soberano) |
| `estado_run.gd` | `EstadoRun`: rey, jefe, `nivel_jefe` (1-4), combates desde el último jefe (3 antes del primero, 2 antes de los demás) y victorias. `opciones()` da 3 rivales, o el jefe solo, y se tiran una vez por paso; `elegir(i)`; `ganar()` (vencer al jefe desbloquea su rey y sube de escalón; tras el de nivel 4, run completada); `perder()` acaba la run, no hay vidas. `amenaza_minima()` y `fuerza()` hacen que los primeros combates sean más suaves |
| `progreso.gd` | `Progreso` (estático, sin nodos, como `Catalogo`): lo que dura entre runs. `medallas`, `reyes_desbloqueados`, `comprados` (piezas, cartas y gambits) y las `ofertas` de la tienda de medallas: 5 de lo que aún no tienes, con `PESOS` por tipo y precios `PRECIO_*` (un rey, 10 + 2 por nivel); `cambiar_ofertas()` cuesta 1 medalla. También `tutorial_hecho` y `guias_vistas`. `comprar(i, run)`: un rey se desbloquea; lo demás va a `comprados` y a la run en curso. `EstadoRun.nueva()` mete lo comprado en el equipo. `reiniciar()` es para las pruebas. Guardado: `guardar()`, `cargar()` y `borrar()` sobre `ruta` (`user://progreso.save`, con `store_var` y `VERSION`; un fichero roto o de otra versión se ignora), con la run dentro (`EstadoRun.a_dict()` y `desde_dict()`, estado del dado incluido) |
| `encrucijada.gd` | `Encrucijada`, la pantalla de la run: decide qué vista toca y hace lo que piden sus botones (`empezar_run`, `continuar`, `luchar`, `coger`, `comprar`, `abandonar` con dos pulsaciones, `nueva_run`...). En `refrescar()` guarda y cambia la vista (nodo `Vista`): tienda de medallas (`viendo_tienda`), sin run la elección de rey, run acabada el resumen, run recién empezada el equipo inicial (`viendo_sorteo`), premio por cobrar la recompensa, cuando toca el jefe su presentación (`VistaJefe`) y si no el camino. `luchar(i)` y VOLVER AL COMBATE llevan a la Colección preparando (`Coleccion.preparando`), y de ahí al combate. Se monta por código |
| `arte_run.gd` | `ArteRun` (estático): el arte de `assets/arte/run/` y lo común de las vistas: `pantalla(fondo)`, `titulo` (con su línea de debajo, `Subtitulo`), `medallas` (placa arriba a la derecha), `imagen`/`icono`, `rotulo`, `boton`, `cartel` (placa oscura con texto), `dibujo(tipo, id, lado)` (pieza o carta en su `CasillaRareza`, gambit con su moneda, rey) y `ficha(tipo, id)` (nombre, rareza y texto). `PANO_VITRINA` y `PANO_PREMIO` son el paño de cada fondo |
| `vista_inicio.gd` | `VistaInicio`, sobre el salón: sin run, NUEVA RUN con tus reyes (`Rey_<id>`), su pasiva, EMPEZAR RUN, TIENDA DE MEDALLAS y MENÚ. Con la run recién empezada, TU EQUIPO INICIAL: la máquina (`Maquina`) gira sus 5 rodillos (`Rodillo0`..`4`) y para en las piezas sorteadas (`EstadoRun.sorteo_piezas()`); SIGUIENTE abre la caja con las 20 cartas del mazo por rareza (`sorteo_mazo()`) y EMPEZAR LA RUN (`Continuar`) va al camino |
| `vista_camino.gd` | `VistaCamino`, ELIGE TU CAMINO: el jefe que espera (placa `Jefe`), las paradas de los rivales en placas de madera (`Rivales`, `Ficha0`..), con el tablero centrado (`MiniCampo`, incluidas las posiciones iniciales), nombre, calaveras, dificultad, terreno, medida y premio. Al pasar el ratón salen las reglas del campo, las favoritas y los gambits. Las rutas curvas unen al jugador con cada parada y los trazos siguen hacia el jefe. Se pulsa una ficha (`elegir(i)`) y CONFIRMAR (`Luchar`). Con un combate a medias sale VOLVER AL COMBATE en vez de las fichas. Pulsar la placa `Jefe` abre su `FichaJefe`. Justo después de vencer a un jefe, la línea de debajo del título dice qué te ha dado y abajo sale la TIENDA DE MEDALLAS |
| `vista_premio.gd` | `VistaPremio`, la RECOMPENSA: cada objeto en su soporte (`Premio`, `Objeto0`..), que se marcan en un draft (`elegidos`); el cofre se abre antes de enseñar lo que trae; las medallas ganadas y COGER |
| `vista_tienda.gd` | `VistaTienda`, la TIENDA DE MEDALLAS: 5 ofertas en su expositor (`Ofertas`, `Oferta0`..), cada una con su precio por botón (`Comprar`, COMPRADO si ya es tuya), VOLVER y CAMBIAR |
| `vista_resumen.gd` | `VistaResumen`: la run acabada según `EstadoRun.final` (victoria, derrota, tablas o abandono), tu rey (caído si no la completaste) y el `Resumen` (`filas(run)`: rey, combates, jefes, rival alcanzado, medallas y las cuentas que no sean cero); NUEVA RUN y MENÚ |
| `vista_tablas.gd` | `VistaTablas`: un combate en tablas (`EstadoRun.en_tablas`). Repetirlo contra el mismo rival cuesta `coste_tablas()` medallas (2, y 2 más cada vez); sin pagar, la run se acaba |
| `cuentas_combate.gd` | `CuentasCombate`: turnos, capturas, bajas, oro y cartas de un combate, escuchando sus señales; al acabar se suman a la run (`sumar_cuentas`) |

En `src/jefes/`, lo que hace distinto a cada jefe a la vista (las reglas están
en `Reyes`):

| Fichero | Qué hace |
|---|---|
| `escenarios_jefes.gd` | `EscenariosJefes` (estático): la sala de cada rey (`TEMAS`: nombre y colores `luz`, `madera`, `metal`, `clara`, `oscura` y `tela`), sus dibujos (`sala`, `objeto`, `cantonera`), el color de cada nivel de amenaza y `casilla()`, que tiñe la textura de las casillas. El estándar no tiene: nunca es jefe |
| `ambiente_jefe.gd` | `AmbienteJefe`: en el combate contra un jefe, viste la mesa, el marco, las casillas, las placas y la vitrina con `shaders/acabado_jefe.gdshader`, pone los tapetes tras los gambits y las cantoneras, y junto a los gambits del rival su objeto. `escuchar(combate)` en cada partida nueva |
| `atrezo/` | el objeto de cada jefe, que hereda de `AtrezoJefe` y se anima con `saltar(casilla)` cuando el core emite `Combate.rey_actua(bando, casilla)` de las negras. El Verdugo y el Caballero no llevan: en su sitio va su `MedidorPasiva`. Los demás con pasiva que se cuenta la llevan en cifras bajo el objeto (nodo `Cuenta_negras`) |
| `vista_jefe.gd` | `VistaJefe`: la presentación antes de pelear, en su sala: el rey, su pasiva lo primero, su movimiento, sus piezas favoritas, sus gambits y la recompensa; LUCHAR CONTRA EL JEFE (`Luchar`). La primera vez que se ve cada uno, `entrar()` y la cortinilla `jefe` |
| `ficha_jefe.gd` | `FichaJefe.abrir(padre, id)`: la ventana que sale al pulsar su cartel en el camino |
| `panel_jefe.gd` | `PanelJefe`: las piezas de esas dos pantallas (madera con filete y gemas de color, textos que se encogen, retrato y tablero de movimientos) |

- Para que una pasiva nueva mueva algo en la pantalla, emite `rey_actua` en
  `Reyes` (la casilla, o `Reyes.SIN_CASILLA` si no tiene una).

- Todo el azar de la run va con un `RandomNumberGenerator` que se pasa: con
  la misma semilla sale la misma tirada (lo necesitan las pruebas y el
  guardado).
- `EstadoRun.actual` y todo `Progreso` son estáticos y van a disco: la
  Encrucijada carga el guardado una vez (`Progreso.cargado`) y guarda en cada
  `refrescar()`. El combate de la run se guarda en `EstadoRun.partida` al
  empezar cada turno y tras cada cosa que haces en el tuyo
  (`CombateEscena._vigilar_partida`): al volver sale "TIENES UN COMBATE A
  MEDIAS" y sigue donde estaba (VOLVER AL COMBATE), con los mismos dados.
- Las pruebas guardan en `user://pruebas_progreso.save`: lo pone
  `tests/correr_pruebas.gd` y lo borra al final, así que nunca pisan el
  guardado del juego.
- `user://` es una carpeta propia (`config/custom_user_dir_name` en
  `project.godot`; en Windows, `%APPDATA%\RogChess`). No cambies eso: la
  carpeta por defecto de Godot va por el nombre del proyecto y se mezclaría
  con la de otros proyectos que se llamen igual. En la web, cada web tiene
  su propio almacenamiento.
- `combate_escena` mira `EstadoRun.actual`: con una run y un rival elegido
  no hay desplegables: tus gambits son los equipados, y el rey, los gambits,
  la dificultad, la tienda y el campo (`lado`, `forma`, `terreno`,
  `variante`; los `COMBATES_LLANOS` primeros, llanura de 8x8) del rival
  salen de su tirada. Su tienda saca sus favoritas un 35 % de
  las veces (`Tienda.favoritas`) y no ofrece nada por encima de
  `Tienda.rareza_max`.
- Al acabar la partida el resultado se apunta en la run (tú eres las
  blancas); con tablas, a `VistaTablas`; tras un jefe, a la tienda de medallas. En la partida libre, Esc vuelve
  a la Encrucijada.
- Tu equipo de la run, que se sortea al empezar: `EstadoRun.piezas` (lo que
  tu tienda puede ofrecer, `Tienda.permitidas`; `EQUIPO_INICIAL` 2/1/1/1 por
  rareza), `cartas` (todas las cartas que tienes en la run: las 20 del
  sorteo más premios y compras) y `mazo` (las 20 que llevas al combate y
  sacan tus sobres, `Tienda.mazo`, que pasa a `Tienda.abrir()`; si de ahí no
  sale nada, cualquiera; `MAZO_INICIAL` 8/6/4/2). El mazo nunca pasa de su
  cupo por rareza (`marcar_carta()`, `mazo_completo()`, `limite_rareza()`,
  `total_mazo()`): una carta nueva va a `cartas` y, si hay hueco en su
  rareza, entra sola en `mazo`; si no, se cambia en la Colección. `gambits`
  (empiezan vacíos), `equipados` (hasta
  `huecos_gambit()`) y `favoritas` (una de tus piezas por rareza;
  `marcar_favorita(id)`, la nueva sustituye a la de la suya): tu tienda del combate las saca más, como
  las del rival (`Tienda.favoritas`). Gambits y favoritas se eligen en la
  Colección antes de cada combate.
- El premio: `Rivales.rodar_recompensa()` tira la receta según la amenaza
  (`RECOMPENSAS`: draft, directo o cofre; "item" es pieza o carta según el
  gusto de la plantilla). `EstadoRun.ganar()` la convierte en cosas que aún
  no tienes (`generar_premio()`; si un tipo está agotado pasa a otro) y
  `cobrar(indices)` las mete en el equipo. Mientras hay un premio por cobrar,
  `elegir()` falla. El jefe no da premio: te llevas su rey. Mientras no
  tengas gambits, todos los rivales dan el primero (`PRIMER_GAMBIT`).
- Medallas: cada premio trae aparte las suyas (`Rivales.MEDALLA_PESOS` según
  la amenaza, más `COFRE_MEDALLAS` si es cofre) y cada jefe,
  `Rivales.JEFE_MEDALLAS` (7). `ganar()` las suma a `Progreso` al momento.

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
  `i18n/textos.csv` contiene las columnas `keys,en,fr,pt,it,de,nl,sv`. Godot
  importa cada idioma a su propio `.translation` local. Al añadir una fila
  conserva los marcadores de formato y los atajos en todos los idiomas.

### El combate en pantalla

La escena principal es el menú (`src/menus/menu_principal.tscn`);
`src/run/encrucijada.tscn` es la run y `src/combate/combate.tscn` el
combate, de la run o de la partida libre (`CombateEscena.forzar_libre`
desde el menú, aunque haya un combate de la run a medias).

| Fichero | Qué hace |
|---|---|
| `combate_escena.gd` | monta un `Combate`, conecta señales y saca mensajes. Arriba a la izquierda, dos desplegables eligen tu rey y el del rival (`rey_jugador` y `rey_rival`, estáticos; `elegir_rey()` para las pruebas) y empiezan otra partida, y abajo a la izquierda otros dos, el terreno y el tablero (`campo_libre`, estático); en la run, arriba va contra quién juegas y en qué terreno (`InfoRun`). Los tableros que no son de 8 se escalan para ocupar el mismo hueco. Los gambits de cada bando (`gambits_jugador` y `gambits_rival`, estáticos) se eligen en sus huecos de la mesa (`GambitsMesa`). Conecta la ficha con lo que hay bajo el ratón. El rival lo juega `IARival` con pausas (`dificultad` exportada, NORMAL por defecto); con `rival_al_azar = false` se juega a dos con el ratón |
| `disposicion.gd` | `Disposicion`: dónde va cada cosa en la pantalla de combate (barra, tablero, tienda, ficha, PASAR TURNO, la pestaña del inventario y su cajón de una fila (`CAJON`), que la tapa a ella y no a las casillas, y las columnas de gambits con el arranque de su surco). `tablero(tam)` centra un tablero de otra medida en el sitio del de 8x8; `CAMPO`, los desplegables de terreno y tablero |
| `marco_tablero.gd` | `MarcoTablero`: el marco dorado alrededor de las casillas, en 25 trozos (las cantoneras y los adornos a su tamaño, solo se estiran los tramos lisos), con las letras arriba y los números a la izquierda (el 1 abajo, en tu lado). `lados()`: dónde empieza y acaba lo que se ve del marco (hasta ahí llegan los surcos de los gambits) |
| `arte_combate.gd` | `ArteCombate`: las texturas de la pantalla y lo que se monta con ellas: `placa()` y `boton_placa()` (placa oscura con doble filo), `placa_madera()` (madera con marco fino: guías, tutorial y resumen de la run), `rotulo()` (texto con contorno oscuro; `espaciada()`, la letra con un píxel más entre letras), `texto()` (crema con sombra), `precio()` (moneda pequeña y cifra) e `icono(tex, alto)` (un dibujo con detalle, reducido). `DETALLE` (3): a cuántas veces su tamaño van los dibujos pequeños con detalle (sobres, bolsa, emblemas de gambits, iconos), para que no se emborronen en pantallas grandes |
| `ficha_combate.gd` | `FichaCombate`: la ficha de abajo a la derecha: placa oscura, el dibujo en un hueco, el nombre y la rareza (en su color) centrados, una raya dorada y, en las piezas y los reyes, la rejilla de 7x7 de `patron(tipo, rey)` (el rey, según su clase) con su leyenda (verde mueve, rojo captura sin poder moverse) junto a la descripción; en los sobres, una barra por rareza; en los gambits, su ejemplo en marcha (`DemoGambit`) junto al texto; en las cartas, el texto a todo el ancho. Si el texto no cabe, junta las líneas. `pieza()`, `lobo(pieza, manada)` (lo que hace con los lobos que hay y lo que ganaría con otro), `sobre()`, `carta()`, `gambit()`, `terreno()` y `vacia()` |
| `panel_registro.gd` | `PanelRegistro`: el registro (`Registro`) en el sitio de la ficha. Lo abren y cierran el libro de la barra y su tecla (L); mientras el ratón señala algo, deja ver la ficha |
| `arrastre_pieza.gd` | `ArrastrePieza` (nodo `Arrastre` del HUD): arrastrar una pieza del inventario a su casilla (o a VENDER) y una del tablero a su jugada. Sin apartar el ratón sigue siendo un toque: queda elegida. Soltarla donde no puede ir la devuelve |
| `fx_arrastre.gd` | `FxArrastre` (nodo `Mano` de `ArrastrePieza`): cómo se ve la pieza arrastrada. Se levanta, cuelga del ratón como un péndulo y suelta chispas de oro y de su rareza; al soltarla cae en su casilla (`TableroVista.cae_desde` si se despliega), vuelve por el aire o se encoge en VENDER. La del tablero es su propio sprite: al acabar hay que dejarle giro, escala y `z_index` como estaban |
| `fx_arrastre_suelo.gd` | `FxArrastreSuelo` (en `TableroVista.suelo`, justo bajo las piezas): la silueta en la casilla de origen, la sombra, las cuatro esquinas que se cierran donde caería (doradas; rojas si captura, celestes si se despliega) y el polvo al posarse |
| `polvo_pixel.gd` | `PolvoPixel`: motas cuadradas en la rejilla del dibujo que saltan, caen y se consumen (`mota()`, `golpe()`) |
| `gambits_mesa.gd` | `GambitsMesa`: los huecos de un bando (2, o 3 con el Soberano; con 2 van abajo), cada uno con su sombra y sus dos cuñas, unidos por un surco que llega hasta el marco del tablero (`lados_marco`); dentro, el emblema del gambit (`Arte.gambit_hueco`, a un tercio) y en gris el anulado. Al pasar el ratón se enciende un halo y el emblema crece. Los que saltan cada N turnos (Turbatio, Gelu, Toxicum, Meteor, Tabula Possesum) llevan debajo una plaquita con un reloj de arena y los turnos que les faltan (`contar`; el último, en oro). En la partida libre (`elegible`) un clic abre la lista |
| `demo_gambit.gd` | `DemoGambit`: el ejemplo de un gambit en la ficha, un tablerito de 5x5 que lo enseña en bucle (Turbatio: el reloj baja y las piezas del rival se barajan; Gelu: casillas heladas...). Cada gambit tiene su guion en `DEMOS`: las piezas de salida y los pasos (mover, quitar, marcar, letreros, reloj, meteoro, barajar...). Solo corre mientras se ve |
| `tablero_vista.gd` | `TableroVista`: casillas de 60 px, terreno (`ArteCampo`) y tormenta en `_draw` (los huecos no se pintan); piezas como `Sprite2D` con y_sort, cada una dentro de su casilla (`_encajar`: apoyan a `SUELO` del borde de abajo y las altas, como el rey, se encogen lo justo; `parte_visible`, `escala_para`); `MarcasCasilla` anima a 12 fps sobre el terreno y bajo las piezas las esquinas doradas y la sombra de la pieza seleccionada (se eleva con `_elevar`), las runas de esmeralda de movimiento, los colmillos carmesí de captura y la silueta de la pieza que se va a desplegar; `pulsar(casilla)` es el clic (público para las pruebas) y `encima` avisa de la casilla bajo el ratón. Pulsar una pieza tuya que no puede hacer nada la hace decir que no (`negar`: se sacude y su casilla se enciende en rojo), laten las que sí pueden (`latir`) y `pieza_quieta` lleva el motivo al mensaje. Una jugada que cruza un portal, o que acaba en uno, se dibuja hundiéndose en él y brotando del gemelo con el anillo de teletransporte (`_por_portal`, `FxTeletransporte`); las que baraja Turbatio se van y vuelven igual (`_al_barajar`). La pieza comida por una flecha o un tajo no cae hasta el golpe (`retrasar_captura`). Con niebla tapa lo que el jugador no ve y esconde ahí las piezas rivales (`oculta()`); lo que tiene niebla pero ves queda translúcido, y la niebla entra y sale suave (`_pintar_bruma`). Dibuja también ejecutables (X roja), protegidas (una cúpula de cristal azul con su escudo, `_burbuja`), el contador de los aprendices y, en cada lobo, los 4 zarpazos de su manada (tantos encendidos como lobos tiene su bando: crema, rojo con 3, oro con 4) |
| `hielo_vista.gd` | `HieloVista` (dentro de `TableroVista`, debajo de las piezas): la pieza y la casilla se hielan desde abajo y se agrietan al deshelarse (`shaders/hielo_pieza`). Hay un azul por bando en la pieza y una capa translúcida en la casilla para distinguir su color. Gelu, la onda del emperador y la pieza congelada comparten la capa cuando coinciden. El hielo acaba al irse el último efecto |
| `hilos_vista.gd` | `HilosVista` (dentro de `TableroVista`, encima de las piezas): los 3 carretes de carga de cada marionetista (abajo a la izquierda) y, cargado, una chispa; con él elegido, un hilo violeta que cuelga hasta cada pieza rival que puede mover, con esquinas (`TableroVista.objetivos`, `marioneta`), tenso hacia la elegida; al usarlos, el tirón que sigue a la marioneta |
| `golpes_vista.gd` | `GolpesVista` (dentro de `TableroVista`): matar sin moverse. Golpe (caballo guerrero, rey guerrero) y ejecutar (asesino): la pieza coge impulso, embiste y deja un `FxTajo`; disparo (caballo y rey arquero): tensa y suelta una `FxFlecha`. Escucha `Combate.accion_por_hacer`. Al comer moviéndose, el guerrero, el verdugo y el asesino también dejan su tajo |
| `fx_explosion.gd` | `FxExplosion`: una explosión en una casilla (`assets/arte/tablero/explosion`). La silueta se parte en fragmentos angulosos de su propia textura. Estos giran, rebotan y se desvanecen al posarse. La lanza `TableroEstado.explosion` (bombas, Golpe Fortuito, Fallo Crítico, Exitum, Último Aliento, volcán y meteorito) |
| `fx_tajo.gd`, `fx_flecha.gd`, `fx_cura.gd`, `fx_teletransporte.gd` | Efectos sueltos del tablero: el tajo de un golpe (guerrero, verdugo, asesino), la flecha en tres tiempos, la luz de curar (`FxCartas`) y el anillo que se traga o rehace una pieza (`assets/arte/tablero/teletransporte`, 4×4 fotogramas a 3x) |
| `jaque_vista.gd` | `JaqueVista` indica el jaque con un borde carmesí pulsante y una exclamación dentro de la casilla del rey |
| `fx_resbalon.gd`, `fx_veneno.gd` | El derrape en el hielo (la pieza que resbala hace vaivén, deja rayas de escarcha y salta escarcha al arrancar y al frenar; lo lanza `TableroVista._al_mover` en el segundo movimiento del mismo fotograma) y la gota que envenena (cae, se hace charco con vetas y burbujas; `EstadosVista`) |
| `fx_baja.gd` | `FxBaja` anima veneno, sangrado, empujones, espinas, sacrificios, inestabilidad y hechizos según la causa que adjunta `TableroEstado.pieza_capturada`. Anima una copia de la figura para que la casilla pueda recibir otra pieza enseguida. Los empujones reciben además su dirección |
| `gambits_vista.gd` | `GambitsVista` (dentro de `TableroVista`, debajo de las piezas): escucha `Combate.gambit_salta` y lanza el efecto de cada gambit. Para Alea recibe `Combate.alea_tirada` al empezar el turno: `FxAlea` voltea una moneda y revela el movimiento extra o el oro perdido. Dibuja también lo que se queda: las casillas vetadas (las de Sacro, sello de oro con esquinas de luz; las de Tabula, la boca entornada con aspas moradas), la corona pequeña del rey con Rex Moritur y, si ha caído, dos trazos de oro a los pies de las piezas que siguen |
| `fx_gambit.gd`, `trazos_gambit.gd`, `fx_boca.gd`, `fx_tandem.gd` | `FxGambit` combina animaciones de sprites y trazos por casilla. `GambitsVista.activado` ilumina el emblema de su bando. Sanguis señala las heridas nuevas y `TableroEstado.sangrado_persistente` avisa cuando Vulnus impide curarlas. Hypnosis se anuncia sin revelar la identidad de la pieza. Tabula usa `TableroVista.abrir_boca` y Tandem Conatus dibuja aros. |
| `fx_meteor.gd` | Meteor inicia la caída antes de resolver el golpe. La vista conserva el aspecto de la casilla y el sprite hasta el impacto, cuando suena el golpe y se dibuja la explosión. `TableroEstado.crateres` guarda la marca permanente que se pinta también al reanudar |
| `pixeles.gd` | `Pixeles`: dibujo píxel a píxel en una rejilla (sellos de filas de letras, rectas, esquinas) para cadenas e hilos, y `fotograma()`, uno de una tira de dibujos |
| `rosa_vista.gd` | `RosaVista` (dentro de `TableroVista`): alrededor de cada rosa de los vientos, su aura turquesa con un aspa en cada casilla libre, debajo de las piezas; encima de las que giran (`Movimientos.esta_girada`, de los dos bandos), una chapa que cambia de cruz a aspa, y dos flechas que dan la vuelta cuando empiezan o dejan de girar. `FichaCombate` enseña los movimientos ya girados |
| `cadenas_vista.gd` | `CadenasVista` (dentro de `TableroVista`): las cadenas del grillete en píxeles de hierro, por detrás de las piezas, con argolla en los pies de la presa; al encadenar la cadena sale a tirones y saltan chispas, y con el grillete elegido cuelga una cadena floja hacia cada pieza que puede encadenar, con esquinas de hierro (`TableroVista.objetivos`) |
| `estados_vista.gd` | `EstadosVista` (dentro de `TableroVista`): en la esquina de abajo a la derecha de cada pieza, una placa por estado con su icono y sus turnos (veneno, sangrado, hielo, maldición), apiladas; la placa salta al bajar el número y en el último turno del veneno o del sangrado sale una calavera roja. El veneno tiñe la pieza de verde con un charco y burbujas, el sangrado de rojo con gotas que caen, el hielo echa destellos, y al ganar un estado salpica |
| `bombas_vista.gd` | `BombasVista` (dentro de `TableroVista`): la bomba atada a su pieza, con la mecha encendida y los turnos que le quedan |
| `bandeja_cartas.gd` | `BandejaCartas`: a la derecha del tablero, bajo los gambits del rival, las cartas de un sobre que no te cabían (`Economia.bandeja`), apiladas en pequeño y en abanico con el ratón; un clic o la tecla B las saca a la mesa en grande (`MesaCartas`) y VENDER las vende todas. Solo se ve con alguna dentro |
| `fx_cartas.gd` | `FxCartas`: apunta las piezas antes del efecto (`Combate.carta_por_usar`) y después anima los cambios de sitio, bando, tipo y estado, las altas y las bajas. Marca las casillas elegidas y, para un efecto general, lanza una onda. Escucha `Combate.carta_sorteada` para revelar el resultado confirmado y acompasar los refuerzos con el medidor |
| `fx_sorteo_carta.gd` y `fx_dado_caos.gd` | `FxSorteoCarta`: lanzamiento de Cara o Cruz, Dados del Caos, aguja de Refuerzos Inesperados, frasco de Poción Extraña y rueda de Ruleta del Destino. El dado proyecta sus seis caras, rebota por la tabla y deja de frente la cara confirmada. La moneda sirve también para Fallo Crítico. Si la sinergia de Azar repite, se ven las dos tiradas con su aviso entre medias (`Cartas.SE_REPITE`). Las tiradas se muestran en orden y el rival espera a que acaben |
| `anuncio_carta.gd` | `AnuncioCarta`: cuando el rival usa una carta, su cara en grande sobre el tablero oscurecido con "EL RIVAL USA UNA CARTA"; el rival espera a que se vea antes de que haga su efecto |
| `hud_combate.gd` | `HudCombate`: la barra de arriba (engranaje de pausa; la pastilla del turno, marfil o pizarra con su ficha: "TU TURNO · 3"; lo que queda por mover, "mov 1 · infantería +1", con la cuenta de la pasiva de tu rey; "Piezas 1/2" y "Cartas 0/2" del turno; los efectos, `EfectosBarra`; el libro del registro; el oro), PASAR TURNO, mensajes y cartel final. Cuando ganas oro, unas monedas (hasta 12) vuelan en arco desde donde sale (`desde_oro`: la casilla de la captura, la carta vendida; si no, el centro del tablero) hasta el contador, que sube al llegar y late. Si solo queda la infantería, la pastilla y el aviso laten. Los nodos están en la escena, el script los viste y los rellena |
| `efectos_barra.gd` | `EfectosBarra`: en la barra, junto al oro, dos medallones (TUS EFECTOS, marfil; EFECTOS DEL RIVAL, pizarra) con cuántas cosas tiene activas cada bando, apagados si no hay ninguna. Al pasar el ratón sale una placa de madera con cada una: el símbolo de su clase, de qué es, cuánto le queda y lo que hace. La lista la da `EfectosActivos` |
| `cierre_combate.gd` | `CierreCombate`: el final: el rey vencido cae (una copia de su dibujo), el tablero se oscurece y sale la placa con el resultado y un botón (`seguir`), en la mitad contraria al rey. Los textos los pone `CombateEscena._textos_final` |
| `gambits_activos.gd` | `GambitsActivos`: al empezar un combate de la run, los gambits de cada bando con lo que hacen. Se va solo, con ENTENDIDO o al jugar; la pasiva de tu rey se dice después |
| `medidor_pasiva.gd`, `medidor_herradura.gd` | `MedidorPasiva`: en la columna de gambits, el depósito que se llena hacia la pasiva de su rey (`Reyes.medidor`; solo los de `REYES`: Verdugo, Alquimista, Nigromante y Caballero, este con su herradura). Encima pone de quién es: TU REY o RIVAL. El Alquimista que no tiene a quién evolucionar lo deja lleno (`Combate.evolucion_guardada`) hasta que lo tenga. Al saltar se enciende, se vacía y, si da movimientos, manda un hilo (o huellas) hasta la barra |
| `panel_misiones.gd` | `PanelMisiones`: el icono de las misiones y su tecla asignada en la barra. El cuadro se abre al pasar el ratón, se queda hasta que se mira otra cosa (`soltar`) y se fija con un clic o con su atajo (`fijar`). Cada placa con lo que pide, lo que paga y su barra; un clic pregunta si se cambia. La cumplida se ve en verde 1,2 s y deja su sitio a otra |
| `apertura_sobre.gd` | `AperturaSobre`: el sobre espera a que la estela del ratón lo cruce. Un clic sobre él, Espacio o Intro cortan por arriba. El filo sigue el gesto. Después de un destello breve, las dos mitades se separan y se desvanecen mientras salen las cartas a `MesaCartas`. `ensenar()` saca las de la bandeja directamente. La escena abre los sobres de uno en uno (`_por_abrir`) |
| `mesa_cartas.gd` | `MesaCartas`: las cartas en grande y en fila; la que tiene el ratón encima se adelanta y enseña debajo USAR (A), GUARDAR (D) y VENDER (S). Un clic fuera, GUARDAR TODAS, Espacio o Intro las recogen: al inventario y, las que no caben, a la bandeja. Usar una recoge las demás y deja a la escena pedir la casilla; si se cancela, vuelve a su sitio |
| `panel_tienda.gd` | `PanelTienda`: la vitrina. Las 3 piezas de pie sobre cojines de su rareza (a 0,37, con su sombra), los 2 sobres (a 58 de alto, `ALTO_SOBRE`) con un resplandor de su rareza, los precios en el canto de las baldas, el cristal encima y el botón de cambiar con su tecla y su precio. Lo que vuelve a mitad de precio lleva su letrero y la cifra en verde; con el Mercado Negro, los sobres se corren a la izquierda y el trueque (`%Trueque`) va en la tercera columna, con los turnos que le quedan. Los botones (`%Hueco0` a `2`, los de `Sobres`, `%Reroll`) son zonas sin dibujo; `encima` avisa a la ficha |
| `cortinas_tienda.gd` | `CortinasTienda`: el terciopelo que tapa la vitrina mientras juega el rival y al cambiar el género (`tapar()`) |
| `panel_inventario.gd` | `PanelInventario`: la pestaña bajo el tablero (flecha, "Inventario", cuántas piezas y cartas llevas y su tecla) y el cajón de una fila que la tapa (clic o su tecla), sin tapar casillas: a la izquierda el título, que lo pliega, y VENDER; en medio, seis ranuras; a la derecha, las pestañas Piezas y Cartas (`PanelCartas`). Elegir una pone el tablero en modo despliegue (`TableroVista.preparar_despliegue`) y el cajón sigue abierto; al vender avisa (`vendida`) de dónde salen las monedas |
| `panel_cartas.gd` | `PanelCartas`: las 6 cartas en el cajón, cada una con su ilustración en su ranura (`huecos`; el nombre y la rareza los da la ficha) |
| `ranura_inventario.gd` | `RanuraInventario`: un hueco del inventario (70×61), la ranura de marco dorado con una pieza de pie (a 0,37) o la ilustración de una carta (`"lamina"`). `RanuraInventario.boton(nombre)` la mete en un botón sin dibujo (nodo `Ranura`) que se aclara al pasar el ratón |
| `carta_grande.gd` | `CartaGrande`: la cara de la carta (`CaraCarta`) sobre el tablero, con USAR (A), VENDER (S) y CERRAR (D). Si pide pieza, `TableroVista.preparar_carta()` marca las que valen y el clic la usa; un clic fuera no la gasta |
| `atajos_combate.gd` | `AtajosCombate` (nodo `Atajos` de la escena): las teclas de `Ajustes` (ESPACIO, R, TAB, 1-6, A, S, D, M, B, L) pulsan los mismos botones que el ratón (`atender(tecla)`), así valen sus mismas guardas. Nada con una guía abierta (grupo `Guia.GRUPO`), en pausa o con el combate acabado. Los números valen también por su sitio en el teclado. Cada botón lleva dibujada su tecla (`Tecla`) |
| `montajes.gd` | posiciones de salida: `campo(c)` (el tablero de un combate: medidas, huecos y terreno de `c`, y los reyes en el centro de su fila del fondo), `inicio()` (lo mismo en llanura de 8x8) y `clasico()` (para pruebas) |
| `arte_campo.gd` | `ArteCampo`: el terreno dibujado a mano (agua, puentes, muro, pantano, templo, oro, hielo, portales con el color de su pareja, volcán y niebla), en el tablero y en el mapa pequeño de la ficha del camino. Los puentes son las casillas junto al agua en su fila. La niebla es una loseta (`tablero/niebla_0` a `_15`, según los lados que dan a lo que se ve, donde se deshilacha) con jirones claros que la cruzan despacio |

Textos del combate: los títulos y los botones van en mayúsculas (TIENDA,
PASAR TURNO, VENDER); los de información (la barra, la ficha, el inventario),
como se escriben y con contorno (`ArteCombate.rotulo`), y a tamaño pequeño
con la letra espaciada.

Arte: cómo se prepara y qué hay en cada carpeta, en `assets/arte/LEEME.md`.
Piezas: `assets/arte/piezas/<tipo>_<bando>.png` (72×120, misma caja para todos
para que apoyen igual; la araña, 100×120, y la rosa de los vientos, 76×120,
son más anchas y tienen la caja ensanchada por igual a los dos lados) y
`assets/arte/tablero/`. Los reyes de clase están en
`assets/arte/piezas/reyes/<id>_<bando>.png`, más altos que el resto (en el
tablero se encogen lo justo para caber en su casilla); el estándar usa
`rey_<bando>.png`. `TableroVista.textura_de(pieza, id_rey)`
elige el dibujo.

Fuente: `assets/fuentes/rogchess_jersey.ttf` ("RogChess Jersey"), la única
del juego; va en `gui/theme/custom_font`. Es Jersey 10 (The Soft Type
Project, licencia SIL OFL 1.1 en `assets/fuentes/OFL.txt`) con el
`unitsPerEm` cambiado de 1400 a 890, para que se lea a los tamaños del
juego, y la familia renombrada; los contornos son los originales
(`assets/fuentes/LEEME.md`). Se importa **sin antialiasing**, para que se
vea nítida como el pixel art. En la web no hay fuentes del sistema que la
suplan: un símbolo que no tenga (la flecha →, por ejemplo) sale como un
cuadrado; lo vigila `prueba_la_fuente_tiene_todos_los_simbolos`.

### Menús

| Fichero | Qué hace |
|---|---|
| `src/ui/ui.gd` | `Ui` (estático): las piezas de interfaz que montan en código todas las pantallas (`texto`, `boton`, `icono`, `hueco`, `fondo` (la madera de pantalla entera), `medallas`, `marco_dorado` (lo elegido), `piedra` (viste un botón de placa de piedra: menú, opciones y guías), `caja` (un dibujo en nueve trozos) y `marco` (el panel con marco dorado)), los colores del juego (`ORO`, `CREMA`, `APAGADO`) y el arte de la interfaz (`TEX_BOTON`, `TEX_PIEDRA`, `TEX_MARCO`, `TEX_FONDO`...) |
| `src/ui/barra_volumen.gd` | `BarraVolumen`: surco oscuro que se llena de oro con el tanto por ciento dentro; se pulsa o se arrastra, de 5 en 5 (`poner()`, señal `cambiado`) |
| `src/ui/arte.gd` | `Arte` (estático): dónde está el dibujo de cada carta (`carta`), gambit (`gambit`, y `gambit_hueco`, su emblema a la medida del hueco de la mesa) y rareza (`fondo_rareza`, `marco_rareza`). Ojo: una textura cargada dentro de `_draw` y no guardada en ninguna variable se libera y se dibuja en blanco; guárdala en el nodo |
| `src/ui/cara_carta.gd` | `CaraCarta`: la cara de una carta compuesta en el juego sobre su ilustración (no hay un PNG por carta e idioma). Comunes, raras y épicas con marco escalonado del color de su rareza y la ilustración en su ventana; legendarias con bisel dorado e ilustración a sangre. Se dibuja en medidas de 384×576 escaladas a `escala` (0.625 en la carta grande); el texto se compone a la escala de la carta grande y baja de tamaño hasta caber. Las miniaturas usan la misma composición |
| `src/ui/tecla.gd` | `Tecla`: la tecla de un atajo dibujada (marfil con sombra; ESPACIO ancha con su símbolo), que cambia sola con `Ajustes.teclas_cambiadas`. `Tecla.en(boton, atajo, sitio)`: `DENTRO` (a la derecha, corriendo el texto sin que el botón crezca), `ESQUINA` (los huecos), `IZQUIERDA` (fuera, junto a lo que se ve del botón) o `LIBRE` (en un contenedor) |
| `src/ui/casilla_rareza.gd` | `CasillaRareza`: 64×70 (la colección), fondo de la rareza, encima una pieza (`"pieza"`) o la ilustración de una carta (`"lamina"`) y encima el marco de metal. Sin rareza es un hueco vacío; `apagada` para lo bloqueado. `CasillaRareza.boton(nombre)` la mete en un botón sin dibujo (nodo `Casilla`) que se aclara al pasar el ratón |
| `src/menus/boton_coleccion.gd` | `BotonColeccion`: el libro abre la colección encima de la Encrucijada. Recibe la run y el permiso para editarla, y restaura la pausa anterior al cerrar |
| `src/menus/menu_principal.gd` | `MenuPrincipal`: el salón animado (`FONDOS`) y el logo, que entra en dos mitades y se junta (debajo aparece CHESS). Portada con botones de piedra: JUGAR, COLECCIÓN, OPCIONES y SALIR (no sale en la web); CRÉDITOS (`PanelCreditos`, con la misma placa de piedra) en la esquina y las medallas arriba. JUGAR (`abrir_jugar`) aparta el logo y abre el submenú: TUTORIAL (el primero, con "¿PRIMERA VEZ? EMPIEZA POR EL TUTORIAL", hasta que lo hagas), CONTINUAR RUN (con una run a medias) o NUEVA RUN, TIENDA DE MEDALLAS (la Encrucijada abierta en la tienda: `Encrucijada.abrir_en_tienda`), PARTIDA LIBRE y VOLVER (`atras`, también con Esc). Carga el progreso la primera vez |
| `src/menus/coleccion.gd` | `Coleccion`: reyes, piezas, cartas y gambits por pestañas, con el detalle a la derecha. Desde el menú muestra el catálogo con los desbloqueos permanentes de `Progreso.tiene`. Una carta descubierta en otra run sigue con candado hasta comprarla. En una run el equipo actual se muestra desbloqueado y los objetos por conseguir conservan el candado. El arconte y las cuatro variantes del caballo quedan fuera de esa vista. En la Encrucijada entre combates y al preparar un combate se pueden cambiar el rey, favoritas, mazo (20: 8/6/4/2) y gambits equipados. Si dejas al Soberano, se conservan equipados los dos primeros gambits y el tercero queda en la colección. Si hay un combate a medias, se puede consultar desde la Encrucijada |
| `src/menus/celda_coleccion.gd` | `CeldaColeccion`: una casilla de la colección, con el soporte de cada tipo (placa de madera el rey, `CasillaRareza` la pieza, `CaraCarta` a escala reducida la carta, marco con su moneda el gambit), apagada y con `Candado` si está bloqueada y con una banda burdeos (`Permanente`) si es tuya para siempre. `marcar()` le pone la señal de elegida: `Corona`, `Estrella` o `Visto` |
| `src/menus/ficha_coleccion.gd` | `FichaColeccion`: la ficha de la derecha: nombre, rareza, tablero de movimientos (`FichaCombate.Rejilla`) y texto en el pergamino; de un gambit, su ejemplo en marcha (`DemoGambit`); de una carta, su cara entera (nodo `Cara`). Las cartas del mazo llevan un visto y las miniaturas con sinergia activa brillan alrededor del marco. Al pulsar una carta, la ficha grande queda fijada aunque cambie el mazo o el ratón pase por otra. En la ficha se puede comparar la carta base con la mejora activa o previsualizar la de otro rey. Abajo, `Estado` |
| `src/menus/arte_coleccion.gd` | `ArteColeccion`: los dibujos y colores de la colección y cómo se montan (placa, pergamino, cinta de rareza, rótulos) |
| `src/menus/tutorial.gd` | `Tutorial` (`tutorial.tscn`): 6 lecciones (`LECCIONES`: rey, comprar, desplegar, infantería, capturar y mate) sobre `combate.tscn` en `modo_tutorial`: reyes estándar, sin gambits ni desplegables, el rival pasa el turno (`rival_pasivo`) y la tienda ofrece solo `piezas_tienda`; en la de comprar se da `ORO_EXTRA`. La lección va en una placa encima de la ficha, dentro del HUD y por debajo de los sobres y las cartas en grande (`TutorialCapa`). `montaje(leccion)` y `cumplida(leccion, combate)` son estáticas, para probarlas sin pantalla; `_process` mira si se ha cumplido, saca "¡BIEN!" y pasa a la siguiente. Al cerrar las lecciones, práctica de 6×6 con dos torres y el rey rival como única oposición. Tras ganar, elige Candidum o Nigrum y prueba su efecto contra el rey estándar con IA fácil. El primer recorrido guarda la etapa y reserva el gambit para la siguiente run. El combate final de iniciación queda fuera del marcador de la run |
| `src/menus/guia.gd` | `Guia` (CanvasLayer 20): el cartel que explica una pantalla la primera vez que la ves (`GUIAS`: Encrucijada, premio, tienda de medallas, combate de la run y colección). Va en una placa de madera con marco fino (`ArteCombate.placa_madera`, que sigue al tamaño del texto) y se cierra con ENTENDIDO (placa de piedra) o Esc. `Guia.mostrar(padre, id)` devuelve null si ya se vio; las vistas van a `Progreso.guias_vistas`. `Guia.activas = false` en las pruebas: lo pone `correr_pruebas.gd` y las pruebas de guías lo encienden |
| `src/menus/capa_menu.gd` | `CapaMenu`: lo común de opciones, pausa y créditos, como en la build: velo oscuro sobre lo que haya debajo, `titulo` en oro con su `Nota` debajo y filas de `etiqueta` a la izquierda y valor a la derecha (`hueco_valor`): una `placa` de piedra que se pulsa o una `barra` (`BarraVolumen`). Esc o VOLVER la cierran (`cerrar()`, señal `cerrado`); `PROCESS_MODE_ALWAYS` para que funcione en pausa |
| `src/menus/panel_opciones.gd` | `PanelOpciones` (`CapaMenu`): OPCIONES desde el menú y PAUSA en el combate (`PanelOpciones.new(true, nota)`, `en_pausa`). Filas: IDIOMA (la placa abre `PanelIdiomas`), PANTALLA COMPLETA y TEMBLOR DE PANTALLA (la placa dice si está activado y al pulsarla cambia), MÚSICA y EFECTOS (barras), GUÍAS (VOLVER A VERLAS) y CONTROLES (VER Y CAMBIAR abre `PanelControles` y esconde lo de debajo). Abajo, en el menú, BORRAR PROGRESO con dos pulsaciones (`Progreso.borrar()`) y VOLVER; en la pausa, SALIR AL MENÚ (señal `salir`) y SEGUIR. Usa `/root/Ajustes` si existe. Ojo: con `--script` los autoloads sí se cargan (Godot 4.5); `correr_pruebas.gd` hace que Ajustes guarde en `user://pruebas_ajustes.cfg` y lo borra al acabar, así las pruebas no tocan los ajustes del jugador |
| `src/menus/panel_controles.gd` | `PanelControles` (`CapaMenu`): los atajos del combate en dos columnas, con la placa de su tecla; pulsarla espera la nueva (`esperando`, `pulsar_tecla`; Esc cancela). Debajo, Esc y el clic derecho, que no se cambian; RESTAURAR CONTROLES y VOLVER. Si un texto no cabe (otro idioma), baja de tamaño |
| `src/menus/panel_creditos.gd` | `PanelCreditos` (`CapaMenu`): CRÉDITOS, por secciones (`SECCIONES`: fuente, música, sonidos, motor y autoría de VFIan); los nombres propios no se traducen |

En el combate, Esc o el engranaje pausan (`CombateEscena.pausar()`:
`get_tree().paused` y la capa `Pausa` con las opciones en modo pausa). Con
el juego en pausa la escena no recibe teclas: el Esc que la quita lo recoge
el panel (`PROCESS_MODE_ALWAYS`). El rival espera con
un `Timer` hijo de la escena (`_esperar`), así que la pausa también le
para. Si sales mientras piensa, `_exit_tree` acaba a mano sus esperas: una
espera colgada guardaría el combate en memoria para siempre. Salir de un
combate de la run lo deja a medias: sigue al volver. En la Encrucijada,
Esc cierra la tienda o vuelve al menú; en la Colección preparando un
combate, Esc no hace nada (el rival ya está elegido).

### Sonido

- Se pide por el nombre de lo que pasa: `Sonido.efecto("mover")`,
  `Sonido.efecto("desplegar", "rara")`. Los ficheros están en
  `assets/audio/sfx/` con ese nombre, en OGG mono: `mover_1.ogg` y
  `mover_2.ogg` = uno al azar; `desplegar_rara.ogg` = variante (si falta,
  suena `desplegar`). Pedir uno que no existe no suena y no falla. De dónde
  sale cada uno, con autor, licencia y enlace: `assets/audio/CREDITOS.md`.
- `Sonido` apunta lo pedido en `Sonido.pedidos`: las pruebas miran eso
  (`tests/unit/prueba_sonido.gd`, que también comprueba que existen todos
  los que se usan; si añades uno, añádelo a `USADOS`).
- El autoload `Audio` monta el índice con `ResourceLoader.list_directory`
  (funciona también exportado), crea los buses `Musica` y `Efectos` y toca en
  12 voces con el tono un poco al azar. En headless no suena: el servidor de
  audio no mezcla y los sonidos se quedarían cargados al cerrar.
- Dónde se piden: `CombateEscena._conectar_sonidos()` y `_al_jugar` (mover,
  capturar, jaque dado o recibido, desplegar por rareza, coronar, carta por
  rareza, sobre, tormenta y meteorito), `PanelTienda` (comprar por rareza,
  sobre y cambiar), vender (monedas), avisos (error), `Ui.boton` (todo botón,
  según `Ui.sonido_de_boton`: VOLVER y MENÚ a puerta, las pestañas a tick),
  la Encrucijada (premio y desbloquear), jefe vencido, `Guia`, los objetos de
  los jefes y la pasiva del rey (galope y latigazo).
- Volumen: `Ajustes.volumen_efectos` y `volumen_musica` (de 0 a 1, en
  `ajustes.cfg`); en Opciones, los deslizadores MÚSICA y EFECTOS.
- Música: `Sonido.musica("menu")`, una pista por pantalla (menu, encrucijada,
  encrucijada_jefe cuando toca el jefe, coleccion, tienda, combate, jefe,
  tormenta cuando avisa la tormenta, y victoria). Los ficheros están en
  `assets/audio/musica/` (`combate_1` a `_3` = trozos que se van alternando).
  `Audio` cruza dos reproductores (`CRUCE`, 2 s) antes de que acabe cada
  trozo, así no queda hueco al dar la vuelta; pedir la que ya suena no corta.
  `Sonido.cortinilla("victoria", "victoria")` corta la música, toca
  `assets/audio/cortinillas/victoria.ogg` y luego pasa a la pista. Derrota y
  tablas: `cortinilla("derrota")` y luego silencio. Las pruebas miran
  `Sonido.musica_actual` y `Sonido.cortinilla_ultima`.

### Efectos visuales

`TableroVista` tiene una capa de efectos (`capa_fx`, encima de todo) y le pide
a `Fx`: rebote al aterrizar (mover, desplegar y coronar); chispas al capturar (del
color del que cae, y rojas) con un temblor pequeño; una onda del color de la
rareza al desplegar (y chispas si es épica o legendaria); onda, chispas y
destello dorados al coronar; onda roja y temblor en jaque; destello morado
por casilla y temblor fuerte cuando cae un anillo de la tormenta; explosión
naranja con el meteorito; onda azul donde cae una habilidad; y chispas
doradas al ganar (`celebrar()`). Nada espera a los efectos. `Fx.temblores`
apaga los temblores (Opciones: TEMBLOR DE PANTALLA, `Ajustes.temblor`).
Ojo con los nombres: dos hijos con el mismo nombre se renombran solos
(`@Caja@12`), así que las pruebas los cuentan por tipo (`Fx.Onda`, `Fx.Caja`,
`CPUParticles2D`).

### Pulido

- Para cambiar de pantalla, siempre `Ui.ir_a(self, RUTA)`, nunca
  `change_scene_to_file`: pasa por el fundido del autoload `Transicion` (en
  headless cambia de golpe) y quita la pausa.
- El aspecto de los botones y los paneles sale de `Ui.tema()`, que
  `Transicion` mezcla en el tema por defecto (puesto en la ventana no
  llegaría a lo que cuelga de una CanvasLayer, como el combate): botones de madera con filo dorado que se
  iluminan al pasar el ratón, paneles con marco dorado y los interruptores
  sin caja. Las pantallas llevan detrás `Ui.fondo()`. Los `Ui.boton` además
  suenan al pasar por encima (`encima`).
- CRÉDITOS (`src/menus/panel_creditos.gd`): si entra arte, música o sonido de
  otro autor, añádelo a `PanelCreditos.SECCIONES` y a
  `assets/audio/CREDITOS.md`.
- ABANDONAR RUN pide dos pulsaciones, como BORRAR PROGRESO.
- Comprobado con 60 partidas IA contra IA (reyes, gambits y dificultad al
  azar): todas acaban y sin un solo error.

### Idioma

- En el primer inicio, `PanelIdiomas` pide elegir idioma con bandera y nombre
  nativo. `Ajustes` recuerda la elección aunque se borre la run. El castellano
  es el idioma de respaldo. Opciones y Pausa abren el mismo selector.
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
- `Debug` gestiona las opciones de depuración. El Inspector de `MenuPrincipal` permite ganar al instante, desbloquear todo y añadir oro inicial. Solo funcionan desde el editor y usan `user://progreso_desarrollo.save`.
- Un asset, una versión. Lo viejo se borra (git lo guarda). Los originales
  grandes y el audio en bruto viven fuera del repo.
- Arte al tamaño al que se ve: como mucho 2× su tamaño en pantalla.
- Builds fuera del repo (`../rogchess-builds/`).

## Pruebas

```bash
godot --headless --path . --script tests/correr_pruebas.gd
godot --headless --path . --script tests/correr_pruebas.gd -- 2/6   # solo la segunda de seis partes
```

Las partes se pueden lanzar a la vez si cada proceso tiene su carpeta de
usuario (`APPDATA` en Windows): comparten el guardado de pruebas.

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
especiales), 6b (habilidades de las piezas), 6c (los 15 reyes), 6d1
(cartas, primera tanda: 40 de 92), 6d2 (segunda tanda: 69 de 92, efectos
que duran y la IA con cartas), 6d3 (las 92, con tótem, fuente y cartas de
dos casillas) y 6e (los 20 gambits) hechas: la fase 6 está completa. 7a (la
run: Encrucijada con 3 rivales, jefes que desbloquean su rey, perder acaba la
run), 7b (tu equipo de la run y los premios: draft, directo y cofre), 7c
(las medallas y su tienda) y 7d (el guardado) hechas: la fase 7 está
completa. 8a (menú principal, opciones y pausa), 8b (la colección) y 8c (el
tutorial y las guías) hechas: la fase 8 está completa. 9a (los efectos de
sonido y el volumen), 9b (la música), 9c (los efectos visuales) y 9d (el
pulido) hechas: la fase 9 está completa. 10a (el tema de la interfaz y el
menú principal con su arte), 10b (el combate con su arte) y 10c (cartas,
gambits y marcos de rareza con su arte), 10d (la run con las pantallas de
la build y las favoritas), 10e (opciones, pausa, guías y créditos con el
mismo arte), 10f (tamaños y formas de tablero y los terrenos sencillos) y
10g (volcán, hielo, santuario y niebla) y 10h (los atajos de teclado del
combate) hechas, 10i (los eventos de la tienda y el Mercado Negro), 10m (las
misiones), 10n (las cartas en la mesa) y 10j (los jefes con su sala).
Siguiente: 10k y 10l (los efectos propios y lo que queda por revisar).
El plan por fases está en `docs/PLAN.md`.
