extends RefCounted

# Gambits (fase 6e): los 20, los huecos del Soberano y el Vidente.

const B := Bando.BLANCAS
const N := Bando.NEGRAS


func _tablero() -> TableroEstado:
	var t := TableroEstado.new()
	t.colocar(Vector2i(4, 7), "rey", B)
	t.colocar(Vector2i(4, 0), "rey", N)
	return t


# Combate con esos gambits para las blancas (y las negras), sin ingresos.
func _combate(t: TableroEstado, mios: Array, suyos: Array = [], semilla: int = 3) -> Combate:
	var c := Combate.new(t)
	c.azar.seed = semilla
	c.tienda = Tienda.new(3)
	c.poner_gambits(B, mios)
	c.poner_gambits(N, suyos)
	c.empezar()
	c.economia.ingreso[B] = 0
	c.economia.ingreso[N] = 0
	return c


func _vuelta(c: Combate) -> void:
	c.terminar_turno()
	if c.turno.bando == N:
		c.terminar_turno()


func prueba_todos_tienen_datos() -> String:
	for id: String in Gambits.IMPLEMENTADOS:
		if Catalogo.gambit(id) == null:
			return "sin datos: %s" % id
	for id: String in Catalogo.todos("gambits"):
		if not id in Gambits.IMPLEMENTADOS:
			return "sin implementar: %s" % id
	return "bien"


func prueba_dos_huecos_y_tres_con_el_soberano() -> String:
	var c := Combate.new(_tablero())
	c.poner_gambits(B, ["alea", "vidua", "sacro"])
	if (c.tablero.gambits[B] as Array).size() != 2:
		return "el estandar lleva %d" % (c.tablero.gambits[B] as Array).size()
	c.poner_rey(B, "monarca")
	c.poner_gambits(B, ["alea", "vidua", "sacro"])
	return "bien" if (c.tablero.gambits[B] as Array).size() == 3 else "el soberano no lleva 3"


func prueba_el_vidente_anula_uno() -> String:
	var c := Combate.new(_tablero())
	c.poner_rey(B, "vidente")
	c.poner_gambits(B, [])
	c.poner_gambits(N, ["alea", "vidua"])
	c.empezar()
	var quedan: Array = c.tablero.gambits[N]
	return "bien" if quedan.size() == 1 and (c.gambits_anulados[N] as Array).size() == 1 else "quedan %s" % [quedan]


func prueba_mercenarius_y_vidua() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(0, 2), "caballo", N)
	var c := _combate(t, ["mercenarius"], ["vidua"])
	c.economia.oro[B] = 0
	c.economia.oro[N] = 0
	c.jugar(Vector2i(0, 6), Vector2i(0, 2))
	var ok: bool = int(c.economia.oro[B]) == Gambits.MERCENARIUS_ORO and int(c.economia.oro[N]) == Gambits.VIDUA_ORO
	return "bien" if ok else "oro %d / %d" % [c.economia.oro[B], c.economia.oro[N]]


func prueba_candidum_y_nigrum() -> String:
	var t := _tablero()   # rey blanco en (4,7): oscura (4+7 impar)
	t.colocar(Vector2i(0, 6), "torre", B)   # clara
	t.colocar(Vector2i(1, 6), "torre", B)   # oscura
	var c := _combate(t, ["nigrum"])
	c.economia.oro[B] = 0
	var cobros: Array[Vector2i] = []
	c.gambit_salta.connect(func(id: String, quien: String, casillas: Array[Vector2i]) -> void:
		if quien == B and id == "tributo":
			cobros.append_array(casillas))
	_vuelta(c)
	if int(c.economia.oro[B]) != 2:
		return "oro %d" % c.economia.oro[B]
	return "bien" if cobros == [Vector2i(4, 7), Vector2i(1, 6)] else "no brillan las casillas que pagan"


