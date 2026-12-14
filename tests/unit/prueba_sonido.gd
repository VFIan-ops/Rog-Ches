extends RefCounted

# El sonido (fase 9a). Sin el autoload no suena nada, pero Sonido apunta lo
# que se pide (Sonido.pedidos) y eso es lo que se mira.

const ESCENA := preload("res://src/combate/combate.tscn")

# Todo lo que el juego pide. Si se renombra un fichero, esto avisa.
const USADOS: Array[String] = ["seleccionar", "mover", "capturar", "coronar", "comprar",
	"comprar_rara", "comprar_epica", "comprar_legendaria", "carta", "carta_rara", "carta_epica",
	"carta_legendaria", "cambiar_tienda", "abrir_sobre", "monedas", "tormenta", "meteorito",
	"premio", "desbloquear", "jefe_vencido", "guia", "jaque_dado", "jaque_recibido", "boton",
	"error", "pestana", "volver", "desplegar_comun", "desplegar_rara", "desplegar_epica",
	"desplegar_legendaria", "comprar_sobre_comun", "comprar_sobre_rara", "comprar_sobre_epica",
	"comprar_sobre_legendaria"]


func _montar(montaje: TableroEstado) -> CombateEscena:
	var esc: CombateEscena = ESCENA.instantiate()
	esc.rival_al_azar = false
	(Engine.get_main_loop() as SceneTree).root.add_child(esc)
	esc.nueva_partida(montaje)
	Sonido.pedidos.clear()
	return esc


func prueba_estan_todos_los_sonidos() -> String:
	var idx: Dictionary = Sonido.montar_indice("res://assets/audio/sfx")
	for n: String in USADOS:
		if not idx.has(n):
			return "falta el sonido %s" % n
		for ruta: String in idx[n]:
			if not load(ruta) is AudioStream:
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
