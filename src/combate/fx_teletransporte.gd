class_name FxTeletransporte
extends RefCounted

# =========================================================
#  EL TELETRANSPORTE: un anillo de luz que se traga la pieza ("salida") o la
#  rehace ("llegada"), a los pies de su casilla. Lo usan los portales del
#  Santuario y Turbatio. Una tira de 4x4 fotogramas (assets/arte/tablero/
#  teletransporte, a 3x): los 8 primeros son la salida y los otros la
#  llegada; el ultimo va vacio para que no quede nada encendido.
# =========================================================

const ATLAS := preload("res://assets/arte/tablero/teletransporte.png")
const SALIDA := 0.20
const LLEGADA := 0.26
const TAMANO := 1.18          # lo que ocupa, en casillas

static var _fotogramas: SpriteFrames


static func fotogramas() -> SpriteFrames:
	if _fotogramas != null:
		return _fotogramas
	_fotogramas = SpriteFrames.new()
	_fotogramas.remove_animation("default")
	_fotogramas.add_animation("salida")
	_fotogramas.add_animation("llegada")
	var lado: Vector2 = ATLAS.get_size() / 4.0
	for i: int in 16:
		var tex: Texture2D = null
		if i < 15:
			var recorte := AtlasTexture.new()
			recorte.atlas = ATLAS
			recorte.region = Rect2(Vector2(i % 4, floori(i / 4.0)) * lado, lado)
			recorte.filter_clip = true
			tex = recorte
		_fotogramas.add_frame("salida" if i < 8 else "llegada", tex)
	_fotogramas.set_animation_speed("salida", 8.0 / SALIDA)
	_fotogramas.set_animation_speed("llegada", 8.0 / LLEGADA)
	_fotogramas.set_animation_loop("salida", false)
	_fotogramas.set_animation_loop("llegada", false)
	return _fotogramas


# 'centro' es el de la casilla; 'fase' salida o llegada.
static func crear(capa: Node2D, centro: Vector2, fase: String, retraso: float = 0.0) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.name = "Teletransporte"
	s.sprite_frames = fotogramas()
	s.animation = fase
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var lado: Vector2 = ATLAS.get_size() / 4.0
	s.scale = Vector2.ONE * TableroVista.LADO * TAMANO / lado.x
	# el anillo pisa el suelo de la pieza, no el centro de su silueta
	s.offset = Vector2(0, lado.y * (0.35 / TAMANO - 0.26))
	s.position = centro
	s.visible = retraso <= 0.0
	capa.add_child(s)
	s.animation_finished.connect(s.queue_free, CONNECT_ONE_SHOT)
	if retraso > 0.0:
		var tw := s.create_tween()
		tw.tween_interval(retraso)
		tw.tween_callback(func() -> void:
			s.show()
			s.play(fase))
	else:
		s.play(fase)
	return s
