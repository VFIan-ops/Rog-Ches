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
10. Exportación y beta. Después, el 1 contra 1.
