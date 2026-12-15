# Arte

Cada dibujo entra **reducido al tamaño al que se ve** en la pantalla del
juego (1152×640), nunca a tamaño original: la build web tiene que cargar
rápido.

## Cómo se prepara

- Recortado a lo que se ve (sin margen transparente) y escalado con
  Lanczos al tamaño de pantalla.
- Con transparencia: PNG optimizado, importado sin pérdida.
- Las piezas (72×120) son la excepción: se dibujan escaladas (en el tablero,
  en la tienda y en el inventario a 0,37).
- Otra excepción: los dibujos con detalle que se ven pequeños (la
  bolsa de la tienda, los emblemas de los gambits, los iconos de moneda,
  pieza y carta y los de los efectos) entran a **3 veces** su tamaño en 1152×640 (o al del
  original, si es menor), con mipmaps en su `.import`, y se dibujan
  reducidos (`ArteCombate.DETALLE`, `ArteCombate.icono`). La pantalla suele
  verse a 2 o 3 veces 1152×640 y, a 1x, se emborronarían.
- Fondos de pantalla entera: WebP con calidad 90 e importados con pérdida
  (`compress/mode=1`, `lossy_quality=0.9` en su `.import`); sin pérdida
  ocuparían cuatro veces más en la build.
- Nombres en minúscula, con guiones bajos y sin tildes (la web distingue
  mayúsculas).

## Carpetas

| Carpeta | Qué hay |
|---|---|
| `interfaz/` | lo común: `boton_madera` (y `_pulsado`), `marco_dorado` (paneles), `fondo_pantalla` (madera y burdeos, detrás de las pantallas), `medalla` e `icono` (el del juego) |
| `interfaz/menu/` | el menú principal: el salón (`fondo_01` a `fondo_10`, los fotogramas de su animación), el logo en tres partes (`logo_caballo`, `logo_rog`, `logo_chess`) y los botones de piedra, que usan también las opciones, la pausa, los créditos y las guías (`Ui.piedra`) |
| `combate/` | la pantalla de combate: `mesa` (el fondo), `marco_tablero` (se dibuja en 25 trozos, ver `MarcoTablero`), `placa` (placa oscura con doble filo: barra, ficha, inventario y PASAR TURNO) y `pestana` (la misma a 95×26: las pestañas y VENDER del cajón), `ranura_inventario` (70×61, los huecos del cajón), `madera` y `marco_fino` (guías, tutorial y resumen de la run), los huecos de gambits (`ranura_tuya`, `ranura_rival`, 45×56, y en blanco, para teñirlos al dibujar, su `ranura_sombra` y su `ranura_halo`), la vitrina de la tienda (`vitrina`, `cristal` por encima, `cojin_<rareza>` y `cojin_mercado` (el mismo en terciopelo negro), `reroll_1` a `_4` de 30×30, `bolsa` de 49×60, a 3x), el cuadro de las misiones (`cuadro_misiones`, 750×416, se ve a la mitad) y su icono (`misiones`, 52×52), los medallones de los efectos (`efectos_tuyos`, `efectos_rival`, 52×52, se ven a 24) y los símbolos de su clase (`efecto_movimiento`, `_economia`, `_potenciador`, `_proteccion`, `_tablero`, 48×48, se ven a 16), los sorteos de cartas (`sorteo_dado`, seis caras de 112×112 en una lámina de 3×2, `sorteo_moneda`, dos caras, y `sorteo_tabla`) y los iconos (`moneda` de 36×36, que se ve a 16 en la barra y a 9 en los precios, `engranaje`, y a 3x `icono_pieza` de 29×48 e `icono_carta` de 32×42, del mismo peso a la vista) |
| `coleccion/` | el libro dorado del acceso (`icono_coleccion`), la colección (ver `ArteColeccion`): el `fondo` (1671×941, ya con el tapete, la ficha y el hueco de tu configuración) y, a 3x y con mipmaps, las placas (`placa`, `titulo`, `cinta`, `pergamino`), el `marco_gambit`, los iconos de las pestañas (`icono_rey`, `_pieza`, `_carta`, `_gambit`), el `candado`, la flecha de volver (`atras`) y las señales de elegido (`corona`, `marcado`). `fondo`, `titulo` y `pergamino` van con pérdida |
| `sinergias/` | el símbolo de la sinergia de cada rey, con su id (32×32) |
| `cartas/` | la ilustración de cada carta, con el id de la carta de nombre: 194×166 (la ventana de la cara) y 215×335 las legendarias (a sangre). WebP con pérdida; el marco y los textos los dibuja `CaraCarta` |
| `gambits/` | la moneda de cada gambit, con el id del gambit de nombre (158×192, con mipmaps: en la recompensa se ve a 96×120), y en `hueco/` su emblema para el hueco de la mesa (a 3x: 108 de alto, se ve a 36) |
| `jefes/` | lo de cada jefe, con el id de su rey: `escenarios/` (su sala, 1672×941, WebP con pérdida, detrás de su presentación), `objetos/` (lo que lleva en la mesa, 256×256 con mipmaps, se ve a 105; el del `avaro` es una lámina de 512×512 con el cuerpo del cofre, la tapa, el interior y la moneda) y `cantoneras/` (las esquinas del marco del tablero, 132×132, se ven a 44) |
| `piezas/` | las piezas (72×120) y los reyes de clase (`reyes/`) |
| `run/` | las pantallas de la run (ver `ArteRun`): los fondos `fondo_vitrina` (camino y tienda de medallas), `fondo_premio` (recompensa y resumen) y `fondo_salon` (equipo inicial), el `mapa` del camino, la `ficha_rival`, el `soporte` de cada premio, el `expositor` de cada oferta, la `maquina` (y `_tirada`, con la palanca abajo), la `caja_cerrada` y `_abierta` de las cartas, el `cofre` (tira de 8 fotogramas de 96×96) y los iconos `calavera` (amenaza) y `estrella` (favorita) |
| `rareza/` | la casilla de cada rareza (ver `CasillaRareza`): `fondo_<rareza>` (54×60, lo de detrás) y `marco_<rareza>` (64×70, el marco de metal, hueco por dentro) |
| `sobres/` | un dibujo por sobre, con el id del sobre de nombre, a 1000 de alto: se abren en grande (a 440) y en la vitrina se ven a 58, algo estrechados. Van con mipmaps y comprimidos con pérdida (`compress/mode=1`, calidad 0,9), que pesan una décima parte |
| `tablero/` | las casillas, las marcas de movimiento y captura, la losa de `hielo` de una casilla congelada (64×64) y su `deshielo` (tira de 8 fotogramas de 64×64), la niebla (`niebla_0` a `_15`, 128×128: una por combinación de lados que dan a lo que se ve) y el `teletransporte` (4×4 fotogramas de 212, a 3x, con mipmaps y con pérdida), la `explosion` (5×2 fotogramas de 384, a 3x y con mipmaps) y los efectos de los gambits (`gambit_*`): tiras de 4×2 fotogramas de 192 (`rayo`, `casco`, `espectro`, `corona`, `boca`), los `copos` (4×4 de 96), el `sello` (192×192), `meteoro` (5×2 de 128), `crater` (64×64), `toxicum` (5×3 de 64) y el emblema de `vindicta` (128×128) |
