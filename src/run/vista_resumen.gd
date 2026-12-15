class_name VistaResumen
extends Control

# =========================================================
#  LA RUN ACABADA: por que (perdiste, la dejaste, unas tablas sin pagar o la
#  completaste), tu rey (caido, si no la completaste) y el resumen de la run.
#  NUEVA RUN vuelve a la eleccion de rey; MENU, al menu.
# =========================================================

const ROJO := Color("f0947d")
# EstadoRun.final -> [titulo, linea de debajo, color]
const FINALES := {
	"victoria": ["¡RUN COMPLETADA!", "HAS VENCIDO A TODOS LOS JEFES", Ui.ORO],
	"derrota": ["HAS PERDIDO", "TU REY HA CAÍDO. LA RUN TERMINA AQUÍ", ROJO],
	"tablas": ["FIN DE LA RUN", "UNAS TABLAS SIN PAGAR. ESTO ES LO QUE LLEGASTE A HACER", Ui.CREMA],
	"abandono": ["FIN DE LA RUN", "HAS ABANDONADO. ESTO ES LO QUE LLEGASTE A HACER", Ui.CREMA],
}
# Las cuentas que solo salen si no son cero.
const CUENTAS := [["turnos", "TURNOS JUGADOS"], ["capturas", "PIEZAS CAPTURADAS"], ["bajas", "PIEZAS PERDIDAS"],
	["oro", "ORO GANADO"], ["cartas", "CARTAS JUGADAS"]]
const CUADRO := Rect2(350, 172, 690, 290)
const ALTO_FILA := 26.0           # como mucho: con muchas cuentas se aprietan
const CABECERA := 38.0
const LETRA := 16

var enc: Encrucijada
var run: EstadoRun


func _init(p_enc: Encrucijada, p_run: EstadoRun) -> void:
	enc = p_enc
	run = p_run
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_child(ArteRun.pantalla(ArteRun.FONDO_PREMIO))
	var fin: Array = FINALES.get(run.final, FINALES["derrota"])
	ArteRun.titulo(self, tr(fin[0]), tr(fin[1]))
	(get_node("Titulo") as Label).add_theme_color_override("font_color", fin[2])
	ArteRun.medallas(self)
	retrato(self, run.rey, Bando.BLANCAS, Vector2(110, 188), not run.ganada)
	cuadro(self, run)
	ArteRun.boton(self, "MENÚ", enc.ir_al_menu, "Menu", Vector2(420, ArteRun.PIE_PREMIO), 220)
	ArteRun.boton(self, "NUEVA RUN", enc.nueva_run, "NuevaRun", Vector2(732, ArteRun.PIE_PREMIO), 260)


# Un rey en su marco, con su nombre; caido, torcido y apagado.
static func retrato(padre: Control, id: String, bando: String, donde: Vector2, caido: bool = false) -> void:
	var marco: Control = ArteCombate.placa_madera(Vector2(190, 250))
	marco.position = donde
	padre.add_child(marco)
	var rey := ArteRun.imagen(padre, Encrucijada.textura_rey(id, bando), Rect2(donde + Vector2(30, 18), Vector2(130, 170)), "Rey_" + bando)
	if caido:
		rey.pivot_offset = rey.size / 2.0
		rey.rotation_degrees = -14.0
		rey.modulate = Color(0.84, 0.78, 0.68)
	ArteRun.rotulo(padre, TranslationServer.translate(Catalogo.rey(id).nombre).to_upper(), Rect2(donde + Vector2(8, 194), Vector2(174, 44)), 16, Ui.CREMA, true)


# El resumen de la run: una banda por dato (nodo Resumen).
static func cuadro(padre: Control, partida: EstadoRun) -> void:
	var t := ArteRun.rotulo(padre, TranslationServer.translate("RESUMEN DE LA RUN"), Rect2(CUADRO.position, Vector2(CUADRO.size.x, 34)), 22, Ui.ORO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var lista := Control.new()
	lista.name = "Resumen"
	lista.position = CUADRO.position + Vector2(0, CABECERA)
	lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(lista)
	var datos: Array = filas(partida)
	var alto: float = minf(ALTO_FILA, floorf((CUADRO.size.y - CABECERA) / datos.size()))
	for i: int in datos.size():
		var caja := Rect2(0, i * alto, CUADRO.size.x, alto)
		var banda := ColorRect.new()
		banda.color = Color(0.035, 0.008, 0.005, 0.38 if i % 2 == 0 else 0.12)
		banda.position = caja.position
		banda.size = caja.size
		banda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lista.add_child(banda)
		var que := ArteRun.rotulo(lista, datos[i][0], caja.grow_individual(-12, 0, -12, 0), LETRA, Ui.CREMA.darkened(0.15))
		que.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var cuanto := ArteRun.rotulo(lista, datos[i][1], caja.grow_individual(-12, 0, -12, 0), LETRA, Ui.CREMA)
		cuanto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


# [que, cuanto], ya traducido. Las primeras salen siempre.
static func filas(partida: EstadoRun) -> Array:
	var jefes: Array[String] = []
	for j: String in partida.jefes_vencidos:
		jefes.append(TranslationServer.translate(Catalogo.rey(j).nombre).to_upper())
	var out: Array = [
		["REY", TranslationServer.translate(Catalogo.rey(partida.rey).nombre).to_upper()],
		["COMBATES GANADOS", str(partida.victorias)],
		["JEFES VENCIDOS", ", ".join(jefes) if not jefes.is_empty() else "0"],
	]
	if partida.final == "derrota" and partida.ultimo_rival != "":
		out.append(["RIVAL ALCANZADO", TranslationServer.translate(partida.ultimo_rival).to_upper()])
	out.append(["MEDALLAS GANADAS", str(partida.medallas)])
	for c: Array in CUENTAS:
		if int(partida.cuentas.get(c[0], 0)) > 0:
			out.append([c[1], str(int(partida.cuentas[c[0]]))])
	if partida.tablas > 0:
		out.append(["TABLAS PAGADAS", str(partida.tablas)])
	for f: Array in out:
		f[0] = String(TranslationServer.translate(f[0]))
	return out
