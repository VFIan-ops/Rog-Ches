class_name HudCombate
extends CanvasLayer

# La barra de arriba (la pausa, de quien es el turno en una pastilla marfil
# o pizarra, la ronda, que movimientos quedan y el oro), el boton de PASAR
# TURNO (con su tecla dibujada), los mensajes que cruzan el tablero y el
# cartel del final. Los nodos estan puestos en combate.tscn: aqui se visten
# y se rellenan.

signal fin_turno_pulsado
signal otra_partida_pulsada
signal pausa_pulsada

# La pastilla del turno: fondo, filo y letra.
const PASTILLA := {
	"blancas": [Color("f4d99e"), Color("a7864f"), Color("2a1a10")],
	"negras": [Color("4e5258"), Color("8a9099"), Color("fbeabf")],
}

@onready var _ronda: Label = %Ronda
@onready var _quien: Label = %Quien
@onready var _pastilla: PanelContainer = %Pastilla
@onready var _movs: Label = %Movimientos
@onready var _oro: Label = %Oro
@onready var _fin_turno: Button = %FinTurno
@onready var _mensaje: Label = %Mensaje
@onready var _final: Control = %Final
@onready var _final_txt: Label = %FinalTexto
@onready var _otra: Button = %OtraPartida

var combate: Combate
var bandos_humanos: Array[String] = [Bando.BLANCAS]
var _tw_msg: Tween


func _ready() -> void:
	(get_node("Barra") as Panel).add_theme_stylebox_override("panel", ArteCombate.placa(42))
	ArteCombate.boton_placa(_fin_turno, Disposicion.PASAR.size.y)
	Tecla.en(_fin_turno, "pasar_turno", Tecla.DENTRO)
	for l: Label in [_ronda, _movs]:
		l.add_theme_color_override("font_color", ArteCombate.CREMA)
		l.add_theme_color_override("font_shadow_color", ArteCombate.SOMBRA)
	_oro.add_theme_color_override("font_color", Ui.ORO)
	_oro.add_theme_color_override("font_shadow_color", ArteCombate.SOMBRA)
	(%Pausa as TextureButton).pressed.connect(func() -> void: pausa_pulsada.emit())
	_fin_turno.pressed.connect(func() -> void: fin_turno_pulsado.emit())
	_otra.pressed.connect(func() -> void: otra_partida_pulsada.emit())
	_mensaje.modulate.a = 0.0
	_final.hide()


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
	_ronda.text = tr("RONDA %d") % t.numero
	var humano: bool = t.bando in bandos_humanos
	if bandos_humanos.size() > 1:
		_quien.text = tr("TURNO DE LAS BLANCAS") if t.bando == Bando.BLANCAS else tr("TURNO DE LAS NEGRAS")
	else:
		_quien.text = tr("TU TURNO") if humano else tr("TURNO DEL RIVAL")
	var colores: Array = PASTILLA[t.bando]
	var s := StyleBoxFlat.new()
	s.bg_color = colores[0]
	s.border_color = colores[1]
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.content_margin_left = 12
	s.content_margin_right = 12
	_pastilla.add_theme_stylebox_override("panel", s)
	_quien.add_theme_color_override("font_color", colores[2])
	var partes: Array[String] = [
		"%s %d" % [tr("NORMAL"), t.normales],
		"%s %d" % [tr("INFANTERÍA"), 1 if t.infanteria_libre else 0],
		"%s %d" % [tr("EXTRA"), t.extras],
	]
	if t.extras_caballo > 0:
		partes.append("%s %d" % [tr("EXTRA DE CABALLO"), t.extras_caballo])
	# la cuenta de la pasiva de tu rey (carga 1/3, sed de sangre 2/3...)
	var mio: String = bandos_humanos[0]
	var cuenta: Array = Reyes.medidor(combate, mio)
	if not cuenta.is_empty():
		var def: ReyDef = Catalogo.rey(String(combate.reyes[mio]))
		partes.append("%s %d/%d" % [tr(def.nombre).to_upper(), cuenta[0], cuenta[1]])
	_movs.text = "  ·  ".join(partes)
	_oro.text = str(combate.economia.oro[mio])
	_fin_turno.disabled = not humano or combate.acabado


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
