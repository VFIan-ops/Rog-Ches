class_name HudCombate
extends CanvasLayer

# =========================================================
#  LA BARRA DE ARRIBA, el boton de PASAR TURNO (con su tecla dibujada), los
#  mensajes que cruzan el tablero y el cartel del final. Los nodos estan
#  puestos en combate.tscn: aqui se visten y se rellenan.
#
#  En la barra, de izquierda a derecha: la pausa; la pastilla del turno
#  ("TU TURNO · 3"), marfil en el tuyo y pizarra en el del rival, con una
#  ficha de cada color; lo que te queda por mover ("mov 1 · infanteria +1");
#  cuantas piezas has desplegado y cuantas cartas has usado este turno, de
#  su limite; y el oro. Cuando solo te queda la infanteria, la pastilla y el
#  aviso de mover una comun laten.
# =========================================================

signal fin_turno_pulsado
signal otra_partida_pulsada
signal pausa_pulsada

# La pastilla del turno: fondo, filo, letra y la ficha del cuadradito.
const PASTILLA := {
	"blancas": [Color("f4d99e"), Color("a7864f"), Color("2a1a10"), Color("ffefc1")],
	"negras": [Color("4e5258"), Color("8a9099"), Color("fbeabf"), Color("17191c")],
}
const CABALLOS := Color("f0c460")
const LIMITE := Color("cfc3a6")      # la cuenta de un limite
const AGOTADO := Color("ff6b6b")     # ... ya alcanzado
const LATE_PASTILLA := Color(1.35, 1.15, 0.6)
const LATE_AVISO := Color(1.45, 1.3, 0.85)
const SEPARA_MONEDA := 12.0          # del centro de la moneda al numero

@onready var _quien: Label = %Quien
@onready var _pastilla: Panel = %Pastilla
@onready var _punto: ColorRect = %Punto
@onready var _movs: RichTextLabel = %Movimientos
@onready var _limite_piezas: RichTextLabel = %LimitePiezas
@onready var _limite_cartas: RichTextLabel = %LimiteCartas
@onready var _moneda: TextureRect = %Moneda
@onready var _oro: Label = %Oro
@onready var _fin_turno: Button = %FinTurno
@onready var _mensaje: Label = %Mensaje
@onready var _final: Control = %Final
@onready var _final_txt: Label = %FinalTexto
@onready var _otra: Button = %OtraPartida

var combate: Combate
var bandos_humanos: Array[String] = [Bando.BLANCAS]
var _tw_msg: Tween
var _estilo_pastilla := StyleBoxFlat.new()


func _ready() -> void:
	(get_node("Barra") as Panel).add_theme_stylebox_override("panel", ArteCombate.placa(42))
	ArteCombate.boton_placa(_fin_turno, Disposicion.PASAR.size.y)
	_fin_turno.add_theme_color_override("font_outline_color", ArteCombate.SOMBRA)
	_fin_turno.add_theme_constant_override("outline_size", 3)
	Tecla.en(_fin_turno, "pasar_turno", Tecla.DENTRO)
	_estilo_pastilla.set_border_width_all(1)
	_estilo_pastilla.set_corner_radius_all(4)
	_pastilla.add_theme_stylebox_override("panel", _estilo_pastilla)
	_quien.add_theme_color_override("font_outline_color", ArteCombate.SOMBRA)
	for l: RichTextLabel in [_movs, _limite_piezas, _limite_cartas]:
		l.add_theme_font_override("normal_font", ArteCombate.espaciada())
		l.add_theme_font_size_override("normal_font_size", 13)
		l.add_theme_color_override("default_color", ArteCombate.CREMA)
		l.add_theme_color_override("font_outline_color", ArteCombate.SOMBRA)
		l.add_theme_constant_override("outline_size", 3)
	_oro.add_theme_color_override("font_color", ArteCombate.CREMA)
	_oro.add_theme_color_override("font_outline_color", ArteCombate.SOMBRA)
	_oro.add_theme_constant_override("outline_size", 3)
	(%Pausa as TextureButton).pressed.connect(func() -> void: pausa_pulsada.emit())
	_fin_turno.pressed.connect(func() -> void: fin_turno_pulsado.emit())
	_otra.pressed.connect(func() -> void: otra_partida_pulsada.emit())
	_mensaje.modulate.a = 0.0
	_final.hide()
	set_process(false)


func montar(c: Combate) -> void:
	combate = c
	_final.hide()
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: refrescar())
	c.jugada_hecha.connect(func(_d: Vector2i, _h: Vector2i, _p: Pieza) -> void: refrescar())
	c.economia.oro_cambiado.connect(func(_b: String, _o: int) -> void: refrescar())
	refrescar()


func refrescar() -> void:
	if combate == null:
		return
	var t: Turno = combate.turno
	var humano: bool = t.bando in bandos_humanos
	# de quien son las cuentas: del que juega si es humano; si no, las tuyas
	var mio: String = t.bando if humano else bandos_humanos[0]
	_pintar_pastilla(t, humano)
	_movs.text = _texto_movimientos(t, humano, mio)
	var juega: bool = t.bando == mio
	var piezas: int = int(combate.economia.despliegues[mio]) if juega else 0
	var cartas_usadas: int = combate.cartas_usadas if juega else 0
	_limite_piezas.text = _limite("Piezas %s", piezas, int(combate.economia.limite_despliegues[mio]))
	_limite_cartas.text = _limite("Cartas %s", cartas_usadas, Cartas.LIMITE_POR_TURNO)
	_poner_oro(int(combate.economia.oro[bandos_humanos[0]]))
	_fin_turno.disabled = not humano or combate.acabado
	var espera: bool = _espera_infanteria(t, humano)
	set_process(espera)
	if not espera:
		_pastilla.modulate = Color.WHITE
		_movs.scale = Vector2.ONE
		_movs.modulate = Color.WHITE


