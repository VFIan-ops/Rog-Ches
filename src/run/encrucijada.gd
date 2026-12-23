class_name Encrucijada
extends Control

# =========================================================
#  LA RUN EN PANTALLA: decide que pantalla toca y hace lo que piden sus
#  botones. Cada pantalla es una clase aparte (Vista*) que solo monta y
#  llama aqui:
#
#    - VistaInicio: sin run, eliges rey y empiezas; al empezar, TU EQUIPO
#      INICIAL (la maquina sortea tus piezas y la caja trae tus cartas).
#    - VistaCamino: ELIGE TU CAMINO, los rivales sobre el mapa y el combate
#      a medias si cerraste en uno. Elegido el rival se va a la Coleccion a
#      preparar el combate y de ahi al combate.
#    - VistaJefe: cuando toca, el jefe se presenta en su sala.
#    - VistaPremio: la RECOMPENSA tras ganar.
#    - VistaTienda: la TIENDA DE MEDALLAS (entre runs y tras un jefe).
#    - VistaTablas: un combate en tablas, a pagar o dejarlo.
#    - VistaResumen: la run acabada, con su resumen.
#
#  Cada cambio deja el progreso guardado en disco.
# =========================================================

const COMBATE := "res://src/combate/combate.tscn"
const COLECCION := "res://src/menus/coleccion.tscn"
const BOTON_COLECCION := Rect2(908, 40, 48, 48)   # junto a las medallas
const BOTON_COLECCION_JEFE := Rect2(1088, 16, 48, 48)   # ahi no hay medallas: en la esquina
const MENU := "res://src/menus/menu_principal.tscn"

const TIPO := {"carta": ["CARTA", "CARTAS"], "pieza": ["PIEZA", "PIEZAS"], "gambit": ["GAMBIT", "GAMBITS"]}
const ADJ := {
	"comun": ["COMÚN", "COMUNES"], "rara": ["RARA", "RARAS"],
	"epica": ["ÉPICA", "ÉPICAS"], "legendaria": ["LEGENDARIA", "LEGENDARIAS"],
}
const COFRE := {"comun": "COFRE COMÚN", "rara": "COFRE RARO", "epica": "COFRE ÉPICO", "legendaria": "COFRE LEGENDARIO"}

static var rey_elegido: String = "estandar"
# El menu principal la abre directamente en la tienda de medallas.
static var abrir_en_tienda: bool = false
# El ultimo jefe que se ha presentado: la entrada y su cortinilla, una vez.
static var _presentado: String = ""

var viendo_tienda: bool = false
var viendo_sorteo: bool = false      # la run acaba de empezar: TU EQUIPO INICIAL
var confirmando_abandono: bool = false
var vista: Control


func _ready() -> void:
	if not Progreso.cargado:
		Progreso.cargar()
	viendo_tienda = abrir_en_tienda
	abrir_en_tienda = false
	refrescar()


# Esc: de la tienda a donde estabas, y de ahi al menu.
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		if viendo_tienda:
			cerrar_tienda()
		else:
			ir_al_menu()


