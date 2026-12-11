# Plan de migración

Plan completo y diagnóstico del proyecto viejo:
https://claude.ai/artifact/Apokw7cSkpX2VLiLmotSyd

0. Congelar lo actual: etiquetar `pensive-gates` como `v0.2-legado` y sacar la lista de assets en uso.
1. **Esqueleto** (este commit): carpetas, `.gitignore`, `Debug`, pruebas headless y CI.
2. Core de reglas: tablero, movimientos base, jaque/mate/ahogado, turnos, infantería, destrucción.
3. Datos: `PiezaDef`, `ReyDef`, `CartaDef`, `GambitDef`, `SobreDef` y script que genera los `.tres`.
4. Combate jugable: tablero, piezas, ratón; luego tienda e inventario en la misma pantalla.
5. IA rival sobre el core.
6. Reyes, piezas especiales, cartas y gambits, por tandas y con su prueba.
7. La run: Encrucijada, draft, recompensas, jefes, tienda de medallas, Progreso y guardado.
8. Menús, colección, tutorial y opciones.
9. Efectos, sonido y pulido.
10. Exportación y beta. Después, el 1 contra 1.
