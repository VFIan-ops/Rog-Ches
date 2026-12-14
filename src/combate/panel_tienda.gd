class_name PanelTienda
extends PanelContainer

# La tienda del jugador: oro, los tres huecos y el reroll. Compra en tiempo
# real, en tu turno, sin salir del combate (lo que separa RogChess de un
# ajedrez normal). Los nodos estan en combate.tscn.

signal aviso(texto: String)

# Nombre corto y color del marco de cada sobre.
const SOBRES := {
	"starter_pack": ["INICIAL", Rareza.COMUN], "stargazer": ["ESTRELLAS", Rareza.RARA],
	"blessed_ascencion": ["BENDITO", Rareza.EPICA], "crown_of_legends": ["CORONA", Rareza.LEGENDARIA],
	"chaos_pack": ["CAOS", Rareza.RARA], "curse_pack": ["MALDICIÓN", Rareza.RARA],
	"defense_pack": ["DEFENSA", Rareza.RARA], "gatcha_pack": ["SUERTE", Rareza.RARA],
	"gold_pack": ["ORO", Rareza.RARA], "mutation_pack": ["MUTACIÓN", Rareza.RARA],
	"platoon_pack": ["PELOTÓN", Rareza.RARA], "rush_pack": ["PRISA", Rareza.RARA],
}

@onready var _oro: Label = %Oro
@onready var _huecos: Array[Button] = [%Hueco0, %Hueco1, %Hueco2]
@onready var _reroll: Button = %Reroll

var combate: Combate
var bando: String = Bando.BLANCAS
var _sobres: Array[Button] = []


func _ready() -> void:
	for i: int in _huecos.size():
		_huecos[i].pressed.connect(_comprar.bind(i))
	_reroll.pressed.connect(_cambiar)
	# los sobres: una fila debajo de las piezas
	var fila := HBoxContainer.new()
	fila.name = "Sobres"
	fila.add_theme_constant_override("separation", 6)
	var columna: Node = _huecos[2].get_parent()
	columna.add_child(fila)
	columna.move_child(fila, _huecos[2].get_index() + 1)
	for i: int in Tienda.HUECOS_SOBRE:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(_comprar_sobre.bind(i))
		fila.add_child(b)
		_sobres.append(b)


func montar(c: Combate) -> void:
	combate = c
	c.tienda.escaparate_cambiado.connect(refrescar)
	c.economia.oro_cambiado.connect(func(_b: String, _o: int) -> void: refrescar())
	c.economia.inventario_cambiado.connect(func(_b: String) -> void: refrescar())
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: refrescar())
	refrescar()


func refrescar() -> void:
	if combate == null:
		return
	var oro: int = combate.economia.oro[bando]
	var mi_turno: bool = combate.turno.bando == bando and not combate.acabado
	_oro.text = tr("ORO: %d") % oro
	for i: int in _huecos.size():
		var b: Button = _huecos[i]
		var id: String = combate.tienda.huecos[i]
		if id == "":
			b.text = tr("VENDIDO")
			b.icon = null
			b.disabled = true
			b.modulate = Color(1, 1, 1, 0.5)
			continue
		var def: PiezaDef = Catalogo.pieza(id)
		b.text = "%s\n%d" % [tr(def.nombre).to_upper(), def.precio]
		b.icon = TableroVista.textura_de(Pieza.new(id, bando))
		b.disabled = not mi_turno
		b.modulate = Color.WHITE
		b.add_theme_color_override("font_color", Rareza.COLOR[def.rareza])
		b.add_theme_color_override("font_disabled_color", Color(Rareza.COLOR[def.rareza], 0.5))
	for i: int in _sobres.size():
		var s: Button = _sobres[i]
		var sid: String = combate.tienda.sobres[i]
		if sid == "":
			s.text = tr("VENDIDO")
			s.disabled = true
			s.modulate = Color(1, 1, 1, 0.5)
			continue
		var info: Array = SOBRES.get(sid, [sid, Rareza.COMUN])
		s.text = "%s\n%s %d" % [tr("SOBRE"), tr(String(info[0])), combate.tienda.precio_sobre(i)]
		s.tooltip_text = tr("%d CARTAS") % Catalogo.sobre(sid).num_cartas
		s.disabled = not mi_turno
		s.modulate = Color.WHITE
		s.add_theme_color_override("font_color", Rareza.COLOR[info[1]])
		s.add_theme_color_override("font_disabled_color", Color(Rareza.COLOR[info[1]], 0.5))
	_reroll.text = tr("CAMBIAR (%d)") % combate.tienda.precio_reroll()
	_reroll.disabled = not mi_turno


func _comprar(i: int) -> void:
	if combate.turno.bando != bando:
		return
	if not combate.economia.hay_hueco(bando):
		aviso.emit("INVENTARIO LLENO")
	else:
		var tipo: String = combate.tienda.huecos[i]
		if not combate.tienda.comprar(i, combate.economia, bando):
			aviso.emit("NO TIENES ORO SUFICIENTE")
		elif tipo != "":
			var r: String = Catalogo.pieza(tipo).rareza
			Sonido.efecto("comprar", "" if r == Rareza.COMUN else r)


func _cambiar() -> void:
	if combate.turno.bando != bando:
		return
	if not combate.tienda.reroll(combate.economia, bando, combate.turno.numero):
		aviso.emit("NO TIENES ORO SUFICIENTE")
	else:
		Sonido.efecto("cambiar_tienda")


func _comprar_sobre(i: int) -> void:
	if combate.turno.bando != bando:
		return
	if not combate.economia.hay_hueco_carta(bando):
		aviso.emit("NO TE CABEN MÁS CARTAS")
	else:
		var sid: String = combate.tienda.sobres[i]
		if combate.comprar_sobre(i).is_empty():
			aviso.emit("NO TIENES ORO SUFICIENTE")
		else:
			Sonido.efecto("comprar_sobre", String(SOBRES.get(sid, ["", Rareza.COMUN])[1]))