func prueba_alea() -> String:
	var caras: int = 0
	var cruces: int = 0
	for semilla: int in 10:
		var c := Combate.new(_tablero())
		c.azar.seed = semilla
		c.poner_gambits(B, ["alea"])
		c.poner_gambits(N, ["alea"])
		c.economia.oro[B] = 3
		var tiradas: Array = []
		c.alea_tirada.connect(func(bando: String, cara: bool, perdido: int) -> void:
			tiradas.append([bando, cara, perdido]))
		c.empezar()
		if c.turno.extras == 1 and int(c.economia.oro[B]) == 3 and tiradas == [[B, true, 0]]:
			caras += 1
		elif c.turno.extras == 0 and int(c.economia.oro[B]) == 0 and tiradas == [[B, false, 3]]:
			cruces += 1
		else:
			return "extras %d, oro %d, tiradas %s" % [c.turno.extras, c.economia.oro[B], tiradas]
		_vuelta(c)
		if tiradas.size() != 3 or tiradas[1][0] != N or tiradas[2][0] != B:
			return "Alea debe emitir una vez al empezar cada turno"
	return "bien" if caras > 0 and cruces > 0 else "caras %d, cruces %d" % [caras, cruces]


func prueba_tandem_conatus() -> String:
	var t := _tablero()
	var c := _combate(t, ["tandem_conatus"])
	return "bien" if c.turno.extras == 1 else "extras %d con solo el rey" % c.turno.extras


func prueba_vindicta() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(0, 2), "torre", N)
	t.colocar(Vector2i(7, 6), "alfil", B)
	var c := _combate(t, ["vindicta"])
	var emblemas: Array[Vector2i] = []
	c.gambit_salta.connect(func(id: String, quien: String, casillas: Array[Vector2i]) -> void:
		if quien == B and id == "vindicta":
			emblemas.append_array(casillas))
	c.terminar_turno()
	c.jugar(Vector2i(0, 2), Vector2i(0, 6))
	if c.turno.bando != B:
		c.terminar_turno()
	if c.turno.extras != 1:
		return "extras %d" % c.turno.extras
	return "bien" if emblemas == [t.rey_de(B)] else "el emblema no sale sobre el rey"


func prueba_sacro_veta_la_casilla() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(0, 2), "caballo", N)
	t.colocar(Vector2i(2, 1), "caballo", N)   # podria ir a (0,2)... no: a (1,3), (0,2)? (2,1)->(0,2) si
	var c := _combate(t, ["sacro"])
	c.jugar(Vector2i(0, 6), Vector2i(0, 2))
	if c.turno.bando != N:
		c.terminar_turno()
	if Vector2i(0, 2) in c.jugadas(Vector2i(2, 1)):
		return "el rival puede pisarla"
	c.terminar_turno()
	return "bien" if t.vetadas.is_empty() else "la veta dura de mas"


func prueba_sanguis_y_vulnus() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(0, 2), "caballo", N)
	var al_lado: Pieza = t.colocar(Vector2i(1, 2), "alfil", N)
	var c := _combate(t, ["sanguis", "vulnus"])
	c.jugar(Vector2i(0, 6), Vector2i(0, 2))
	if not al_lado.sangra:
		return "no sangra"
	Cartas.curar(t, al_lado)
	return "bien" if al_lado.sangra and al_lado.veneno > 0 else "se cura con Vulnus"


func prueba_instabilis_y_exitum() -> String:
	var cae_instabilis: int = 0
	for semilla: int in 12:
		var t := _tablero()
		t.colocar(Vector2i(0, 6), "torre", B)
		t.colocar(Vector2i(0, 2), "caballo", N)
		var c := _combate(t, [], ["instabilis", "exitum"], semilla)
		c.jugar(Vector2i(0, 6), Vector2i(0, 2))
		if not t.hay_pieza(Vector2i(0, 2)):
			cae_instabilis += 1
	return "bien" if cae_instabilis > 0 and cae_instabilis < 12 else "cae %d de 12" % cae_instabilis


