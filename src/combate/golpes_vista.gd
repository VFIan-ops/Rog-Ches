class_name GolpesVista
extends Node

# =========================================================
#  LOS GOLPES SIN MOVERSE (dentro de TableroVista): lo que se ve cuando una
#  pieza mata desde su casilla.
#     golpe (caballo guerrero, rey guerrero)   coge impulso, embiste y el
#                                              tajo cruza a la victima
#     ejecutar (asesino)                       lo mismo, rapido y con doble
#                                              corte
#     disparo   el caballo arquero tensa el arco y el Vidente carga su orbe
#  La victima no cae hasta el contacto (TableroVista.retrasar_captura). Al
#  comer moviendose, el guerrero, el verdugo y el asesino tambien dejan su
#  tajo al llegar.
# =========================================================

const TENSAR := 0.14
const Orbe := preload("res://src/combate/fx_orbe_vidente.gd")

var vista: TableroVista


func montar(c: Combate) -> void:
	c.accion_por_hacer.connect(_al_preparar)
	c.jugada_hecha.connect(_al_comer)


func _tajo_de(p: Pieza) -> int:
	if p == null:
		return -1
	if p.tipo == "caballo_guerrero":
		return FxTajo.Tipo.GUERRERO
	if p.tipo == "asesino":
		return FxTajo.Tipo.ASESINO
	if p.es_rey() and vista.combate.tablero.movimiento_rey(p.bando) == "guerrero":
		return FxTajo.Tipo.VERDUGO
	return -1


func _centro(c: Vector2i) -> Vector2:
	return vista.origen(c) + Vector2.ONE * TableroVista.LADO / 2.0


# Antes de que la accion cambie el tablero: aun estan las dos piezas.
func _al_preparar(desde: Vector2i, objetivo: Vector2i, tipo: String) -> void:
	var s: Sprite2D = vista.sprite_en(desde)
	if s == null or vista.oculta(desde):
		return
	match tipo:
		Reyes.DISPARO:
			if vista.combate.tablero.pieza_en(desde).es_rey():
				var orbe := Orbe.new()
				vista.capa_fx.add_child(orbe)
				orbe.lanzar(_centro(desde), _centro(objetivo))
				vista.retrasar_captura(objetivo, Orbe.CONTACTO)
				return
			var vuelo: float = clampf(_centro(desde).distance_to(_centro(objetivo)) / TableroVista.LADO * 0.095, 0.18, 0.28)
			vista.retrasar_captura(objetivo, TENSAR + vuelo)
			_disparar(s, desde, objetivo, vuelo)
		Reyes.GOLPE, Habilidades.EJECUTAR:
			var p: Pieza = vista.combate.tablero.pieza_en(desde)
			var clase: int = FxTajo.Tipo.ASESINO if tipo == Habilidades.EJECUTAR else _tajo_de(p)
			if clase == FxTajo.Tipo.VERDUGO:
				var hacha := TableroVista.Hacha.new()
				vista.capa_fx.add_child(hacha)
				vista.retrasar_captura(objetivo, TableroVista.Hacha.CONTACTO)
				hacha.lanzar(_centro(desde), _centro(objetivo))
				return
			if clase < 0:
				clase = FxTajo.Tipo.GUERRERO
			_embestir(s, desde, objetivo, clase)


# Coge impulso, embiste hasta tocarla, golpea y vuelve a su sitio.
func _embestir(s: Sprite2D, desde: Vector2i, objetivo: Vector2i, clase: int) -> void:
	var lado: float = TableroVista.LADO
	var dir: Vector2 = (_centro(objetivo) - _centro(desde)).normalized()
	var carga: float = 0.1
	var salida: float = 0.075
	var pausa: float = 0.025
	var regreso: float = 0.15
	var atras: Vector2 = (-dir * 0.14 + Vector2.UP * 0.07) * lado
	var toque: Vector2 = (dir * 0.34 + Vector2.UP * 0.06) * lado
	match clase:
		FxTajo.Tipo.VERDUGO:
			carga = 0.15
			salida = 0.08
			pausa = 0.035
			regreso = 0.19
			atras = (-dir * 0.12 + Vector2.UP * 0.13) * lado
			toque = (dir * 0.25 + Vector2.DOWN * 0.05) * lado
		FxTajo.Tipo.ASESINO:
			carga = 0.052
			salida = 0.052
			pausa = 0.01
			regreso = 0.11
			atras = -dir * lado * 0.07
			toque = (dir * 0.45 + Vector2.UP * 0.055) * lado
	vista.retrasar_captura(objetivo, carga + salida)
	var casa: Vector2 = s.position
	var tw := s.create_tween()
	tw.tween_property(s, "position", casa + atras, carga).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "position", casa + toque, salida).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Sonido.efecto("capturar")
		FxTajo.crear(vista.capa_fx, clase, _centro(desde), _centro(objetivo), true)
		if clase == FxTajo.Tipo.VERDUGO:
			Fx.temblor(vista, 2.5, 0.10))
	tw.tween_interval(pausa)
	tw.tween_property(s, "position", casa, regreso).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# Tensa (el arquero retrocede un poco), suelta y la flecha vuela.
func _disparar(s: Sprite2D, desde: Vector2i, objetivo: Vector2i, vuelo: float) -> void:
	var lado: float = TableroVista.LADO
	var dir: Vector2 = (_centro(objetivo) - _centro(desde)).normalized()
	var flecha := FxFlecha.crear(vista.capa_fx, _centro(desde), _centro(objetivo), vista.combate.tablero.pieza_en(desde).bando)
	var casa: Vector2 = s.position
	var atras: Vector2 = (-dir * 0.11 + Vector2.UP * 0.035) * lado
	var tw := s.create_tween()
	tw.tween_method(func(v: float) -> void:
		s.position = casa + atras * v
		flecha.tensar(v), 0.0, 1.0, TENSAR).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(v: float) -> void:
		flecha.volar(v)
		s.position = casa + atras * (1.0 - smoothstep(0.0, 0.46, v)) - dir * sin(PI * v) * lado * 0.032, 0.0, 1.0, vuelo)
	tw.tween_callback(func() -> void:
		s.position = casa
		Sonido.efecto("capturar")
		flecha.impactar(true))


# Comer moviendose: el tajo del guerrero, el verdugo o el asesino al llegar.
func _al_comer(desde: Vector2i, hasta: Vector2i, capturada: Pieza) -> void:
	if capturada == null or vista.oculta(hasta):
		return
	var clase: int = _tajo_de(vista.combate.tablero.pieza_en(hasta))
	if clase < 0:
		return
	var tw := vista.create_tween()
	tw.tween_interval(TableroVista.DURACION_JUGADA * 0.8)
	tw.tween_callback(func() -> void: FxTajo.crear(vista.capa_fx, clase, _centro(desde), _centro(hasta)))
