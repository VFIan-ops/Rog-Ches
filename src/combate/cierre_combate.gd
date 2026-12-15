class_name CierreCombate
extends Control

# =========================================================
#  EL FINAL DEL COMBATE: el rey vencido se enciende y cae de lado, el tablero
#  se oscurece y sale una placa con el resultado y un boton para seguir.
#
#  La placa va en la mitad contraria al rey, para que se le vea caer. Al
#  perder el tablero se oscurece poco: se viene a ver por que has perdido.
# =========================================================

signal seguir

const SHADER := preload("res://src/combate/shaders/fogonazo.gdshader")
const PLACA := Vector2(552, 258)
const MARGEN := 34.0             # de la placa al borde de la pantalla
const ROJO := Color("ed816b")
const CAIDA := 76.0              # grados
const REPOSO := 72.0
const SUBE_ABAJO := 18.0         # en la ultima fila se apoya algo mas arriba
const ESPERA := 0.6
const MINIMO := 20

var gana: bool
var _rey := Vector2(-1, -1)      # donde cae, en la pantalla
var _original: Sprite2D          # el del tablero, escondido mientras cae su copia


# textos: {"estado", "titulo", "detalle", "boton"}, ya traducidos.
# rey: la casilla del rey vencido (SIN_CASILLA: ya no esta en el tablero).
static func abrir(escena: CombateEscena, p_gana: bool, textos: Dictionary, rey: Vector2i) -> CierreCombate:
	var c := CierreCombate.new()
	c.name = "Cierre"
	c.gana = p_gana
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	escena.hud.add_child(c)
	c._oscurecer()
	c._tirar_rey(escena.tablero, rey)
	c._poner_placa(textos)
	return c


func _color() -> Color:
	return Ui.ORO if gana else ROJO


func _oscurecer() -> void:
	var velo := ColorRect.new()
	velo.name = "Velo"
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_STOP
	velo.color = Color(0.03, 0.01, 0.0, 0.0) if gana else Color(0.12, 0.015, 0.02, 0.0)
	add_child(velo)
	create_tween().tween_property(velo, "color:a", 0.6 if gana else 0.22, 0.65)


# ------------------------------------------------------------ el rey

# Cae una copia del dibujo, encima del velo; gira sobre su base.
func _tirar_rey(tablero: TableroVista, casilla: Vector2i) -> void:
	_original = tablero.sprite_en(casilla)
	if _original == null:
		return
	var copia := Sprite2D.new()
	copia.name = "ReyCaido"
	copia.texture = _original.texture
	copia.offset = _original.offset
	copia.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	copia.transform = _original.get_global_transform_with_canvas()
	copia.material = ShaderMaterial.new()
	(copia.material as ShaderMaterial).shader = SHADER
	(copia.material as ShaderMaterial).set_shader_parameter("luz", _color())
	add_child(copia)
	_original.hide()
	_rey = copia.position
	var lado: float = 1.0 if gana else -1.0
	var tw := create_tween()
	tw.tween_method(_encender.bind(copia), 0.0, 0.9, 0.16)
	tw.tween_interval(0.1)
	tw.tween_callback(_golpe.bind(tablero))
	tw.tween_property(copia, "rotation_degrees", CAIDA * lado, 0.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_method(_encender.bind(copia), 0.9, 0.12, 0.29)
	if casilla.y == tablero.combate.tablero.alto - 1:
		tw.parallel().tween_property(copia, "position:y", _rey.y - SUBE_ABAJO, 0.29)
	tw.tween_property(copia, "rotation_degrees", (REPOSO - 4.0) * lado, 0.08)
	tw.tween_property(copia, "rotation_degrees", REPOSO * lado, 0.08)


func _encender(brillo: float, copia: Sprite2D) -> void:
	(copia.material as ShaderMaterial).set_shader_parameter("brillo", brillo)


func _golpe(tablero: TableroVista) -> void:
	Sonido.efecto("capturar")
	Fx.temblor(tablero, 4.0, 0.2)
	Fx.estallido(self, _rey + Vector2(0, -16), _color(), 10, 110.0)


# Si la escena sigue (otra partida), su dibujo vuelve.
func _exit_tree() -> void:
	if is_instance_valid(_original):
		_original.show()


# ------------------------------------------------------------ la placa

func _poner_placa(textos: Dictionary) -> void:
	var placa: Control = ArteCombate.placa_madera(PLACA)
	placa.name = "Placa"
	placa.mouse_filter = Control.MOUSE_FILTER_STOP
	placa.position = _sitio()
	placa.pivot_offset = PLACA / 2.0
	add_child(placa)
	_texto(placa, "Estado", textos, Rect2(28, 24, 496, 26), 20, _color())
	_texto(placa, "Titulo", textos, Rect2(28, 56, 496, 56), 42, Ui.CREMA)
	_texto(placa, "Detalle", textos, Rect2(28, 118, 496, 34), 17, Ui.CREMA)
	var b := ArteRun.boton(placa, String(textos["boton"]), seguir.emit, "Seguir", Vector2(PLACA.x / 2.0, PLACA.y - 54), 340)
	b.disabled = true
	b.focus_mode = Control.FOCUS_ALL   # ESPACIO o ENTRAR tambien siguen
	placa.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(placa, "modulate:a", 1.0, 0.3).set_delay(ESPERA)
	tw.tween_property(placa, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * 0.94).set_delay(ESPERA).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		b.disabled = false
		b.grab_focus())


func _sitio() -> Vector2:
	var pantalla: Vector2 = Disposicion.PANTALLA
	var x: float = roundf(Disposicion.TABLERO.get_center().x - PLACA.x / 2.0)
	if _rey.y < 0.0:
		return Vector2(x, roundf((pantalla.y - PLACA.y) / 2.0))
	return Vector2(x, pantalla.y - PLACA.y - MARGEN if _rey.y < pantalla.y / 2.0 else MARGEN)


func _texto(placa: Control, nombre: String, textos: Dictionary, caja: Rect2, tam: int, color: Color) -> void:
	var t: String = textos[nombre.to_lower()]
	while tam > MINIMO and ArteCombate.FUENTE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > caja.size.x:
		tam -= 1
	ArteRun.rotulo(placa, t, caja, tam, color).name = nombre