func prueba_fulgur_da_extras() -> String:
	var dados: int = 0
	for semilla: int in 10:
		var t := _tablero()
		t.colocar(Vector2i(0, 6), "torre", B)
		t.colocar(Vector2i(0, 2), "caballo", N)
		var c := _combate(t, ["fulgur"], [], semilla)
		c.jugar(Vector2i(0, 6), Vector2i(0, 2))
		if int(c.fulgur[B]) > 0:
			dados += 1
	return "bien" if dados > 0 and dados < 10 else "da %d de 10" % dados


func prueba_meteor_rompe_una_casilla() -> String:
	var t := _tablero()
	var c := _combate(t, ["meteor"])
	for i: int in 5:
		_vuelta(c)
	var rotas: int = 0
	for y: int in 8:
		for x: int in 8:
			if t.esta_bloqueada(Vector2i(x, y)):
				rotas += 1
	if rotas != 1 or t.crateres.size() != 1:
		return "debe quedar un solo cráter"
	var casilla: Vector2i = t.crateres.keys()[0]
	if t.transitable(casilla):
		return "el cráter sigue siendo transitable"
	var datos: Dictionary = CombateGuardado.guardar(c, IARival.new(), null)
	var guardado: Combate = CombateGuardado.cargar(datos)["combate"]
	return "bien" if guardado.tablero.crateres == t.crateres else "el cráter se pierde al reanudar"


func prueba_gelu_y_toxicum_no_tocan_lo_tuyo() -> String:
	var t := _tablero()
	var mias: Array[Pieza] = []
	for x: int in 8:
		if x != 4:
			mias.append(t.colocar(Vector2i(x, 6), "peon", B))
	var c := _combate(t, ["gelu", "toxicum"])
	var toxicas: Array[Vector2i] = []
	c.gambit_salta.connect(func(id: String, quien: String, casillas: Array[Vector2i]) -> void:
		if quien == B and id == "toxicum":
			toxicas.append_array(casillas))
	for i: int in 5:
		_vuelta(c)
	for p: Pieza in mias:
		if p.congelada > 0 or p.veneno > 0:
			return "toca una pieza propia"
	return "bien" if toxicas.size() == Gambits.TOXICUM_CASILLAS else "no se marcan las casillas vacías"


func prueba_gelu_inmoviliza_durante_el_turno_rival() -> String:
	var t := _tablero()
	# Solo cuatro casillas elegibles, para no depender de una semilla.
	var sitio := Vector2i(1, 1)
	var torre := t.colocar(sitio, "torre", N)
	var inmune := t.colocar(Vector2i(2, 1), "peon", N)
	inmune.inmune = true
	for y: int in 8:
		for x: int in 8:
			var q := Vector2i(x, y)
			if not t.hay_pieza(q) and q not in [Vector2i(1, 2), Vector2i(2, 2)]:
				t.bloquear(q)
	var c := Combate.new(t)
	c.poner_gambits(B, ["gelu"])
	var vistas: Array[int] = []
	c.gambit_salta.connect(func(id: String, _b: String, casillas: Array[Vector2i]) -> void:
		if id == "gelu" and sitio in casillas:
			vistas.append(torre.congelada))
	for i: int in 3:
		Gambits.al_empezar_turno(c, B)
	if vistas != [1] or inmune.congelada != 0:
		return "Gelu debe mostrar la congelación y respetar la inmunidad"
	Habilidades.al_acabar_turno(c, B)
	c.turno.bando = N
	if Habilidades.puede_actuar(c, torre):
		return "la torre helada puede actuar"
	Habilidades.al_acabar_turno(c, N)
	return "bien" if Habilidades.puede_actuar(c, torre) else "la torre sigue helada"


func prueba_turbatio_baraja_al_rival() -> String:
	var t := _tablero()
	var antes: Array[String] = []
	for x: int in 8:
		t.colocar(Vector2i(x, 2), ["peon", "torre", "alfil", "caballo"][x % 4], N)
	for x: int in 8:
		antes.append(t.pieza_en(Vector2i(x, 2)).tipo)
	var c := _combate(t, ["turbatio"])
	for i: int in 4:
		_vuelta(c)
	var despues: Array[String] = []
	for x: int in 8:
		despues.append(t.pieza_en(Vector2i(x, 2)).tipo)
	return "bien" if antes != despues else "no ha barajado"