func refrescar() -> void:
	Progreso.guardar()
	# Casi siempre se refresca desde un boton de la propia pantalla: liberarlo
	# a mitad de su senal 'pressed' puede tumbar el juego. Se saca del arbol
	# ya y se libera al acabar el fotograma.
	if vista != null:
		remove_child(vista)
		vista.queue_free()
	var run: EstadoRun = EstadoRun.actual
	var guia: String = "encrucijada"
	if viendo_tienda:
		vista = VistaTienda.new(self)
		guia = "tienda"
	elif run == null:
		vista = VistaInicio.new(self, false)
	elif not run.activa:
		vista = VistaResumen.new(self, run)
		guia = "derrota" if run.final == "derrota" else ""
	elif run.en_tablas:
		vista = VistaTablas.new(self, run)
		guia = "tablas"
	elif viendo_sorteo:
		vista = VistaInicio.new(self, true)
	elif not run.premio.is_empty():
		vista = VistaPremio.new(self, run)
		guia = "premio"
	elif run.toca_jefe() and run.rival.is_empty():
		vista = VistaJefe.new(self, run)
		guia = ""
	else:
		vista = VistaCamino.new(self, run)
	vista.name = "Vista"
	add_child(vista)
	var coleccion := BotonColeccion.new(BOTON_COLECCION_JEFE if vista is VistaJefe else BOTON_COLECCION, 7.0)
	coleccion.run = run
	coleccion.edita_equipo = run != null and run.partida.is_empty()
	vista.add_child(coleccion)
	if vista is VistaJefe and _presentado != run.jefe:
		_presentado = run.jefe
		(vista as VistaJefe).entrar()
		Sonido.cortinilla("jefe", musica_de(run, false))
	else:
		Sonido.musica(musica_de(run, viendo_tienda))
	Guia.mostrar(self, guia)


# La musica: la tienda tiene la suya, y cuando toca jefe suena otra.
static func musica_de(run: EstadoRun, tienda: bool) -> String:
	if tienda:
		return "tienda"
	if run != null and run.activa and run.premio.is_empty() and run.toca_jefe():
		return "encrucijada_jefe"
	return "encrucijada"


# ------------------------------------------------------------ acciones

func ir_al_menu() -> void:
	Ui.ir_a(self, MENU)


func elegir_rey(id: String) -> void:
	rey_elegido = id
	refrescar()


func empezar_run() -> void:
	EstadoRun.actual = EstadoRun.nueva(rey_elegido)
	if Progreso.tutorial_hecho and Catalogo.gambit(Progreso.gambit_tutorial) != null:
		EstadoRun.actual.anadir("gambit", Progreso.gambit_tutorial)
		EstadoRun.actual.equipados.append(Progreso.gambit_tutorial)
		Progreso.gambit_tutorial = ""
	_presentado = ""
	viendo_sorteo = true
	refrescar()


# Del equipo inicial al camino.
func continuar() -> void:
	viendo_sorteo = false
	refrescar()


# Desde el resumen: la run acabada se olvida y se elige rey otra vez.
func nueva_run() -> void:
	EstadoRun.actual = null
	refrescar()


func luchar(i: int) -> void:
	var run: EstadoRun = EstadoRun.actual
	if run != null and run.elegir(i):
		# con el rival ya en disco: no se puede huir de el cerrando
		Progreso.guardar()
		volver_al_combate()


# Antes del combate se prepara el equipo en la Coleccion; el que se quedo a
# medias sigue tal cual.
func volver_al_combate() -> void:
	if not EstadoRun.actual.partida.is_empty():
		Ui.ir_a(self, COMBATE)
		return
	Coleccion.preparando = true
	Coleccion.pestana = "pieza"
	Ui.ir_a(self, COLECCION)


# Su boton, en el pie del camino y en el del jefe.
func boton_abandonar(padre: Control, centro: Vector2) -> void:
	var b := ArteRun.boton(padre, "¿SEGURO? PULSA OTRA VEZ" if confirmando_abandono else "ABANDONAR RUN", abandonar, "Abandonar", centro, 270)
	if confirmando_abandono:
		b.add_theme_color_override("font_color", Color(1, 0.5, 0.45))


# Dos pulsaciones: la primera solo pregunta.
func abandonar() -> void:
	if not confirmando_abandono:
		confirmando_abandono = true
		refrescar()
		return
	confirmando_abandono = false
	if EstadoRun.actual != null:
		EstadoRun.actual.perder("abandono")
	refrescar()


func repetir_tablas() -> void:
	if EstadoRun.actual.pagar_tablas():
		Progreso.guardar()
		volver_al_combate()


func acabar_en_tablas() -> void:
	EstadoRun.actual.perder("tablas")
	refrescar()


