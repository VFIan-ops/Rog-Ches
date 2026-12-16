extends RefCounted

# El sonido (fase 9a). Sin el autoload no suena nada, pero Sonido apunta lo
# que se pide (Sonido.pedidos) y eso es lo que se mira.

const ESCENA := preload("res://src/combate/combate.tscn")

# Todo lo que el juego pide. Si se renombra un fichero, esto avisa.
const USADOS: Array[String] = ["seleccionar", "mover", "capturar", "coronar", "comprar",
	"comprar_rara", "comprar_epica", "comprar_legendaria", "carta", "carta_rara", "carta_epica",
	"carta_legendaria", "cambiar_tienda", "abrir_sobre", "monedas", "tormenta", "meteorito",
	"premio", "desbloquear", "jefe_vencido", "guia", "jaque_dado", "jaque_recibido", "boton",
	"error", "pestana", "volver", "encima", "desplegar_comun", "desplegar_rara", "desplegar_epica",
	"desplegar_legendaria", "comprar_sobre_comun", "comprar_sobre_rara", "comprar_sobre_epica",
	"comprar_sobre_legendaria", "mision", "susurro", "latigazo", "galope", "cerrojo",
	"tambor_horda", "dado_rodar", "moneda_lanzar", "moneda_caer", "desplegar_mapa"]


func _montar(montaje: TableroEstado) -> CombateEscena:
	var esc: CombateEscena = ESCENA.instantiate()
	esc.rival_al_azar = false
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	esc.nueva_partida(montaje)
	Sonido.pedidos.clear()
	return esc


func prueba_estan_todos_los_sonidos() -> String:
	var idx: Dictionary = Sonido.montar_indice("res://assets/audio/sfx")
	for n: String in USADOS + GambitsVista.SONIDOS.values() + [
			"gambit_dispersion", "gambit_reunion"]:
		if not idx.has(n):
			return "falta el sonido %s" % n
		for ruta: String in idx[n]:
			var pista := load(ruta) as AudioStream
			if pista == null or pista.get_length() <= 0.0:
				return "%s no carga" % ruta
	if (idx["mover"] as Array).size() != 2 or (idx["tormenta"] as Array).size() != 8:
		return "los numerados no se juntan: %s" % [idx.keys()]
	return "bien"


func prueba_mover_y_capturar_suenan() -> String:
	var t := TableroEstado.new(8, 8)
	t.colocar(Vector2i(3, 7), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(0, 7), "torre", Bando.BLANCAS)
	t.colocar(Vector2i(0, 2), "caballo", Bando.NEGRAS)
	t.colocar(Vector2i(7, 0), "rey", Bando.NEGRAS)
	var esc := _montar(t)
	var motivo: String = "bien"
	esc.tablero.pulsar(Vector2i(0, 7))
	if Sonido.ultimo() != "seleccionar":
		motivo = "seleccionar no suena (%s)" % Sonido.ultimo()
	else:
		esc.tablero.pulsar(Vector2i(0, 2))
		if not "capturar" in Sonido.pedidos:
			motivo = "capturar no suena: %s" % [Sonido.pedidos]
		else:
			if esc.combate.turno.bando == Bando.BLANCAS:
				esc.combate.terminar_turno()   # ahora las negras (a dos)
			Sonido.pedidos.clear()
			esc.combate.jugar(Vector2i(7, 0), Vector2i(7, 1))
			if Sonido.ultimo() != "mover":
				motivo = "mover no suena: %s" % [Sonido.pedidos]
	esc.free()
	return motivo


func prueba_jaque_dado_y_desplegar() -> String:
	var t := TableroEstado.new(8, 8)
	t.colocar(Vector2i(3, 7), "rey", Bando.BLANCAS)
	t.colocar(Vector2i(0, 7), "torre", Bando.BLANCAS)
	t.colocar(Vector2i(7, 0), "rey", Bando.NEGRAS)
	var esc := _montar(t)
	var motivo: String = "bien"
	esc.combate.jugar(Vector2i(0, 7), Vector2i(0, 0))
	if not "jaque_dado" in Sonido.pedidos:
		motivo = "el jaque no suena: %s" % [Sonido.pedidos]
	esc.free()
	# desplegar, con la rareza de la pieza
	esc = _montar(Montajes.inicio())
	esc.combate.economia.inventario[Bando.BLANCAS].append("caballo")
	var sitio: Array[Vector2i] = Economia.casillas_despliegue(esc.combate.tablero, Bando.BLANCAS, "caballo")
	esc.combate.desplegar(0, sitio[0])
	var esperado: String = "desplegar_" + Catalogo.pieza("caballo").rareza
	if motivo == "bien" and Sonido.ultimo() != esperado:
		motivo = "desplegar suena %s y no %s" % [Sonido.ultimo(), esperado]
	esc.free()
	return motivo