func _pintar_pastilla(t: Turno, humano: bool) -> void:
	var texto: String
	if bandos_humanos.size() > 1:
		texto = tr("BLANCAS · %d") if t.bando == Bando.BLANCAS else tr("NEGRAS · %d")
	else:
		texto = tr("TU TURNO · %d") if humano else tr("TURNO RIVAL · %d")
	_quien.text = texto % t.numero
	var colores: Array = PASTILLA[t.bando]
	_estilo_pastilla.bg_color = colores[0]
	_estilo_pastilla.border_color = colores[1]
	_quien.add_theme_color_override("font_color", colores[2])
	# sin contorno sobre el marfil: lo emborrona
	_quien.add_theme_constant_override("outline_size", 0 if t.bando == Bando.BLANCAS else 3)
	_punto.color = colores[3]


# "mov 1 · infanteria +1 · caballos +2", con la cuenta de la pasiva de tu rey
# al final; en el turno del rival, que esta jugando; y si solo te queda la
# infanteria, que muevas una comun o pases.
func _texto_movimientos(t: Turno, humano: bool, mio: String) -> String:
	if not humano:
		return _color(ArteCombate.GRIS, tr("el rival está jugando"))
	if _espera_infanteria(t, humano):
		return _color(ArteCombate.ORO, tr("mueve una común o pasa"))
	var partes: Array[String] = [tr("mov %d") % (t.normales + t.extras)]
	if t.extras_caballo > 0:
		partes.append(_color(CABALLOS, tr("caballos +%d") % t.extras_caballo))
	partes.append(_color(ArteCombate.VERDE, tr("infantería +1")) if t.infanteria_libre else _color(ArteCombate.GRIS, tr("infantería usada")))
	var cuenta: Array = Reyes.medidor(combate, mio)
	if not cuenta.is_empty():
		var def: ReyDef = Catalogo.rey(String(combate.reyes[mio]))
		partes.append("%s %d/%d" % [tr(def.nombre), cuenta[0], cuenta[1]])
	return " · ".join(partes)


# Solo te queda el movimiento de infanteria: el turno espera a una comun.
func _espera_infanteria(t: Turno, humano: bool) -> bool:
	return humano and not combate.acabado and t.infanteria_libre \
		and t.normales + t.extras + t.extras_caballo == 0


# "Piezas 1/2": la cuenta, en rojo si ya llega al limite.
func _limite(clave: String, usadas: int, tope: int) -> String:
	var cuenta: String = _color(AGOTADO if usadas >= tope else LIMITE, "%d/%d" % [usadas, tope])
	return "[center]%s[/center]" % (tr(clave) % cuenta)


static func _color(c: Color, texto: String) -> String:
	return "[color=#%s]%s[/color]" % [c.to_html(false), texto]


# El numero del oro, centrado en su sitio, y la moneda justo delante: se
# mueve con lo que ocupe el numero (5, 60, 999...).
func _poner_oro(oro: int) -> void:
	_oro.text = str(oro)
	var fuente: Font = _oro.get_theme_font("font")
	var ancho: float = fuente.get_string_size(_oro.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _oro.get_theme_font_size("font_size")).x
	var centro := Vector2(_oro.position.x + _oro.size.x / 2.0 - ancho / 2.0 - SEPARA_MONEDA, _oro.position.y + _oro.size.y / 2.0)
	_moneda.position = (centro - _moneda.size / 2.0).round()


# Mientras el turno espera a la infanteria, la pastilla late en dorado, suave,
# y el aviso palpita como un corazon: dos golpes y una pausa, creciendo un
# poco desde su borde izquierdo.
func _process(_delta: float) -> void:
	var s: float = Time.get_ticks_msec() / 1000.0
	_pastilla.modulate = Color.WHITE.lerp(LATE_PASTILLA, 0.5 + 0.5 * sin(s * TAU / 0.9))
	var f: float = fmod(s, 1.1)
	var golpe: float = maxf(0.0, 1.0 - absf(f - 0.12) / 0.12) + 0.6 * maxf(0.0, 1.0 - absf(f - 0.38) / 0.12)
	_movs.pivot_offset = Vector2(0.0, _movs.size.y / 2.0)
	_movs.scale = Vector2.ONE * (1.0 + 0.09 * golpe)
	_movs.modulate = Color.WHITE.lerp(LATE_AVISO, golpe)


func boton_pasar() -> Button:
	return _fin_turno


func mensaje(texto: String, segundos: float = 1.2) -> void:
	_mensaje.text = tr(texto)
	if _tw_msg != null and _tw_msg.is_valid():
		_tw_msg.kill()
	_mensaje.modulate.a = 1.0
	_tw_msg = create_tween()
	_tw_msg.tween_interval(segundos)
	_tw_msg.tween_property(_mensaje, "modulate:a", 0.0, 0.35)


func final(texto: String, boton: String = "OTRA PARTIDA") -> void:
	_final_txt.text = texto
	_otra.text = tr(boton)
	_final.show()
	_fin_turno.disabled = true
