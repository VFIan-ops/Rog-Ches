class_name Tutorial
extends Node

# =========================================================
#  EL TUTORIAL: seis lecciones cortas sobre un combate de verdad
#  (combate.tscn en modo_tutorial: el rival no hace nada). En una placa
#  encima de la ficha se dice el paso y lo que hay que hacer; en cuanto se
#  cumple sale "¡BIEN!" y se pasa a la siguiente.
#
#  Cada leccion: texto, montaje (null = sigue la misma partida) y una
#  comprobacion sobre el estado del combate (cumplida()), estatica para
#  poder probarla sin pantalla.
#
#  Tras el mate guiado: practica de 6x6, eleccion de gambit y un combate
#  contra el rey estandar. Se guarda la etapa alcanzada la primera vez.
#  En la leccion de comprar se da oro de sobra (ORO_EXTRA).
# =========================================================

const COMBATE := "res://src/combate/combate.tscn"
const MENU := "res://src/menus/menu_principal.tscn"
const ENCRUCIJADA := "res://src/run/encrucijada.tscn"
const PIEZAS_TIENDA: Array[String] = ["peon", "caballo", "alfil"]
const ORO_EXTRA := 80
const ESPERA := 1.3   # lo que dura el "¡BIEN!" antes del paso siguiente
const GAMBITS_INICIALES: Array[String] = ["candidum", "nigrum"]
enum Etapa { LECCIONES, PRACTICA, ELECCION, JEFE, FINAL }

# El orden de las lecciones; el texto de cada una esta en TEXTOS.
const LECCIONES: Array[String] = ["rey", "comprar", "desplegar", "infanteria", "capturar", "mate"]
const TEXTOS := {
	"rey": "EMPIEZAS SOLO CON TU REY, ABAJO. PULSA SOBRE ÉL Y MUÉVELO A UNA CASILLA MARCADA.",
	"comprar": "TODO LO DEMÁS SE COMPRA CON ORO. PULSA UNA PIEZA DE LA TIENDA (ARRIBA A LA DERECHA) PARA COMPRARLA.",
	"desplegar": "LO COMPRADO VA A TU INVENTARIO, BAJO EL TABLERO. ÁBRELO Y ARRASTRA LA PIEZA A UNA CASILLA JUNTO A TU REY, O PULSA LA PIEZA Y LUEGO LA CASILLA.",
	"infanteria": "CADA TURNO TIENES UN MOVIMIENTO NORMAL Y OTRO DE INFANTERÍA, SOLO PARA PIEZAS COMUNES COMO EL PEÓN. MUEVE EL PEÓN Y TAMBIÉN EL REY.",
	"capturar": "PARA CAPTURAR, MUEVE A LA CASILLA DE UNA PIEZA RIVAL. CÓMETE EL CABALLO NEGRO CON TU TORRE.",
	"mate": "GANAS CON JAQUE MATE: EL REY RIVAL ATACADO Y SIN ESCAPATORIA. DA MATE CON TU REINA.",
}


# El tablero con el que empieza cada leccion (null: sigue la partida).
static func montaje(id_leccion: String) -> TableroEstado:
	var t := TableroEstado.new(8, 8)
	match id_leccion:
		"rey":
			return Montajes.inicio()
		"infanteria":
			t.colocar(Vector2i(3, 7), "rey", Bando.BLANCAS)
			t.colocar(Vector2i(0, 6), "peon", Bando.BLANCAS)
			t.colocar(Vector2i(3, 0), "rey", Bando.NEGRAS)
		"capturar":
			t.colocar(Vector2i(3, 7), "rey", Bando.BLANCAS)
			t.colocar(Vector2i(0, 7), "torre", Bando.BLANCAS)
			t.colocar(Vector2i(0, 2), "caballo", Bando.NEGRAS)
			t.colocar(Vector2i(7, 0), "rey", Bando.NEGRAS)
		"mate":
			t.colocar(Vector2i(1, 2), "rey", Bando.BLANCAS)
			t.colocar(Vector2i(2, 6), "reina", Bando.BLANCAS)
			t.colocar(Vector2i(0, 0), "rey", Bando.NEGRAS)
		_:
			return null
	return t


# ¿Se ha hecho lo que pide la leccion?
static func cumplida(id_leccion: String, c: Combate) -> bool:
	var t: TableroEstado = c.tablero
	match id_leccion:
		"rey":
			return t.rey_de(Bando.BLANCAS) != Vector2i(3, 7)
		"comprar":
			return not c.economia.items(Bando.BLANCAS).is_empty() or _piezas_blancas(t) > 0
		"desplegar":
			return _piezas_blancas(t) > 0
		"infanteria":
			var peon: Pieza = t.pieza_en(Vector2i(0, 6))
			var peon_movido: bool = peon == null or peon.tipo != "peon"
			return peon_movido and t.rey_de(Bando.BLANCAS) != Vector2i(3, 7)
		"capturar":
			for cas: Vector2i in t.casillas_de(Bando.NEGRAS):
				if t.pieza_en(cas).tipo == "caballo":
					return false
			return true
		"mate":
			return c.acabado and c.ganador == Bando.BLANCAS
	return false


