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
7. La run: Encrucijada, draft, recompensas, jefes, tienda de medallas, Progreso y guardado.
8. Menús, colección, tutorial y opciones.
9. Efectos, sonido y pulido.
10. Exportación y beta. Después, el 1 contra 1.
