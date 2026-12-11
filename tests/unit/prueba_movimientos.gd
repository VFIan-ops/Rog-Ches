extends RefCounted

const B := Bando.BLANCAS
const N := Bando.NEGRAS


static func _iguales(a: Array[Vector2i], b: Array) -> String:
	var x: Array = a.duplicate()
	var y: Array = b.duplicate()
	x.sort()
	y.sort()
	return "bien" if x == y else "esperaba %s y salio %s" % [y, x]


func prueba_peon_avanza_una_aunque_no_se_haya_movido() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 6), "peon", B)
	return _iguales(Movimientos.pseudo(t, Vector2i(4, 6)), [Vector2i(4, 5)])


func prueba_peon_negro_baja_y_come_en_diagonal() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(3, 1), "peon", N)
	t.colocar(Vector2i(2, 2), "caballo", B)
	t.colocar(Vector2i(4, 2), "caballo", N)   # propia: no se come
	return _iguales(Movimientos.pseudo(t, Vector2i(3, 1)), [Vector2i(3, 2), Vector2i(2, 2)])


func prueba_peon_bloqueado_de_frente() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 6), "peon", B)
	t.colocar(Vector2i(4, 5), "torre", N)
	return _iguales(Movimientos.pseudo(t, Vector2i(4, 6)), [])


func prueba_caballo_en_esquina() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "caballo", B)
	return _iguales(Movimientos.pseudo(t, Vector2i(0, 7)), [Vector2i(1, 5), Vector2i(2, 6)])


func prueba_torre_se_para_al_comer_y_ante_las_suyas() -> String:
	var t := TableroEstado.new(4, 4)
	t.colocar(Vector2i(0, 0), "torre", B)
	t.colocar(Vector2i(2, 0), "peon", N)
	t.colocar(Vector2i(0, 2), "peon", B)
	return _iguales(Movimientos.pseudo(t, Vector2i(0, 0)), [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)])


func prueba_la_casilla_bloqueada_corta_el_deslizamiento() -> String:
	var t := TableroEstado.new(4, 4)
	t.colocar(Vector2i(0, 0), "alfil", B)
	t.bloquear(Vector2i(2, 2))
	return _iguales(Movimientos.pseudo(t, Vector2i(0, 0)), [Vector2i(1, 1)])


func prueba_reina_en_el_centro_tiene_27() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(3, 3), "reina", B)
	var n: int = Movimientos.pseudo(t, Vector2i(3, 3)).size()
	return "bien" if n == 27 else "tiene %d" % n


func prueba_el_rey_rival_no_se_captura() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(0, 7), "rey", B)
	t.colocar(Vector2i(0, 0), "torre", B)
	t.colocar(Vector2i(0, 3), "rey", N)
	if Vector2i(0, 3) in Movimientos.legales(t, Vector2i(0, 0)):
		return "la torre puede comerse al rey"
	return "bien"


func prueba_pieza_clavada_no_se_mueve() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 7), "rey", B)
	t.colocar(Vector2i(4, 5), "alfil", B)
	t.colocar(Vector2i(4, 0), "torre", N)
	return _iguales(Movimientos.legales(t, Vector2i(4, 5)), [])


func prueba_el_rey_no_se_mete_en_jaque() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 7), "rey", B)
	t.colocar(Vector2i(3, 0), "torre", N)
	if Vector2i(3, 7) in Movimientos.legales(t, Vector2i(4, 7)):
		return "el rey puede pisar una casilla atacada"
	return "bien"


func prueba_peon_da_jaque_en_diagonal() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 4), "rey", N)
	t.colocar(Vector2i(3, 5), "peon", B)
	return "bien" if Movimientos.en_jaque(t, N) else "no ve el jaque del peon"


func prueba_corona_al_final_de_su_columna() -> String:
	var t := TableroEstado.new()
	if not Movimientos.corona_en(t, B, Vector2i(2, 0)):
		return "las blancas no coronan en la fila 0"
	if Movimientos.corona_en(t, B, Vector2i(2, 1)):
		return "corona antes de tiempo"
	if not Movimientos.corona_en(t, N, Vector2i(2, 7)):
		return "las negras no coronan en la fila 7"
	return "bien"


func prueba_simular_no_toca_el_tablero_real() -> String:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 7), "rey", B)
	t.colocar(Vector2i(4, 6), "torre", B)
	Movimientos.legales(t, Vector2i(4, 6))
	if t.pieza_en(Vector2i(4, 6)) == null or t.pieza_en(Vector2i(4, 6)).se_ha_movido:
		return "la simulacion ha movido la torre de verdad"
	return "bien"