# Piezas blancas en el tablero sin contar el rey.
static func _piezas_blancas(t: TableroEstado) -> int:
	var n: int = 0
	for cas: Vector2i in t.casillas_de(Bando.BLANCAS):
		if t.pieza_en(cas).tipo != "rey":
			n += 1
	return n


var escena: CombateEscena
var paso: int = 0
var acabado: bool = false
var _esperando: bool = false
var _capa: Control
var _titulo: Label
var _texto: Label
var _final: Control = null
var etapa: Etapa = Etapa.LECCIONES
var _gambit: String = ""
var _primera_vez: bool


func _ready() -> void:
	if not Progreso.cargado:
		Progreso.cargar()
	_primera_vez = not Progreso.tutorial_hecho
	CombateEscena.forzar_libre = true
	escena = (load(COMBATE) as PackedScene).instantiate() as CombateEscena
	escena.modo_tutorial = true
	escena.piezas_tienda.assign(PIEZAS_TIENDA)
	add_child(escena)
	# fuera los desplegables de reyes y los huecos de gambits
	for n: Node in escena.hud.get_children():
		if n.name == "Reyes" or String(n.name).begins_with("Gambits_"):
			n.hide()
	# la leccion va en una placa encima de la ficha y debajo de las cartas y
	# los sobres que se abren en grande
	_capa = Control.new()
	_capa.name = "TutorialCapa"
	_capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.size = Disposicion.PANTALLA
	escena.hud.add_child(_capa)
	escena.hud.move_child(_capa, escena.carta_grande.get_index())
	var r: Rect2 = Disposicion.FICHA
	var placa: Control = ArteCombate.placa_madera(r.size)
	placa.position = r.position
	_capa.add_child(placa)
	_titulo = _cartel(Rect2(r.position + Vector2(14, 10), Vector2(r.size.x - 28, 30)), 20)
	_texto = _cartel(Rect2(r.position + Vector2(14, 46), Vector2(r.size.x - 28, r.size.y - 58)), 16)
	_texto.add_theme_color_override("font_color", ArteCombate.CREMA)
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if _primera_vez and Progreso.tutorial_etapa == "practica":
		_practicar()
	elif _primera_vez and Progreso.tutorial_etapa == "eleccion":
		_elegir_gambit()
	elif _primera_vez and Progreso.tutorial_etapa == "jefe" and Progreso.gambit_tutorial in GAMBITS_INICIALES:
		_gambit = Progreso.gambit_tutorial
		_presentar_jefe()
	else:
		empezar_leccion(0)


func _cartel(caja: Rect2, tam: int) -> Label:
	var l := Ui.texto("", tam, Ui.ORO, true)
	l.position = caja.position
	l.size = caja.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(l)
	return l


func leccion() -> String:
	return LECCIONES[paso]


func empezar_leccion(i: int) -> void:
	paso = i
	_esperando = false
	var m: TableroEstado = montaje(leccion())
	if m != null:
		escena.nueva_partida(m)
	if leccion() == "comprar":
		escena.combate.economia.ganar(Bando.BLANCAS, ORO_EXTRA)
		escena.hud.refrescar()
	_titulo.text = tr("TUTORIAL - PASO %d DE %d") % [paso + 1, LECCIONES.size()]
	_texto.text = tr(TEXTOS[leccion()])


func _process(_d: float) -> void:
	if acabado or _esperando or escena == null or escena.combate == null:
		return
	if etapa == Etapa.PRACTICA or etapa == Etapa.JEFE:
		if escena.combate.acabado and not is_instance_valid(_final):
			_resultado_del_combate()
		return
	if etapa != Etapa.LECCIONES:
		return
	if cumplida(leccion(), escena.combate):
		superada()


# La leccion en curso esta hecha: "¡BIEN!" y a la siguiente.
func superada() -> void:
	_esperando = true
	escena.hud.mensaje("¡BIEN!", ESPERA)
	await get_tree().create_timer(ESPERA, false).timeout
	if not is_inside_tree() or acabado:
		return
	siguiente()


func siguiente() -> void:
	if paso + 1 < LECCIONES.size():
		empezar_leccion(paso + 1)
	else:
		_practicar()


func _guardar_etapa(id: String) -> void:
	if _primera_vez:
		Progreso.tutorial_etapa = id
		Progreso.guardar()


func _practicar() -> void:
	etapa = Etapa.PRACTICA
	_guardar_etapa("practica")
	var t: TableroEstado = Montajes.campo({"lado": 6})
	t.colocar(Vector2i(0, 3), "torre", Bando.BLANCAS)
	t.colocar(Vector2i(1, 3), "torre", Bando.BLANCAS)
	_abrir_combate(t, "", true)
	escena.combate.tienda.mazo.assign(["moneda_antigua", "peon_rapido"])
	escena.combate.tienda.sobres[0] = "starter_pack"
	escena.combate.tienda.escaparate_cambiado.emit()
	_titulo.text = tr("PRÁCTICA 6×6")
	_texto.text = tr("USA LAS DOS TORRES PARA DAR MATE. PUEDES ABRIR EL SOBRE INICIAL PARA PROBAR LAS CARTAS.")


