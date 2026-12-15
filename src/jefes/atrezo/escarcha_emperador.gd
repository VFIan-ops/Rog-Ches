class_name EscarchaEmperador
extends AtrezoJefe

# =========================================================
#  LA ESCARCHA DEL EMPERADOR: cuando su rey congela, el marco del tablero
#  se hiela desde la esquina mas cercana a el, por los dos lados, y al rato
#  el hielo se parte en esquirlas. Su tiara no se mueve de la mesa.
# =========================================================

const ROTURA := 1.63
const PASO := 8.0
const HONDO := Color("406f99")
const HIELO := Color("88c5e8")
const ESCARCHA := Color("cceeff")
const BRILLO := Color("f5fcff")
const VERTICAL := Transform2D(Vector2(0, 1), Vector2(1, 0), Vector2.ZERO)

var _filo: Node2D                  # en las medidas de la pantalla, sobre el marco
var _esquina := Transform2D.IDENTITY


func _preparar() -> void:
	dura = 2.83
	_filo = Node2D.new()
	_filo.name = "Filo"
	_filo.top_level = true
	_filo.z_index = 1
	_filo.draw.connect(_pintar_filo)
	add_child(_filo)


func _empezar(casilla: Vector2i) -> void:
	var marco: Rect2 = ambiente.caja_marco()
	var rey: Vector2 = ambiente.centro_de(casilla)
	var izquierda: bool = rey.x <= marco.get_center().x
	var arriba: bool = rey.y <= marco.get_center().y
	var hacia := Vector2(1 if izquierda else -1, 1 if arriba else -1)
	var esquina := Vector2(marco.position.x if izquierda else marco.end.x, marco.position.y if arriba else marco.end.y)
	_esquina = Transform2D(0.0, hacia, 0.0, esquina.round() + hacia * 7.0)


func _animar() -> void:
	_filo.queue_redraw()


func _pintar_filo() -> void:
	if not animando():
		return
	_filo.draw_set_transform_matrix(_esquina)
	_lado(19, 0)
	_filo.draw_set_transform_matrix(_esquina * VERTICAL)
	_lado(13, 1)


func _lado(tramos: int, eje: int) -> void:
	for i: int in tramos:
		var semilla: int = i * 19 + eje * 71
		var nace: float = i * (0.50 / float(tramos)) + (semilla % 4) * 0.015
		var rompe: float = ROTURA + i * (0.38 / float(tramos)) + (semilla % 3) * 0.026
		var crece: float = smoothstep(nace, nace + 0.18, _edad)
		if crece <= 0.0:
			continue
		if _edad < rompe:
			_placa(i * PASO, semilla, crece, rompe)
		else:
			_esquirla(i * PASO, semilla, _edad - rompe)


func _placa(x: float, semilla: int, crece: float, rompe: float) -> void:
	var tam := float(5 + semilla % 7)
	var fuera: float = roundf((4.0 + tam * 0.8) * crece)
	var dentro: float = roundf((2.0 + tam * 0.27) * crece)
	if fuera < 2.0 or dentro < 1.0:
		return
	var brillo: float = smoothstep(rompe - 0.15, rompe - 0.035, _edad)
	var medio: float = x + float(3 + semilla % 4)
	_filo.draw_colored_polygon(PackedVector2Array([
		Vector2(x - 1, -1), Vector2(x, -fuera * 0.49), Vector2(medio - 1, -fuera),
		Vector2(x + 9, -fuera * 0.58), Vector2(x + 10, dentro * 0.2),
		Vector2(x + 5, dentro), Vector2(x + 1, dentro * 0.67)]), Color(HONDO, crece * 0.9))
	_filo.draw_colored_polygon(PackedVector2Array([
		Vector2(x, -fuera * 0.26), Vector2(medio - 1, -fuera), Vector2(x + 9, -fuera * 0.56),
		Vector2(x + 7, dentro * 0.58), Vector2(medio, dentro * 0.46)]),
		Color(HIELO.lerp(ESCARCHA, brillo * 0.3), crece * 0.93))
	_filo.draw_line(Vector2(x, -fuera * 0.2), Vector2(medio - 1, -fuera), Color(ESCARCHA, crece * 0.9), 1.5)
	if semilla % 3 != 1:
		var horquilla := Vector2(medio, -fuera * 0.52)
		_filo.draw_line(horquilla, Vector2(medio + 3 + semilla % 3, -fuera - 3.0 * crece), Color(BRILLO, crece * 0.76), 1.1)
		_filo.draw_line(horquilla, horquilla + Vector2(4, -1), Color(ESCARCHA, crece * 0.68), 1.0)
	if brillo > 0.0:
		_filo.draw_line(Vector2(medio + 1, -fuera * 0.7), Vector2(medio - 2, dentro * 0.21), Color(BRILLO, brillo * 0.86), 1.2)


func _esquirla(x: float, semilla: int, t: float) -> void:
	if t >= 0.71:
		return
	var vel := Vector2(float(semilla % 25 - 10), -float(25 + semilla % 28))
	var p: Vector2 = Vector2(x + 3, -3) + vel * t + Vector2(0, 29.0 * t * t)
	var alfa: float = 1.0 - smoothstep(0.13, 0.71, t)
	var eje: Vector2 = Vector2.from_angle(semilla * 0.54 + t * (3.0 + semilla % 4)) * float(2 + semilla % 4)
	var ancho: Vector2 = eje.orthogonal() * 0.52
	_filo.draw_colored_polygon(PackedVector2Array([p - eje, p + ancho, p + eje, p - ancho]), Color(HIELO, alfa))
	_filo.draw_line(p - eje, p + ancho, Color(BRILLO, alfa), 1.1)
	_filo.draw_rect(Rect2((p - vel * 0.15 + Vector2(4, -3)).round(), Vector2(2, 2)), Color(ESCARCHA, alfa * 0.65))
