class_name PanelTienda
extends PanelContainer

# La tienda del jugador: oro, los tres huecos y el reroll. Compra en tiempo
# real, en tu turno, sin salir del combate (lo que separa RogChess de un
# ajedrez normal). Los nodos estan en combate.tscn.

signal aviso(texto: String)

@onready var _oro: Label = %Oro
@onready var _huecos: Array[Button] = [%Hueco0, %Hueco1, %Hueco2]
@onready var _reroll: Button = %Reroll

var combate: Combate
var bando: String = Bando.BLANCAS


func _ready() -> void:
	for i: int in _huecos.size():
		_huecos[i].pressed.connect(_comprar.bind(i))
	_reroll.pressed.connect(_cambiar)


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
	_reroll.text = tr("CAMBIAR (%d)") % combate.tienda.precio_reroll()
	_reroll.disabled = not mi_turno


func _comprar(i: int) -> void:
	if combate.turno.bando != bando:
		return
	if not combate.economia.hay_hueco(bando):
		aviso.emit("INVENTARIO LLENO")
	elif not combate.tienda.comprar(i, combate.economia, bando):
		aviso.emit("NO TIENES ORO SUFICIENTE")


func _cambiar() -> void:
	if combate.turno.bando != bando:
		return
	if not combate.tienda.reroll(combate.economia, bando, combate.turno.numero):
		aviso.emit("NO TIENES ORO SUFICIENTE")