func prueba_comprar_y_error_en_la_tienda() -> String:
	var esc := _montar(Montajes.inicio())
	var motivo: String = "bien"
	var tienda: PanelTienda = esc.tienda
	var c: Combate = esc.combate
	c.economia.ganar(Bando.BLANCAS, 100)
	var i: int = -1
	for h: int in c.tienda.huecos.size():
		if c.tienda.huecos[h] != "" and c.tienda.precio(h) <= int(c.economia.oro[Bando.BLANCAS]):
			i = h
	if i < 0:
		motivo = "no hay nada que comprar con el oro de salida"
	else:
		var r: String = Catalogo.pieza(c.tienda.huecos[i]).rareza
		tienda._comprar(i)
		var esperado: String = "comprar" if r == Rareza.COMUN else "comprar_" + r
		if Sonido.ultimo() != esperado:
			motivo = "comprar suena %s y no %s" % [Sonido.ultimo(), esperado]
		else:
			c.economia.oro[Bando.BLANCAS] = 0
			tienda._cambiar()
			if Sonido.ultimo() != "error":
				motivo = "sin oro no suena el error (%s)" % Sonido.ultimo()
	esc.free()
	return motivo


func prueba_botones_suenan() -> String:
	if Ui.sonido_de_boton("Volver") != "volver" or Ui.sonido_de_boton("Pestana_carta") != "pestana" or Ui.sonido_de_boton("Jugar") != "boton":
		return "sonido_de_boton no reparte bien"
	Sonido.pedidos.clear()
	var b := Ui.boton("X", func() -> void: pass, "Jugar")
	b.pressed.emit()
	var ok: bool = Sonido.ultimo() == "boton"
	b.free()
	return "bien" if ok else "pulsar un boton no suena"


# ------------------------------------------------------------ musica

func prueba_estan_todas_las_musicas() -> String:
	var m: Dictionary = Sonido.montar_indice("res://assets/audio/musica")
	for n: String in ["menu", "encrucijada", "encrucijada_jefe", "coleccion", "tienda", "combate", "tormenta", "jefe", "victoria"]:
		if not m.has(n):
			return "falta la musica %s" % n
	if (m["combate"] as Array).size() != 3 or (m["jefe"] as Array).size() != 4:
		return "los trozos no se juntan"
	var c: Dictionary = Sonido.montar_indice("res://assets/audio/cortinillas")
	for n: String in ["victoria", "victoria_jefe", "derrota"]:
		if not c.has(n) or not load(String(c[n][0])) is AudioStream:
			return "falta la cortinilla %s" % n
	return "bien"


func prueba_cada_pantalla_pide_su_musica() -> String:
	Progreso.reiniciar()
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	var menu: Node = (load("res://src/menus/menu_principal.tscn") as PackedScene).instantiate()
	arbol.root.add_child(menu)
	var motivo: String = "bien" if Sonido.musica_actual == "menu" else "el menu pide %s" % Sonido.musica_actual
	menu.free()
	var col: Node = (load("res://src/menus/coleccion.tscn") as PackedScene).instantiate()
	arbol.root.add_child(col)
	if motivo == "bien" and Sonido.musica_actual != "coleccion":
		motivo = "la coleccion pide %s" % Sonido.musica_actual
	col.free()
	var run := EstadoRun.nueva("estandar", 3)
	if motivo == "bien" and (Encrucijada.musica_de(run, true) != "tienda" or Encrucijada.musica_de(run, false) != "encrucijada"):
		motivo = "la Encrucijada no reparte bien su musica"
	run.combates = EstadoRun.COMBATES_ANTES_PRIMER_JEFE
	if motivo == "bien" and run.toca_jefe() and Encrucijada.musica_de(run, false) != "encrucijada_jefe":
		motivo = "con el jefe delante no cambia la musica"
	Progreso.reiniciar()
	return motivo


func prueba_combate_tormenta_y_final() -> String:
	var esc := _montar(Montajes.inicio())
	var motivo: String = "bien"
	if Sonido.musica_actual != "combate":
		motivo = "el combate pide %s" % Sonido.musica_actual
	else:
		esc.combate.tormenta.aviso.emit(1)
		if Sonido.musica_actual != "tormenta":
			motivo = "la tormenta no cambia la musica"
		else:
			esc._al_terminar(Bando.BLANCAS, Combate.MOTIVO_MATE)
			if Sonido.cortinilla_ultima != "victoria" or Sonido.musica_actual != "victoria":
				motivo = "ganar no suena a victoria (%s, %s)" % [Sonido.cortinilla_ultima, Sonido.musica_actual]
	esc.free()
	esc = _montar(Montajes.inicio())
	esc.rival_al_azar = true
	esc.tablero.bandos_humanos.assign([Bando.BLANCAS])
	esc._al_terminar(Bando.NEGRAS, Combate.MOTIVO_MATE)
	if motivo == "bien" and (Sonido.cortinilla_ultima != "derrota" or Sonido.musica_actual != ""):
		motivo = "perder no suena a derrota"
	esc.free()
	return motivo


func prueba_opciones_tienen_los_dos_volumenes() -> String:
	var p := PanelOpciones.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	var ok: bool = p.find_child("VolumenMusica", true, false) != null and p.find_child("VolumenEfectos", true, false) != null
	p.free()
	return "bien" if ok else "faltan los deslizadores de volumen"
