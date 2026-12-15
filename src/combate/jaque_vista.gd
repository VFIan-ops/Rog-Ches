class_name JaqueVista
extends Node2D

# =========================================================
#  EL REY EN JAQUE (dentro de TableroVista, encima de las piezas): mientras
#  dura, su casilla lleva un marco rojo con esquinas de oro que palpita, y a
#  su lado una placa de madera oscura con un triangulo de aviso: JAQUE en tu
#  rey, JAQUE RIVAL en el suyo. La placa late como un corazon (dos golpes y
#  pausa) y se pone arriba, abajo o a un lado: donde quepa en el tablero y
#  tape menos piezas. El centro de la casilla queda limpio.
# =========================================================

const ROJO := Color("ed5a40")
const ORO := Color("efbf58")
const MARFIL := Color("fff0b2")
const MADERA := Color("35140e")
const LETRA := 10
const LATIDO := 1.1

var vista: TableroVista
var _t: float = 0.0


func _process(delta: float) -> void:
	if vista == null or vista.combate == null:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	if vista == null or vista.combate == null or vista.combate.acabado:
		return
	var t: TableroEstado = vista.combate.tablero
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		var rey: Vector2i = t.rey_de(b)
		if rey == TableroVista.SIN_CASILLA or vista.oculta(rey) or not Movimientos.en_jaque(t, b):
			continue
		var celda := Rect2(vista.origen(rey), Vector2.ONE * TableroVista.LADO)
		_marco(celda)
		_placa(celda, tr("JAQUE") if b in vista.bandos_humanos else tr("JAQUE RIVAL"))


func _pulso() -> float:
	return 0.5 + 0.5 * sin(_t * TAU / LATIDO)


func _marco(celda: Rect2) -> void:
	var pulso: float = _pulso()
	var borde: Rect2 = celda.grow(-3.0)
	draw_rect(borde, Color("37170e"), false, 4.0)
	draw_rect(borde, Color(ROJO, 0.72 + pulso * 0.26), false, 2.0)
	var largo: float = TableroVista.LADO * 0.16
	for sx: int in [-1, 1]:
		for sy: int in [-1, 1]:
			var punta: Vector2 = celda.get_center() + Vector2(sx, sy) * (TableroVista.LADO * 0.5 - 4.0)
			draw_line(punta, punta + Vector2(-sx * largo, 0), Color(ORO, 0.7 + pulso * 0.3), 2.0)
			draw_line(punta, punta + Vector2(0, -sy * largo), Color(ORO, 0.7 + pulso * 0.3), 2.0)


func _placa(celda: Rect2, texto: String) -> void:
	var fuente: Font = TableroVista.FUENTE
	var medida: Vector2 = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA)
	var caja := Rect2(Vector2.ZERO, Vector2(medida.x + 26.0, medida.y + 8.0))
	caja.position = _sitio(celda, caja.size)
	var pulso: float = _pulso()
	var f: float = fmod(_t, LATIDO)
	var golpe: float = maxf(0.0, 1.0 - absf(f - 0.12) / 0.12) + 0.6 * maxf(0.0, 1.0 - absf(f - 0.38) / 0.12)
	var escala: float = 1.0 + 0.10 * golpe
	var medio: Vector2 = caja.get_center()
	draw_set_transform(medio - medio * escala, 0.0, Vector2.ONE * escala)
	var a: Vector2 = caja.position
	var z: Vector2 = caja.end
	var puntos := PackedVector2Array([Vector2(a.x + 4, a.y), Vector2(z.x - 4, a.y), Vector2(z.x, a.y + 4),
		Vector2(z.x, z.y - 4), Vector2(z.x - 4, z.y), Vector2(a.x + 4, z.y), Vector2(a.x, z.y - 4), Vector2(a.x, a.y + 4)])
	draw_colored_polygon(puntos, MADERA)
	puntos.append(puntos[0])
	draw_polyline(puntos, Color("1b1009"), 4.0)
	draw_polyline(puntos, Color(ORO, 0.82 + pulso * 0.16), 1.0)
	draw_line(a + Vector2(5, 2), Vector2(z.x - 5, a.y + 2), Color(ROJO, 0.65 + pulso * 0.25), 1.0)
	var icono: Vector2 = a + Vector2(11, caja.size.y * 0.5)
	draw_colored_polygon(PackedVector2Array([icono + Vector2(0, -6), icono + Vector2(6, 5), icono + Vector2(-6, 5)]), ORO)
	draw_rect(Rect2(icono + Vector2(-1, -3), Vector2(2, 4)), Color("4a1b10"))
	draw_rect(Rect2(icono + Vector2(-1, 3), Vector2(2, 1)), Color("4a1b10"))
	var base := Vector2(a.x + 19.0, a.y + (caja.size.y - medida.y) * 0.5 + fuente.get_ascent(LETRA))
	var tinta: Color = MARFIL.lerp(Color(1, 0.92, 0.75), golpe)
	draw_string_outline(fuente, base.round(), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, 4, Color("34190e"))
	draw_string(fuente, base.round(), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, tinta)
	draw_set_transform(Vector2.ZERO)


# Arriba, abajo, a la derecha o a la izquierda del rey: la primera que cabe
# en el tablero tapando menos piezas.
func _sitio(celda: Rect2, tam: Vector2) -> Vector2:
	var c: Vector2 = celda.get_center()
	var opciones: Array[Rect2] = [
		Rect2(Vector2(c.x - tam.x * 0.5, celda.position.y - tam.y - 4), tam),
		Rect2(Vector2(c.x - tam.x * 0.5, celda.end.y + 4), tam),
		Rect2(Vector2(celda.end.x + 4, c.y - tam.y * 0.5), tam),
		Rect2(Vector2(celda.position.x - tam.x - 4, c.y - tam.y * 0.5), tam),
	]
	var limites := Rect2(Vector2(3, 3), vista.tamano() - Vector2(6, 6))
	var t: TableroEstado = vista.combate.tablero
	var mejor: float = INF
	var elegida: Rect2 = opciones[0]
	for i: int in opciones.size():
		var r: Rect2 = opciones[i]
		if not limites.encloses(r):
			continue
		var peso: float = float(i) * 0.1
		for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
			for q: Vector2i in t.casillas_de(b):
				var cuerpo := Rect2(vista.origen(q) + Vector2.ONE * TableroVista.LADO * 0.1, Vector2.ONE * TableroVista.LADO * 0.8)
				if not vista.oculta(q) and r.intersects(cuerpo):
					peso += 1.0
		if peso < mejor:
			mejor = peso
			elegida = r
	return elegida.position.round()
