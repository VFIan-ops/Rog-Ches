# Plan de desarrollo

1. ✅ **Esqueleto**: carpetas, `.gitignore`, `Debug`, pruebas headless y CI.
2. ✅ **Core de reglas**: tablero, movimientos base, jaque/mate/ahogado, turnos, infantería, destrucción.
3. ✅ **Datos**: `PiezaDef`, `ReyDef`, `CartaDef`, `GambitDef`, `SobreDef`, `Catalogo` y traducción inglesa.
4. ✅ **Combate jugable**:
    - ✅ **4a**: tablero, piezas, ratón, turno, tormenta y fin de partida en pantalla.
    - ✅ **4b**: tienda e inventario en la misma pantalla, desplegar alrededor del rey.
5. ✅ **IA rival** sobre el core.
6. ✅ **Reyes, piezas especiales, cartas y gambits**, por tandas y con su prueba:
    - ✅ **6a**: movimiento de todas las piezas especiales (y su sprite); la tienda ya las ofrece.
    - ✅ **6b**: habilidades de las piezas (veneno, congelar, empujar, crear peón, cadena del grillete, hilos, ejecutar, saltos del peón chino).
    - ✅ **6c**: los 15 reyes (movimiento, ataque y pasiva; se eligen arriba del tablero). Las 3 ranuras del Soberano y el gambit anulado del Vidente esperan a la 6e.
    - 6d: cartas, por tandas.
        - ✅ **6d1**: inventario de cartas, sobres en la tienda, carta en grande, usar con objetivo, 40 cartas.
        - ✅ **6d2**: 29 cartas más (efectos de varios turnos, tienda más barata, cementerio, turnos perdidos) y la IA comprando sobres y usando cartas.
        - ✅ **6d3**: las 23 que quedaban (cartas de dos casillas, tótem, fuente, bomba, mal de ojo, ruleta...). Ya funcionan las 92.
    - ✅ **6e**: los 20 gambits (2 huecos, 3 con el Soberano; el Vidente anula uno del rival), elegibles debajo del tablero.
7. ✅ La run, por tandas:
    - ✅ **7a**: la run en sí. Eliges rey, la Encrucijada ofrece 3 rivales (amenaza, dificultad, favoritas, gambits), 3 combates y el jefe (2 en los siguientes), vencer al jefe desbloquea su rey, perder acaba la run.
    - ✅ **7b**: recompensas al ganar (draft de cartas, piezas y gambits; directo; cofres) y el equipo de la run (piezas, mazo y gambits que llevas a cada combate).
    - ✅ **7c**: medallas y la tienda de medallas (lo permanente entre runs).
    - ✅ **7d**: guardado (progreso y run a medias) y continuar.
8. ✅ Menús, colección, tutorial y opciones, por tandas:
    - ✅ **8a**: menú principal (continuar, nueva run, tienda de medallas, partida libre, opciones, salir), opciones (idioma, pantalla completa, borrar progreso) y pausa en combate.
    - ✅ **8b**: la colección (todo lo del juego, con lo que tienes y lo que no).
    - ✅ **8c**: el tutorial (6 lecciones prácticas) y guías la primera vez que ves cada pantalla.
9. ✅ Efectos, sonido y pulido, por tandas:
    - ✅ **9a**: el sonido (efectos del combate, de la tienda, de los botones y de la run) y el volumen en opciones.
    - ✅ **9b**: la música (una por pantalla, la del jefe y la tormenta, victoria y derrota).
    - ✅ **9c**: efectos visuales (piezas que se deslizan, capturas, temblores, la tormenta).
    - ✅ **9d**: pulido general (fundidos entre pantallas, estilo de botones, créditos, confirmar abandonar).
10. Arte e interfaz, por tandas. La referencia es la build final del juego
    (14-12-2026): mismo aspecto y mismas pantallas. El arte se trae reducido al
    tamaño al que se ve (ver `assets/arte/LEEME.md`), nunca a tamaño original.
    - ✅ **10a**: la base. El tema de la interfaz (marcos de madera y oro, botones
      de madera), el fondo de madera de las pantallas y el menú
      principal con el salón animado, el logo que se junta y los botones de
      piedra (JUGAR abre el submenú de partida).
    - ✅ **10b**: el combate. Mesa de madera, tablero con marco y coordenadas, barra de
      arriba (turno, movimientos, oro), tienda en vitrina, ficha de lo que hay
      bajo el ratón, inventario en un cajón bajo el tablero y huecos de gambits.
    - ✅ **10c**: piezas, cartas, sobres y gambits con su arte y los marcos de cada
      rareza (tienda, inventario, carta en grande, colección).
    - ✅ **10d**: la run con las pantallas de la build: equipo inicial (la máquina
      y la caja de cartas), ELIGE TU CAMINO (mapa con los tres rivales y el
      jefe), recompensas, tienda de medallas y resumen al acabar. Antes de
      cada combate, la Colección con tu configuración: gambits y hasta 4
      piezas favoritas, que tu tienda ofrece más.
    - ✅ **10e**: opciones, pausa, guías y créditos con el mismo arte: velo
      oscuro, filas con placas de piedra y barras de volumen, como en la
      build; la pausa es la pantalla de opciones con SALIR AL MENÚ y SEGUIR;
      las guías, en una placa de madera.
    - ✅ **10f**: tamaños y formas de tablero (lado 6-10; cuadrado, octógono,
      estrecho y ancho) y los terrenos sencillos (llanura, plaza de oro,
      fortaleza, río, pantano y templo), como en la build. En la run cada
      rival trae su campo y se ve en su ficha (los primeros, llanura de
      8x8); en la partida libre se eligen en dos desplegables.
    - ✅ **10g**: los terrenos que faltan, como en la build: volcán (avisa y
      arde), hielo (resbala), santuario (portales que también cruzan las
      líneas) y niebla (cada bando ve alrededor de sus piezas; la IA también
      juega sin ver).
11. Exportación y beta: tamaño de la build web, carga, prueba en navegadores.
    Después, el 1 contra 1 (fuera de la build del concurso: no puede llevar
    servidor).