func coger(elegidos: Array) -> void:
	var run: EstadoRun = EstadoRun.actual
	if run != null and run.cobrar(elegidos.duplicate()):
		Sonido.efecto("premio")
		refrescar()


func abrir_tienda() -> void:
	viendo_tienda = true
	refrescar()


func cerrar_tienda() -> void:
	viendo_tienda = false
	refrescar()


func comprar(i: int) -> void:
	if Progreso.comprar(i, EstadoRun.actual):
		Sonido.efecto("desbloquear")
		refrescar()


func cambiar_ofertas() -> void:
	if Progreso.cambiar_ofertas():
		refrescar()


# ------------------------------------------------------------ textos

# "CARTAS RARAS", "PIEZA EPICA", "GAMBITS"... como clave de traduccion entera
# (en ingles el adjetivo va delante).
static func cosa(tipo: String, rareza: String, plural: bool) -> String:
	var k: int = 1 if plural else 0
	var t: String = String(TIPO.get(tipo, ["", ""])[k])
	if tipo == "gambit" or rareza == "":
		return t
	return "%s %s" % [t, ADJ[rareza][k]]


# Lo que promete el premio de un rival, en una linea.
static func describir_premio(rec: Dictionary) -> String:
	var txt: String = premio_principal(rec)
	if int(rec.get("medallas", 0)) > 0:
		txt += "\n" + txt_medallas(int(rec["medallas"]), true)
	return txt


static func premio_principal(rec: Dictionary) -> String:
	if not rec.has("modo"):
		return TranslationServer.translate("SU REY")
	match String(rec["modo"]):
		"draft":
			return TranslationServer.translate("ELIGE %d DE %d") % [int(rec["elegir"]), int(rec["opciones"])] + " " + TranslationServer.translate(cosa(String(rec["tipo"]), String(rec["rareza"]), true))
		"directo":
			var n: int = int(rec["cuantas"])
			return "%d %s" % [n, TranslationServer.translate(cosa(String(rec["tipo"]), String(rec["rareza"]), n > 1))]
		"cofre":
			return TranslationServer.translate(COFRE[String(rec["rareza"])])
	return ""


# Justo despues de vencer a un jefe, que te ha dado. "" si no.
static func jefe_vencido(run: EstadoRun) -> String:
	if run == null or run.ultimo.is_empty() or String(run.ultimo["jefe"]) == "":
		return ""
	var aviso: String = Rivales.has_vencido_a(TranslationServer.translate(Catalogo.rey(String(run.ultimo["jefe"])).nombre))
	if String(run.ultimo["desbloqueado"]) != "":
		aviso += ". " + TranslationServer.translate("REY DESBLOQUEADO")
	if int(run.ultimo.get("medallas", 0)) > 0:
		aviso += ". " + txt_medallas(int(run.ultimo["medallas"]), true)
	return aviso


# "+1 MEDALLA", "3 MEDALLAS"...
static func txt_medallas(n: int, ganadas: bool) -> String:
	var clave: String = ("+%d MEDALLA" if ganadas else "%d MEDALLA") if n == 1 else ("+%d MEDALLAS" if ganadas else "%d MEDALLAS")
	return TranslationServer.translate(clave) % n


# ------------------------------------------------------------ reyes

# Por nivel y nombre, como el selector de la partida libre.
static func reyes_en_orden() -> Array[String]:
	var ids: Array[String] = []
	for id: String in Catalogo.todos("reyes"):
		ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ra: ReyDef = Catalogo.rey(a)
		var rb: ReyDef = Catalogo.rey(b)
		return ra.nivel < rb.nivel if ra.nivel != rb.nivel else ra.nombre < rb.nombre)
	return ids


static func textura_rey(id: String, bando: String) -> Texture2D:
	var ruta: String = "res://assets/arte/piezas/rey_%s.png" % bando
	if id != "estandar":
		ruta = "res://assets/arte/piezas/reyes/%s_%s.png" % [id, bando]
	return load(ruta) as Texture2D if ResourceLoader.exists(ruta) else null
