class_name Fx
extends RefCounted

# =========================================================
#  EFECTOS VISUALES: piezas sueltas que se crean, hacen lo suyo y
#  se borran solas. Estatico: quien quiera un efecto lo pide con el nodo
#  donde ponerlo.
#
#      Fx.estallido(capa, pos, color)    chispas (captura, meteorito...)
#      Fx.anillo(capa, pos, color)       onda que se abre (despliegue, carta)
#      Fx.destello(capa, rect, color)    rectangulo que se apaga (casilla)
#      Fx.temblor(nodo, fuerza)          sacude un nodo y lo deja donde estaba
#      Fx.rebote(sprite)                 la pieza "aterriza" (se aplasta un poco)
#      Fx.parar_rebote(sprite)           lo corta y la deja en su tamano
#
#  Todo dura menos de un segundo y no bloquea nada: el juego no espera a los
#  efectos. Fx.temblores = false (Opciones) apaga los temblores.
# =========================================================

static var temblores: bool = true


# Chispas: cuadraditos que saltan y caen (CPUParticles2D de un disparo).
static func estallido(capa: Node, pos: Vector2, color: Color, cantidad: int = 16, fuerza: float = 140.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Estallido"
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = cantidad
	p.lifetime = 0.7
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = fuerza * 0.5
	p.initial_velocity_max = fuerza
	p.gravity = Vector2(0, 380)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	p.color = color
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 1))
	rampa.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = rampa
	capa.add_child(p)
	p.emitting = true
	_borrar_en(p, p.lifetime + 0.2)
	return p


# Una onda que se abre y se apaga.
static func anillo(capa: Node, pos: Vector2, color: Color, radio: float = 40.0, grosor: float = 4.0, segundos: float = 0.45) -> Node2D:
	var a := Onda.new()
	a.name = "Anillo"
	a.position = pos
	a.color = color
	a.grosor = grosor
	capa.add_child(a)
	var tw := a.create_tween().set_parallel()
	tw.tween_property(a, "radio", radio, segundos).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(a, "modulate:a", 0.0, segundos).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(a.queue_free)
	return a


# Un rectangulo de color que se apaga (casilla que se ilumina, flash).
static func destello(capa: Node, rect: Rect2, color: Color, segundos: float = 0.35) -> Node2D:
	var d := Caja.new()
	d.name = "Destello"
	d.position = rect.position
	d.tam = rect.size
	d.color = color
	capa.add_child(d)
	var tw := d.create_tween()
	tw.tween_property(d, "modulate:a", 0.0, segundos).set_ease(Tween.EASE_IN)
	tw.tween_callback(d.queue_free)
	return d


# Sacude el nodo unos pixeles y lo devuelve a su sitio. Si ya temblaba, se
# sigue desde su sitio de verdad (meta "pos_base"), no desde donde iba.
static func temblor(nodo: Node2D, fuerza: float = 6.0, segundos: float = 0.3) -> void:
	if not temblores or nodo == null:
		return
	if not nodo.has_meta("pos_base"):
		nodo.set_meta("pos_base", nodo.position)
	var base: Vector2 = nodo.get_meta("pos_base")
	if nodo.has_meta("tw_temblor"):
		var previo: Variant = nodo.get_meta("tw_temblor")
		if previo is Tween and (previo as Tween).is_valid():
			(previo as Tween).kill()
	var tw := nodo.create_tween()
	nodo.set_meta("tw_temblor", tw)
	var pasos: int = 6
	for i: int in pasos:
		var f: float = fuerza * (1.0 - float(i) / pasos)
		tw.tween_property(nodo, "position", base + Vector2(randf_range(-f, f), randf_range(-f, f)), segundos / pasos)
	tw.tween_property(nodo, "position", base, 0.04)
	tw.tween_callback(func() -> void:
		if is_instance_valid(nodo):
			nodo.remove_meta("pos_base"))


# La pieza aterriza: se aplasta un poco y vuelve. Otro rebote antes de que
# acabe empieza desde su tamano de verdad, no desde el aplastado.
static func rebote(s: Node2D, retraso: float = 0.0) -> void:
	if s == null:
		return
	parar_rebote(s)
	var normal: Vector2 = s.scale
	s.set_meta("escala_base", normal)
	var tw := s.create_tween()
	if retraso > 0.0:
		tw.tween_interval(retraso)
	tw.tween_property(s, "scale", Vector2(normal.x * 1.12, normal.y * 0.88), 0.06)
	tw.tween_property(s, "scale", normal, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(s):
			s.remove_meta("escala_base")
			s.remove_meta("rebote"))
	s.set_meta("rebote", tw)


# Corta el rebote que lleve 's' y lo deja en su tamano de verdad (antes de
# cambiarle el dibujo y la escala, por ejemplo).
static func parar_rebote(s: Node2D) -> void:
	if s.has_meta("rebote"):
		var tw: Tween = s.get_meta("rebote")
		if tw != null and tw.is_valid():
			tw.kill()
		s.remove_meta("rebote")
	if s.has_meta("escala_base"):
		s.scale = s.get_meta("escala_base")
		s.remove_meta("escala_base")


static func _borrar_en(n: Node, segundos: float) -> void:
	var tw := n.create_tween()
	tw.tween_interval(segundos)
	tw.tween_callback(n.queue_free)


# Lo que pintan el anillo y el destello.
class Onda extends Node2D:
	var color: Color = Color.WHITE
	var grosor: float = 4.0
	var radio: float = 4.0:
		set(v):
			radio = v
			queue_redraw()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radio, 0.0, TAU, 40, color, grosor, true)


class Caja extends Node2D:
	var color: Color = Color.WHITE
	var tam: Vector2 = Vector2(64, 64)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, tam), color)
