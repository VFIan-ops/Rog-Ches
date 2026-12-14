class_name Forma
extends RefCounted

# =========================================================
#  EL TABLERO DE CADA COMBATE: un lado de 6 a 10 y una forma.
#   - cuadrado: lado x lado
#   - octogono: sin las esquinas (1 casilla por esquina hasta 7, 3 desde 8).
#     Las esquinas son huecos: casillas que no existen
#     (TableroEstado.huecos), como si fueran fuera del tablero.
#   - estrecho: (lado - 2) x lado, mas largo que ancho
#   - ancho:    lado x (lado - 2), los ejercitos mas cerca
#  Estrecho y ancho necesitan lado 8 o mas: si no quedarian 4 o 5 columnas.
#  Todo es simetrico por giro de 180 grados: ningun bando sale mejor.
# =========================================================

const CUADRADO := "cuadrado"
const LADOS: Array[int] = [6, 7, 8, 9, 10]
const NOMBRES := {"cuadrado": "Cuadrado", "octogono": "Octógono", "estrecho": "Estrecho", "ancho": "Ancho"}


static func valida(forma: String, lado: int) -> bool:
	match forma:
		"estrecho", "ancho":
			return lado >= 8
		"octogono", "cuadrado":
			return lado >= 6
	return false


# Columnas x filas que se juegan.
static func medidas(forma: String, lado: int) -> Vector2i:
	if valida(forma, lado):
		match forma:
			"estrecho":
				return Vector2i(lado - 2, lado)
			"ancho":
				return Vector2i(lado, lado - 2)
	return Vector2i(lado, lado)


# Las casillas que no existen dentro del rectangulo de medidas().
static func huecos(forma: String, lado: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if forma != "octogono" or not valida(forma, lado):
		return out
	var k: int = 1 if lado <= 7 else 2
	for y: int in lado:
		for x: int in lado:
			if mini(x, lado - 1 - x) + mini(y, lado - 1 - y) < k:
				out.append(Vector2i(x, y))
	return out


# "8×10"; el octogono lleva su nombre detras. Con con_forma, tambien
# el estrecho y el ancho.
static func texto(forma: String, lado: int, con_forma: bool = false) -> String:
	var m: Vector2i = medidas(forma, lado)
	var t: String = "%d×%d" % [m.x, m.y]
	if valida(forma, lado) and (forma == "octogono" or (con_forma and forma != CUADRADO)):
		t += " " + TranslationServer.translate(NOMBRES[forma]).to_upper()
	return t


# El lado, de 6 a 10 por igual; la forma, cuadrada la mitad de las veces y
# si no una de las otras que quepan en ese lado.
static func sortear(rng: RandomNumberGenerator) -> Dictionary:
	var lado: int = LADOS[rng.randi() % LADOS.size()]
	var forma: String = CUADRADO
	if rng.randi() % 2 == 1:
		var otras: Array[String] = []
		for f: String in NOMBRES:
			if f != CUADRADO and valida(f, lado):
				otras.append(f)
		forma = otras[rng.randi() % otras.size()]
	return {"lado": lado, "forma": forma}
