extends RefCounted

const Motivos := preload("res://src/combate/motivos_cartas.gd")
const Hechizo := preload("res://src/combate/fx_hechizo.gd")
const ESCENA := preload("res://src/combate/combate.tscn")
const B := Bando.BLANCAS
const N := Bando.NEGRAS
const SIN := Vector2i(-1, -1)


# Deja libre la zona de despliegue. Añade solo las piezas y estados necesarios
# para que el efecto de la carta sea observable.
func preparar(esc: CombateEscena, id: String) -> void:
	var t := TableroEstado.new()
	t.colocar(Vector2i(3, 6), "rey", B)
	t.colocar(Vector2i(4, 1), "rey", N)
	t.colocar(Vector2i(2, 4), "caballo", B)
	t.colocar(Vector2i(2, 5), "peon", B)
	t.colocar(Vector2i(5, 5), "torre", B)
	t.colocar(Vector2i(2, 3), "peon", N)
	t.colocar(Vector2i(3, 3), "alfil", N)
	t.colocar(Vector2i(5, 3), "caballo", N)
	t.colocar(Vector2i(5, 1), "peon", N)
	var especial: String = {
		"sentido_aracnido": "arana", "hilos_tensos": "marionetista",
		"infiltracion_del_alfil": "alfil", "mejora_de_pegaso": "pegaso",
		"mejora_de_torre_bastion": "torre_bastion", "fiebre_del_arconte": "reina",
		"lobo_alfa": "lobo", "dominio_imperial": "emperador",
		"rosas_con_espinas": "rosa_de_los_vientos", "nigromancia": "bruja",
		"tiron_de_cadena": "grillete",
	}.get(id, "")
	if especial != "":
		t.colocar(Vector2i(5, 4), especial, B)
	if id in ["marcha_forzada", "peon_rapido"]:
		t.colocar(Vector2i(1, 5), "peon", B)
	if id == "tiron_de_cadena":
		t.pieza_en(Vector2i(5, 4)).presa = t.pieza_en(Vector2i(5, 3))
	if id == "contagio":
		t.pieza_en(Vector2i(2, 3)).veneno = 3
	if id.begins_with("cura"):
		t.pieza_en(Vector2i(2, 4)).veneno = 2
		t.pieza_en(Vector2i(2, 5)).congelada = 2
	esc.nueva_partida(t)
	var c := esc.combate
	c.azar.seed = 39
	c.cementerio[B] = ["alfil", "lobo", "torre"]
	c.ultima_movida[N] = t.pieza_en(Vector2i(3, 3))
	c.economia.guardar_carta(B, id)


func lanzar(c: Combate) -> bool:
	var primeras := c.objetivos_carta(0)
	var primera := SIN if primeras.is_empty() else primeras[0]
	var segundas := c.objetivos_carta2(0, primera) if primera != SIN else ([] as Array[Vector2i])
	return c.usar_carta(0, primera, SIN if segundas.is_empty() else segundas[0])


# Comprueba los objetivos reales, incluso si hay partículas de otras acciones.
func _objetivos_correctos(esc: CombateEscena, id: String, previos: int) -> bool:
	var esperados: Array[Vector2i] = []
	match id:
		"contagio":
			esperados.append(Vector2i(3, 3))
		"marcha_forzada":
			esperados.append(Vector2i(1, 4))
		"marea_roja":
			esperados.assign([Vector2i(2, 3), Vector2i(3, 3), Vector2i(5, 3), Vector2i(5, 1)])
		"ventisca":
			var fila := -1
			for q: Vector2i in esc.combate.tablero.casillas_de(N):
				if esc.combate.tablero.pieza_en(q).congelada > 0:
					fila = q.y
					break
			for x: int in esc.combate.tablero.ancho:
				esperados.append(Vector2i(x, fila))
		_:
			return true
	var capa := esc.tablero.capa_fx
	for i: int in range(previos, capa.get_child_count()):
		var nodo := capa.get_child(i)
		if nodo is Hechizo:
			var sitio := Vector2i(nodo.position / TableroVista.LADO)
			if sitio not in esperados:
				return false
			esperados.erase(sitio)
	return esperados.is_empty()


func prueba_efecto_y_sonido_de_cada_carta() -> String:
	var indice := Sonido.montar_indice("res://assets/audio/sfx")
	var errores: Array[String] = []
	var esc: CombateEscena = ESCENA.instantiate()
	esc.rival_al_azar = false
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	for id: String in Catalogo.todos("cartas"):
		var ficha: Array = Motivos.CARTAS.get(id, [])
		if ficha.is_empty() or not Motivos.COLORES.has(ficha[0]) or not Motivos.ICONOS.has(ficha[1]):
			errores.append(id + " sin motivo")
			continue
		var sonido := "hechizo_" + id
		if not indice.has(sonido) or not load(indice[sonido][0]) is AudioStream:
			errores.append(id + " sin audio")
		preparar(esc, id)
		var previos := esc.tablero.capa_fx.get_child_count()
		Sonido.pedidos.clear()
		if not lanzar(esc.combate):
			errores.append(id + " no se pudo jugar")
		elif sonido not in Sonido.pedidos or esc.tablero.capa_fx.get_child_count() <= previos:
			errores.append(id + " sin respuesta audiovisual")
		elif not _objetivos_correctos(esc, id, previos):
			errores.append(id + " con animación en casillas incorrectas")
	esc.free()
	return "bien" if errores.is_empty() else ", ".join(errores)
