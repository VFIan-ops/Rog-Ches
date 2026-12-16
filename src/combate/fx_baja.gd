class_name FxBaja
extends Node2D

## Las bajas por efectos tienen una silueta y unas particulas propias.
## La figura es una copia: la casilla ya puede recibir otra pieza.

const CAUSA := TableroEstado.CausaBaja
const COLORES := {
	CAUSA.VENENO: Color("8deb55"),
	CAUSA.SANGRADO: Color("ec5268"),
	CAUSA.CAIDA: Color("e6c19a"),
	CAUSA.CHOQUE: Color("ffc779"),
	CAUSA.ESPINAS: Color("c2d16d"),
	CAUSA.SACRIFICIO: Color("ff9f70"),
	CAUSA.INESTABILIDAD: Color("b6a4ff"),
	CAUSA.HECHIZO: Color("ec9aff"),
}
const DURACION := 0.9


static func crear(capa: Node2D, centro: Vector2, figura: Sprite2D,
		causa: TableroEstado.CausaBaja, direccion: Vector2) -> void:
	var fx := FxBaja.new()
	fx.name = "Baja_" + String(CAUSA.keys()[causa]).to_lower()
	fx.position = centro
	capa.add_child(fx, true)
	fx.add_child(figura)
	fx._animar(figura, causa, direccion)


func _animar(figura: Sprite2D, causa: TableroEstado.CausaBaja, direccion: Vector2) -> void:
	var color: Color = COLORES[causa]
	var base: Vector2 = figura.position
	var lado: float = TableroVista.LADO
	var recorrido: Vector2 = Vector2(0, -lado * 0.12)
	var tam: Vector2 = figura.scale * 0.65
	var giro: float = 0.0
	var segundos: float = 0.45
	var tono: Color = Color.WHITE.lerp(color, 0.65)
	match causa:
		CAUSA.VENENO:
			# El vapor sale de los pies y se lleva la silueta hacia arriba.
			recorrido = Vector2.UP * lado * 0.26
			segundos = 0.58
			var vapor := Fx.estallido(self, base, color, 21, 64.0)
			vapor.spread = 36.0
			vapor.gravity = Vector2(0, -105)
			vapor.scale_amount_min = 2.0
			vapor.scale_amount_max = 5.0
			Fx.anillo(self, base, Color(color, 0.64), lado * 0.29, 2.0, 0.56)
		CAUSA.SANGRADO:
			recorrido = Vector2(lado * 0.08, lado * 0.04)
			giro = 0.43
			tam = figura.scale * Vector2(0.94, 0.63)
			var gotas := Fx.estallido(self, base + Vector2.UP * lado * 0.30, color, 16, 110.0)
			gotas.spread = 68.0
			gotas.scale_amount_min = 2.0
			gotas.scale_amount_max = 4.0
			Fx.anillo(self, base, color.darkened(0.25), lado * 0.24, 2.5, 0.45)
		CAUSA.CAIDA, CAUSA.CHOQUE:
			recorrido = direccion * lado * (0.95 if causa == CAUSA.CAIDA else 0.34)
			giro = (0.92 if causa == CAUSA.CAIDA else 0.42) * (-1.0 if direccion.x < 0.0 else 1.0)
			segundos = 0.38
			tono = Color.WHITE
			var polvo := Fx.estallido(self, base, color, 12, 125.0)
			polvo.direction = direccion
			polvo.spread = 48.0
			if causa == CAUSA.CHOQUE:
				Fx.anillo(self, direccion * lado * 0.37, color, lado * 0.36, 3.0, 0.3)
		CAUSA.ESPINAS:
			_espinas(color, lado)
			recorrido = Vector2.ZERO
			Fx.estallido(self, base, color, 10, 90.0)
		CAUSA.INESTABILIDAD:
			tam = figura.scale * Vector2(1.34, 0.30)
			segundos = 0.32
			var fragmentos := Fx.estallido(self, Vector2.ZERO, color, 15, 145.0)
			fragmentos.direction = Vector2.RIGHT
			fragmentos.spread = 175.0
			fragmentos.gravity = Vector2.ZERO
			fragmentos.scale_amount_max = 4.0
		CAUSA.SACRIFICIO, CAUSA.HECHIZO:
			recorrido = Vector2.UP * lado * 0.24
			Fx.anillo(self, Vector2.ZERO, color, lado * 0.47, 3.0, 0.5)
			Fx.anillo(self, base, Color(color, 0.55), lado * 0.23, 1.5, 0.55)
			Fx.estallido(self, Vector2.UP * 5.0, color, 12, 95.0)
	var salida := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	salida.tween_property(figura, "position", base + recorrido, segundos).set_ease(Tween.EASE_OUT)
	salida.tween_property(figura, "rotation", giro, segundos)
	salida.tween_property(figura, "scale", tam, segundos)
	salida.tween_property(figura, "modulate", tono, segundos * 0.25)
	salida.tween_property(figura, "modulate:a", 0.0, segundos * 0.75).set_delay(segundos * 0.25)
	var fin := create_tween()
	fin.tween_interval(DURACION)
	fin.tween_callback(queue_free)


func _espinas(color: Color, lado: float) -> void:
	var espinas := Node2D.new()
	add_child(espinas)
	for i: int in 6:
		var fuera: Vector2 = Vector2.from_angle(float(i) * TAU / 6.0 + 0.2)
		var borde: Vector2 = fuera.orthogonal() * lado * 0.035
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([fuera * lado * 0.14 - borde,
			fuera * lado * 0.42, fuera * lado * 0.14 + borde])
		p.color = color
		espinas.add_child(p)
	espinas.scale = Vector2.ONE * 0.45
	var tw := espinas.create_tween()
	tw.tween_property(espinas, "scale", Vector2.ONE, 0.10)
	tw.tween_property(espinas, "modulate:a", 0.0, 0.30)
