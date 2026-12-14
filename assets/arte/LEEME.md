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
| `piezas/` | las piezas (72×120) y los reyes de clase (`reyes/`) |
| `tablero/` | las casillas |
