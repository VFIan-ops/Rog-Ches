# Arte

Cada dibujo entra **reducido al tamaño al que se ve** en la pantalla del
juego (1152×640), nunca a tamaño original: la build web tiene que cargar
rápido.

## Cómo se prepara

- Recortado a lo que se ve (sin margen transparente) y escalado con
  Lanczos al tamaño de pantalla.
- Con transparencia: PNG optimizado, importado sin pérdida.
- Fondos de pantalla entera: WebP con calidad 90 e importados con pérdida
  (`compress/mode=1`, `lossy_quality=0.9` en su `.import`); sin pérdida
  ocuparían cuatro veces más en la build.
- Nombres en minúscula, con guiones bajos y sin tildes (la web distingue
  mayúsculas).

## Carpetas

| Carpeta | Qué hay |
|---|---|
| `interfaz/` | lo común: `boton_madera` (y `_pulsado`), `marco_dorado` (paneles), `fondo_pantalla` (madera y burdeos, detrás de las pantallas), `medalla` e `icono` (el del juego) |
| `interfaz/menu/` | el menú principal: el salón (`fondo_01` a `fondo_10`, los fotogramas de su animación), el logo en tres partes (`logo_caballo`, `logo_rog`, `logo_chess`) y los botones de piedra |
| `combate/` | la pantalla de combate: `mesa` (el fondo), `marco_tablero` (se dibuja en 25 trozos, ver `MarcoTablero`), `placa` (placa oscura con doble filo: barra, PASAR TURNO, pestaña del inventario), `madera` y `marco_fino` (ficha y cajón), las ranuras de gambits (`ranura_tuya`, `ranura_rival`), la vitrina de la tienda (`vitrina`, `cristal` por encima, `cojin_<rareza>`, `reroll_1` a `_4`, `bolsa`) y los iconos (`moneda`, `moneda_chica`, `engranaje`, `icono_pieza`, `icono_carta`) |
| `cartas/` | la ilustración de cada carta, con el id de la carta de nombre: 194×166 (la ventana de la cara) y 215×335 las legendarias (a sangre). WebP con pérdida; el marco y los textos los dibuja `CaraCarta` |
| `gambits/` | la moneda de cada gambit, con el id del gambit de nombre (45×56) |
| `piezas/` | las piezas (72×120) y los reyes de clase (`reyes/`) |
| `rareza/` | la casilla de cada rareza (ver `CasillaRareza`): `fondo_<rareza>` (54×60, lo de detrás) y `marco_<rareza>` (64×70, el marco de metal, hueco por dentro) |
| `sobres/` | un dibujo por sobre, con el id del sobre de nombre (58 de alto) |
| `tablero/` | las casillas |