func _elegir_gambit() -> void:
	etapa = Etapa.ELECCION
	_guardar_etapa("eleccion")
	var caja: VBoxContainer = _cartel_central("ELIGE TU PRIMER GAMBIT")
	for id: String in GAMBITS_INICIALES:
		var def: GambitDef = Catalogo.gambit(id)
		_boton_central(caja, def.nombre, _confirmar_gambit.bind(id), "Gambit_" + id)
		var descripcion: Label = Ui.texto(def.descripcion, 18, Ui.CREMA, true)
		descripcion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caja.add_child(descripcion)


func _confirmar_gambit(id: String) -> void:
	if etapa != Etapa.ELECCION or not id in GAMBITS_INICIALES:
		return
	_gambit = id
	if _primera_vez:
		Progreso.gambit_tutorial = id
	_presentar_jefe()


func _presentar_jefe() -> void:
	etapa = Etapa.JEFE
	_guardar_etapa("jefe")
	var caja: VBoxContainer = _cartel_central("JEFE DEL TUTORIAL")
	caja.add_child(Ui.texto("EL REY ESTÁNDAR", 30, Ui.CREMA, true))
	caja.add_child(Ui.texto("EL RIVAL YA COMPRA, DESPLIEGA Y MUEVE SUS PIEZAS.", 18, Ui.CREMA, true))
	var gambit: String = tr("GAMBIT ACTIVO: %s") % Catalogo.gambit(_gambit).nombre
	caja.add_child(Ui.texto(gambit, 18, Ui.CREMA, true))
	_boton_central(caja, "LUCHAR CONTRA EL JEFE", _luchar_jefe, "Luchar")


func _luchar_jefe() -> void:
	_abrir_combate(Montajes.inicio(), _gambit, false)
	_titulo.text = tr("JEFE DEL TUTORIAL")
	_texto.text = tr("COMPRA Y DESPLIEGA PIEZAS. TU GAMBIT TE DA ORO SEGÚN DÓNDE ACABES EL TURNO.")


func _abrir_combate(t: TableroEstado, gambit: String, practica: bool) -> void:
	if is_instance_valid(_final):
		var capa: Node = _final.get_parent()
		remove_child(capa)
		capa.remove_from_group(Guia.GRUPO)
		capa.queue_free()
		_final = null
	_esperando = false
	escena.set_process_unhandled_input(true)
	escena.practica_tutorial = practica
	escena.rival_pasivo = false
	escena.gambit_tutorial = gambit
	escena.dificultad = IARival.Dificultad.FACIL
	escena.nueva_partida(t)


func _resultado_del_combate() -> void:
	if etapa == Etapa.JEFE:
		terminar()
	elif escena.combate.ganador == Bando.BLANCAS:
		_elegir_gambit()
	else:
		var caja: VBoxContainer = _cartel_central("REPITE LA PRÁCTICA")
		_boton_central(caja, "REPETIR", _practicar, "Repetir")


func terminar() -> void:
	acabado = true
	etapa = Etapa.FINAL
	Progreso.tutorial_hecho = true
	Progreso.tutorial_etapa = ""
	Progreso.guardar()
	var caja: VBoxContainer = _cartel_central("¡TUTORIAL COMPLETADO!")
	caja.add_child(Ui.texto("YA PUEDES EMPEZAR UNA RUN.", 18, Ui.CREMA, true))
	_boton_central(caja, "EMPEZAR UNA RUN", ir_a_la_run, "EmpezarRun")
	_boton_central(caja, "VOLVER AL MENÚ", salir_al_menu, "VolverMenu")


func _cartel_central(titulo: String) -> VBoxContainer:
	if is_instance_valid(_final):
		var capa: Node = _final.get_parent()
		remove_child(capa)
		capa.queue_free()
	escena.set_process_unhandled_input(false)
	_texto.text = ""
	_final = ColorRect.new()
	_final.name = "Fin"
	(_final as ColorRect).color = Color(0.05, 0.02, 0.03, 0.85)
	_final.set_anchors_preset(Control.PRESET_FULL_RECT)
	_final.mouse_filter = Control.MOUSE_FILTER_STOP
	var capa_fin := CanvasLayer.new()
	capa_fin.layer = 15
	capa_fin.add_to_group(Guia.GRUPO)
	add_child(capa_fin)
	capa_fin.add_child(_final)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 14)
	_final.add_child(caja)
	caja.add_child(Ui.texto(titulo, 40, Ui.ORO, true))
	return caja


func _boton_central(caja: VBoxContainer, titulo: String, accion: Callable, nombre: String) -> void:
	var b: Button = Ui.boton(titulo, accion, nombre)
	b.custom_minimum_size = Vector2(280, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caja.add_child(b)


func ir_a_la_run() -> void:
	get_tree().paused = false
	Ui.ir_a(self, ENCRUCIJADA)


func salir_al_menu() -> void:
	get_tree().paused = false
	Ui.ir_a(self, MENU)