func prueba_tabula_possesum_hace_algo() -> String:
	var t := _tablero()
	for x: int in 3:
		t.colocar(Vector2i(x, 2), "peon", N)
	var c := _combate(t, ["tabula_possesum"])
	c.cementerio[B] = ["torre"]
	_vuelta(c)
	_vuelta(c)
	var come: bool = t.casillas_de(N).size() < 4
	var revive: bool = (c.cementerio[B] as Array).is_empty()
	var veta: bool = not (t.vetadas.get(N, []) as Array).is_empty()
	return "bien" if come or revive or veta else "no hace nada"


# Lo que se dibuja en el tablero: cada gambit dice que hace y en que casillas.
func prueba_los_gambits_avisan_a_la_vista() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(0, 3), "alfil", N)
	var c := _combate(t, ["mercenarius", "sacro"], ["vidua"])
	var vistos: Array = []
	c.gambit_salta.connect(func(efecto: String, bando: String, casillas: Array[Vector2i]) -> void: vistos.append([efecto, bando, casillas]))
	c.jugar(Vector2i(0, 6), Vector2i(0, 3))
	var sitio: Array[Vector2i] = [Vector2i(0, 3)]
	var esperados: Array = [["vidua", N, sitio], ["mercenarius", B, sitio], ["sacro", B, sitio]]
	return "bien" if vistos == esperados else "avisan %s" % [vistos]


# La devuelta sale donde se puede desplegar esa pieza, y solo una vez.
func prueba_tabula_devuelve_la_caida() -> String:
	var t := _tablero()
	for x: int in 8:
		for y: int in range(1, 7):
			t.bloquear(Vector2i(x, y))
	var c := _combate(t, ["tabula_possesum"])
	c.cementerio[B] = ["torre"]
	var sitios: Array[Vector2i] = []
	c.gambit_salta.connect(func(efecto: String, _b: String, casillas: Array[Vector2i]) -> void:
		if efecto == "tabula_revive":
			sitios.append_array(casillas))
	for i: int in 30:
		if sitios.is_empty():
			_vuelta(c)
	if sitios.size() != 1:
		return "devuelve %d" % sitios.size()
	var p: Pieza = t.pieza_en(sitios[0])
	if p == null or p.tipo != "torre" or p.bando != B:
		return "no esta en su casilla"
	return "bien" if (c.cementerio[B] as Array).is_empty() else "sigue en el cementerio"


func prueba_rex_moritur() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "baby_alfil", B)
	t.colocar(Vector2i(4, 3), "torre", N)
	var c := _combate(t, ["rex_moritur"])
	if Movimientos.en_jaque(t, B):
		return "con Rex no hay jaque"
	c.terminar_turno()
	if not Vector2i(4, 7) in c.jugadas(Vector2i(4, 3)):
		return "el rey no se puede comer"
	c.jugar(Vector2i(4, 3), Vector2i(4, 7))
	if c.acabado:
		return "pierde al caer el rey"
	if c.turno.bando != B:
		c.terminar_turno()
	if t.pieza_en(Vector2i(0, 6)).tipo == "baby_alfil":
		return "no suben de nivel"
	if c.turno.extras < 1:
		return "sin movimiento extra"
	t.capturar(Vector2i(0, 6))
	c.terminar_turno()
	return "bien" if c.acabado and c.ganador == N else "sigue sin piezas"


func prueba_el_rival_se_come_un_rey_rex() -> String:
	var t := _tablero()
	t.colocar(Vector2i(0, 6), "torre", B)
	t.colocar(Vector2i(4, 3), "torre", N)
	t.colocar(Vector2i(7, 1), "peon", N)
	var c := _combate(t, ["rex_moritur"])
	var ia := IARival.new(IARival.Dificultad.DIFICIL, 2)
	c.terminar_turno()
	ia.jugar_turno(c)
	return "bien" if t.rey_de(B) == Vector2i(-1, -1) else "no se lo come"
