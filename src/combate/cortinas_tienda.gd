class_name CortinasTienda
extends Control

# =========================================================
#  LAS CORTINAS DE LA VITRINA: terciopelo burdeos en cada balda, por delante
#  del genero y detras del cristal. Estan echadas mientras juega el rival y
#  se cierran y se abren al cambiar el escaparate, para que lo nuevo aparezca
#  detras. La de abajo va un poco despues que la de arriba.
# =========================================================

signal movidas   # cambia 'cierre'

const HUECOS: Array[Rect2] = [Rect2(9, 49, 308, 84), Rect2(9, 147, 308, 83)]   # en la vitrina
const CIERRA := 0.22
const ABRE := 0.32
const RETRASO := 0.3       # lo que lleva la de arriba cuando sale la de abajo
const PLIEGUES := 5
const SOMBRA := Color("3a0c14")
const LUZ := Color("7e2433")
const ORO := Color("d9a441")

var cierre: Array[float] = [1.0, 1.0]   # 0 = abierta, 1 = echada
var _tw: Tween


func _init() -> void:
	name = "Cortinas"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func abrir() -> void:
	_mover(0.0, ABRE)


func cerrar() -> void:
	_mover(1.0, CIERRA)


# Se echan, hace 'cambio' a cubierto y se abren.
func tapar(cambio: Callable) -> void:
	cerrar()
	_tw.chain().tween_callback(cambio)
	_tw.chain().tween_callback(abrir)


# Lo que se ve de lo que va fuera de la cortina (el precio de esa balda).
func se_ve(balda: int) -> float:
	return 1.0 - ease(cierre[balda], -1.8)


func _mover(hasta: float, segundos: float) -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween().set_parallel()
	for i: int in HUECOS.size():
		_tw.tween_method(_poner.bind(i), cierre[i], hasta, segundos).set_delay(i * RETRASO * segundos)


func _poner(valor: float, i: int) -> void:
	cierre[i] = valor
	queue_redraw()
	movidas.emit()


func _draw() -> void:
	for i: int in HUECOS.size():
		var c: float = ease(cierre[i], -1.8)
		if c <= 0.002:
			continue
		var r: Rect2 = HUECOS[i]
		var mitad: float = r.size.x * 0.5 * c
		_hoja(Rect2(r.position, Vector2(mitad, r.size.y)), true)
		_hoja(Rect2(Vector2(r.end.x - mitad, r.position.y), Vector2(mitad, r.size.y)), false)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), ORO)
		draw_rect(Rect2(r.position + Vector2(0, 2), Vector2(r.size.x, 1.0)), ORO.darkened(0.5))


func _hoja(p: Rect2, izquierda: bool) -> void:
	if p.size.x < 0.5:
		return
	var paso: float = p.size.x / PLIEGUES
	for k: int in PLIEGUES:
		var x: float = p.position.x + k * paso
		_banda(x, x + paso * 0.5, p, SOMBRA, LUZ)
		_banda(x + paso * 0.5, x + paso, p, LUZ, SOMBRA)
	# el filo de abajo, con sus flecos
	draw_rect(Rect2(p.position.x, p.end.y - 3.0, p.size.x, 1.5), ORO)
	var fleco: float = p.position.x + 1.0
	while fleco < p.end.x - 0.5:
		draw_rect(Rect2(fleco, p.end.y - 1.5, 1.0, 1.5), ORO.darkened(0.25))
		fleco += 2.5
	# el borde que avanza, con su sombra sobre lo de dentro
	var borde: float = p.end.x if izquierda else p.position.x
	draw_line(Vector2(borde, p.position.y), Vector2(borde, p.end.y), SOMBRA.darkened(0.5), 1.0)
	_banda(borde, borde + (6.0 if izquierda else -6.0), p, Color(0, 0, 0, 0.35), Color(0, 0, 0, 0))


func _banda(x0: float, x1: float, p: Rect2, desde: Color, hasta: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(x0, p.position.y), Vector2(x1, p.position.y), Vector2(x1, p.end.y), Vector2(x0, p.end.y)]),
		PackedColorArray([desde, hasta, hasta, desde]))
