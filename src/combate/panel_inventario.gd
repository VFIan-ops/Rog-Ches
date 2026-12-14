class_name PanelInventario
extends VBoxContainer

# Los seis huecos del inventario. Pulsar uno lo elige para desplegar (el
# tablero marca donde puede ir) y deja venderlo. Volver a pulsarlo lo suelta.

signal elegido(indice: int)   # -1 = nada
signal aviso(texto: String)

@onready var _huecos: Array[Button] = [%Inv0, %Inv1, %Inv2, %Inv3, %Inv4, %Inv5]
@onready var _vender: Button = %Vender
@onready var _despliegues: Label = %Despliegues

var combate: Combate
var bando: String = Bando.BLANCAS
var seleccion: int = -1


func _ready() -> void:
	for i: int in _huecos.size():
		_huecos[i].pressed.connect(_pulsar.bind(i))
	_vender.pressed.connect(_vender_elegida)


func montar(c: Combate) -> void:
	combate = c
	seleccion = -1
	c.economia.inventario_cambiado.connect(func(_b: String) -> void: refrescar())
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: soltar())
	c.desplegada.connect(func(_c: Vector2i, _p: Pieza) -> void: soltar())
	refrescar()


func soltar() -> void:
	seleccion = -1
	elegido.emit(-1)
	refrescar()


func refrescar() -> void:
	if combate == null:
		return
	var inv: Array = combate.economia.items(bando)
	var mi_turno: bool = combate.turno.bando == bando and not combate.acabado
	for i: int in _huecos.size():
		var b: Button = _huecos[i]
		if i < inv.size():
			b.icon = TableroVista.textura_de(Pieza.new(String(inv[i]), bando))
			b.disabled = not mi_turno
			b.tooltip_text = tr(Catalogo.pieza(String(inv[i])).nombre)
		else:
			b.icon = null
			b.disabled = true
			b.tooltip_text = ""
		b.modulate = Color(1.0, 0.9, 0.5) if i == seleccion else Color.WHITE
	if seleccion >= 0 and seleccion < inv.size():
		_vender.text = tr("VENDER (+%d)") % Economia.precio_venta(String(inv[seleccion]))
		_vender.disabled = not mi_turno
	else:
		_vender.text = tr("VENDER")
		_vender.disabled = true
	_despliegues.text = tr("DESPLIEGUES: %d/%d") % [combate.economia.despliegues[bando], combate.economia.limite_despliegues[bando]]


func _pulsar(i: int) -> void:
	if i == seleccion:
		soltar()
		return
	if not combate.economia.puede_desplegar_mas(bando):
		aviso.emit("LIMITE DE PIEZAS POR TURNO")
	seleccion = i
	elegido.emit(i)
	refrescar()


func _vender_elegida() -> void:
	if seleccion < 0:
		return
	if combate.economia.vender(bando, seleccion) > 0:
		Sonido.efecto("monedas")
	soltar()
