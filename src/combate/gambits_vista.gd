class_name GambitsVista
extends Node2D

signal activado(bando: String, id: String)

# =========================================================
#  LO QUE HACEN LOS GAMBITS EN EL TABLERO (dentro de TableroVista, debajo
#  de las piezas). Escucha Combate.gambit_salta y lanza cada efecto:
#  FxGambit, HieloVista, FxBoca y FxTandem. Y dibuja lo que se queda:
#    - Gelu: las 4 casillas que congela llevan su escarcha mientras
#      dure el hielo (hasta que empieza el siguiente turno de su dueno,
#      cuando ya han pasado el turno del rival y se deshielan sus piezas).
#    - las casillas vetadas: las de Sacro con un sello de oro que respira y
#      esquinas de luz; las de Tabula, con la boca entreabierta y aspas
#      moradas. Se van con su animacion al acabar el turno vetado.
#    - Rex Moritur: una corona pequena en la esquina de ese rey; cuando cae,
#      dos trazos de oro a los pies de cada pieza que sigue en pie.
# =========================================================

const SELLO := preload("res://assets/arte/tablero/gambit_sello.png")
const CORONA := preload("res://assets/arte/tablero/gambit_corona.png")
const ORO := Color("f4bd44")
const ORO_FILO := Color("67400e")
const MARFIL := Color("fff0ab")
const VIOLETA := Color("d84bda")
const VIOLETA_FILO := Color("3a123f")
const VIOLETA_LUZ := Color("ffb9fb")
const ENTRA_SELLO := 0.6
const SE_VA := 0.42
const PULSO_REX := 0.7      # el destello del ejercito al caer su rey
const SONIDOS := {
	"exitum": "gambit_exitum",
	"fulgur": "gambit_descarga",
	"gelu": "gambit_gelu",
	"hypnosis": "gambit_hypnosis",
	"instabilis": "gambit_instabilis",
	"mercenarius": "gambit_recompensa",
	"rex_moritur": "gambit_corona",
	"sacro": "gambit_consagracion",
	"sanguis": "gambit_sanguis",
	"tabula_come": "gambit_devorar",
	"tabula_revive": "gambit_renacer",
	"tabula_veta": "gambit_bloqueo",
	"tandem_conatus": "gambit_alianza",
	"toxicum": "gambit_toxicum",
	"tributo": "monedas",
	"vidua": "gambit_duelo",
	"vindicta": "gambit_vindicta",
	"vulnus": "gambit_vulnus",
}

var vista: TableroVista
var _t: float = 0.0
var _frias: Dictionary = {}      # bando -> {numero: turno, casillas: Array[Vector2i]}
var _vetadas: Dictionary = {}    # casilla -> {tabula, edad, salida (-1 mientras siga)}
var _de_tabula: Dictionary = {}  # casillas que ha cerrado Tabula (las demas, Sacro)
var _sin_rey: Dictionary = {}    # bando -> segundos desde que cayo su rey
var _frente: Node2D              # la corona, por encima de las piezas
var _ultimo_sonido: Dictionary = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_frente = Node2D.new()
	_frente.name = "Frente"
	_frente.z_index = 1
	_frente.draw.connect(_pintar_coronas)
	add_child(_frente)


func montar(c: Combate) -> void:
	_ultimo_sonido.clear()
	_frias.clear()
	_vetadas.clear()
	_de_tabula.clear()
	_sin_rey.clear()
	for n: Node in get_children():
		if n != _frente:
			n.queue_free()
	c.gambit_salta.connect(_al_saltar)
	c.tablero.sangrado_persistente.connect(_al_resistir_cura)
	c.alea_tirada.connect(_al_tirar_alea)
	if not c.turno_cambiado.is_connected(_al_cambiar_turno):
		c.turno_cambiado.connect(_al_cambiar_turno)


func _al_tirar_alea(bando: String, cara: bool, oro_perdido: int) -> void:
	activado.emit(bando, "alea")
	var rey: Vector2i = vista.combate.tablero.rey_de(bando)
	var tamano: Vector2 = vista.tamano()
	var direccion: float = -1.0 if bando == Bando.BLANCAS else 1.0
	var centro := Vector2(tamano.x / 2.0, tamano.y * (0.25 if direccion > 0.0 else 0.75))
	# Si la niebla oculta al rey, la moneda sale en su mitad sin delatarlo.
	if rey != TableroVista.SIN_CASILLA and not vista.oculta(rey):
		centro = _centro(rey) + Vector2(0, direccion * 27.0)
	centro.y = clampf(centro.y, 68.0, tamano.y - 55.0)
	FxAlea.crear(vista.capa_fx, centro, tamano.x, cara, oro_perdido)


func _al_resistir_cura(c: Vector2i, bando: String) -> void:
	if vista.combate.tablero.dentro(c) and not vista.oculta(c):
		_al_saltar("vulnus", bando, [c] as Array[Vector2i])


func disfrazar(c: Vector2i, p: Pieza) -> void:
	if not p.es_rey() and not p.es_objeto() and vista.combate.tablero.tiene_gambit(p.bando, "hypnosis") and not vista.oculta(c):
		_al_saltar("hypnosis", p.bando, [c] as Array[Vector2i])


func _al_saltar(efecto: String, bando: String, casillas: Array[Vector2i]) -> void:
	if casillas.is_empty():
		return
	if efecto == "tributo":
		var pagos: Dictionary = {}
		for q: Vector2i in casillas:
			pagos["candidum" if (q.x + q.y) % 2 == 0 else "nigrum"] = true
		for id: String in pagos:
			activado.emit(bando, id)
	else:
		activado.emit(bando, "tabula_possesum" if efecto.begins_with("tabula_") else efecto)
	# Una curación múltiple o varias bajas simultáneas solo suenan una vez.
	var fotograma := Engine.get_process_frames()
	if SONIDOS.has(efecto) and _ultimo_sonido.get(efecto, -1) != fotograma:
		_ultimo_sonido[efecto] = fotograma
		var volumen := 0.62 if efecto in ["exitum", "rex_moritur"] else 1.0
		Sonido.efecto(SONIDOS[efecto], "", volumen)
	if efecto == "tandem_conatus":
		FxTandem.crear(vista, bando)
		return
	if efecto == "gelu":
		_quitar_gelu(bando, casillas)
		_frias[bando] = {"numero": vista.combate.turno.numero, "casillas": casillas.duplicate()}
		for c: Vector2i in casillas:
			vista.hielo.helar_casilla(c)
			if not vista.oculta(c):
				FxGambit.crear(vista.capa_fx, "gelu", _centro(c))
		return
	var cobros_visibles: int = 0
	for c: Vector2i in casillas:
		if efecto == "tabula_veta":
			_de_tabula[c] = true
			_vetadas.erase(c)
			continue
		if efecto == "sacro":
			_de_tabula.erase(c)
			_vetadas.erase(c)
			continue
		if efecto == "rex_moritur":
			_sin_rey[bando] = 0.0
		elif efecto.begins_with("tabula"):
			vista.abrir_boca(c)
		if vista.oculta(c):
			continue
		var centro: Vector2 = _centro(c)
		match efecto:
			"sanguis", "exitum", "instabilis":
				FxGambit.crear(vista.capa_fx, efecto, centro, 0, TableroVista.DURACION_JUGADA)
			"vulnus", "hypnosis":
				FxGambit.crear(vista.capa_fx, efecto, centro)
			"fulgur":
				FxGambit.crear(vista.capa_fx, "rayo", centro, 0, TableroVista.DURACION_JUGADA)
			"mercenarius":
				FxGambit.crear(vista.capa_fx, "casco", centro, Gambits.MERCENARIUS_ORO, TableroVista.DURACION_JUGADA)
			"vidua":
				FxGambit.crear(vista.capa_fx, "espectro", centro, Gambits.VIDUA_ORO, TableroVista.DURACION_JUGADA)
			"rex_moritur":
				FxGambit.crear(vista.capa_fx, "corona", centro, 0, TableroVista.DURACION_JUGADA)
			"toxicum":
				FxGambit.crear(vista.capa_fx, "toxicum", centro)
			"tributo":
				FxGambit.crear(vista.capa_fx, "tributo", centro, 1, mini(cobros_visibles, 8) * 0.045)
				cobros_visibles += 1
			"vindicta":
				FxGambit.crear(vista.capa_fx, "vindicta", centro)


func sonando_exitum() -> bool:
	return _ultimo_sonido.get("exitum", -1) == Engine.get_process_frames()


func _centro(c: Vector2i) -> Vector2:
	return vista.origen(c) + Vector2.ONE * TableroVista.LADO * 0.5


func _process(delta: float) -> void:
	if vista == null or vista.combate == null:
		return
	_t += delta
	var t: TableroEstado = vista.combate.tablero
	var ahora: Dictionary = {}
	for b: String in t.vetadas:
		for c: Vector2i in (t.vetadas[b] as Array):
			ahora[c] = true
			if not _vetadas.has(c) or float(_vetadas[c].salida) >= 0.0:
				_vetadas[c] = {"tabula": _de_tabula.has(c), "edad": 0.0, "salida": -1.0}
	for c: Vector2i in _vetadas.keys():
		var v: Dictionary = _vetadas[c]
		v.edad += delta
		if not ahora.has(c):
			v.salida = maxf(v.salida, 0.0) + delta
			if v.salida >= SE_VA:
				_vetadas.erase(c)
				_de_tabula.erase(c)
	for b: String in _sin_rey:
		_sin_rey[b] += delta
	queue_redraw()
	_frente.queue_redraw()


func _draw() -> void:
	if vista == null or vista.combate == null:
		return
	for c: Vector2i in _vetadas:
		var v: Dictionary = _vetadas[c]
		var queda: float = 1.0 if v.salida < 0.0 else clampf(1.0 - v.salida / SE_VA, 0.0, 1.0)
		if v.tabula:
			_cerrada(_centro(c), v.edad, queda)
		else:
			_consagrada(_centro(c), v.edad, queda, v.salida >= 0.0)
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		_ejercito(b)


# Al cambiar el turno: si ya ha pasado el del rival, las casillas heladas
# se sueltan. El numero evita soltarlas en el mismo cambio que las activo.
func _al_cambiar_turno(numero: int, bando: String) -> void:
	if not _frias.has(bando):
		return
	var hielo: Dictionary = _frias[bando]
	if numero <= int(hielo["numero"]):
		return
	_quitar_gelu(bando)


func _quitar_gelu(bando: String, se_quedan: Array[Vector2i] = []) -> void:
	if not _frias.has(bando):
		return
	var casillas: Array[Vector2i] = _frias[bando]["casillas"]
	_frias.erase(bando)
	var otras: Array[Vector2i] = casillas_frias()
	for c: Vector2i in casillas:
		if not c in otras and not c in se_quedan:
			vista.hielo.deshelar_casilla(c)


# Las casillas que Gelu deja heladas ahora mismo.
func casillas_frias() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for estado: Dictionary in _frias.values():
		out.append_array(estado["casillas"])
	return out


# ------------------------------------------------------------ Sacro

func _consagrada(centro: Vector2, edad: float, queda: float, se_va: bool) -> void:
	var lado: float = TableroVista.LADO
	var f: float = clampf(edad / ENTRA_SELLO, 0.0, 1.0)
	var brillo: float = 0.23 + 0.035 * sin(edad * TAU / 1.6)
	if f < 1.0:
		brillo = sin(f * PI) * 0.64 + f * 0.23
	var tam: float = lado * lerpf(0.35, 0.90, 1.0 - pow(1.0 - f, 3.0))
	draw_texture_rect(SELLO, Rect2(centro - Vector2.ONE * tam * 0.5, Vector2.ONE * tam), false, Color(1, 1, 1, brillo * queda))
	var luz: float = minf(f * 4.0, 1.0) * (0.88 + 0.10 * sin(edad * TAU / 1.6)) * queda
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			var punta: Vector2 = centro + Vector2(x, y) * (lado * 0.5 - 5.0)
			for trazo: Array in [[ORO_FILO, 4.0], [ORO, 2.0], [MARFIL, 1.0]]:
				draw_line(punta, punta - Vector2(x * 7.0, 0), Color(trazo[0] as Color, luz), trazo[1])
				draw_line(punta, punta - Vector2(0, y * 7.0), Color(trazo[0] as Color, luz), trazo[1])
	if se_va:
		_destellos(centro, lerpf(0.28, 0.44, 1.0 - queda), queda)
	elif f < 1.0:
		var halo: float = sin(f * PI) * 0.7
		draw_arc(centro, lado * lerpf(0.09, 0.42, 1.0 - pow(1.0 - f, 2.0)), 0.0, TAU, 32, Color(ORO, halo), 1.0)
		_destellos(centro, lerpf(0.12, 0.40, f), halo)


func _destellos(centro: Vector2, radio: float, alfa: float) -> void:
	for i: int in 12:
		Pixeles.pixel(self, centro + Vector2.from_angle(i * TAU / 12.0 + 0.15) * radio * TableroVista.LADO,
			2.0 if i % 3 == 0 else 1.0, Color(MARFIL, alfa))


# ------------------------------------------------------------ Tabula

func _cerrada(centro: Vector2, edad: float, queda: float) -> void:
	var lado: float = TableroVista.LADO
	var paso: int = mini(4, int(edad / 0.11))   # se abre, y se queda entornada
	Pixeles.fotograma(self, FxBoca.BOCA, [0, 1, 2, 1, 0][paso], 4, Rect2(centro - Vector2.ONE * lado * 0.5, Vector2.ONE * lado),
		Color(1, 1, 1, (0.62 if paso == 4 else 1.0) * queda))
	var luz: float = minf(edad / 0.18, 1.0) * (0.80 + sin(edad * TAU / 1.8) * 0.12) * queda
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			var p: Vector2 = centro + Vector2(x, y) * (lado * 0.5 - 6.0)
			for trazo: Array in [[VIOLETA_FILO, 4.0], [VIOLETA, 2.0]]:
				draw_line(p - Vector2(3, 3), p + Vector2(3, 3), Color(trazo[0] as Color, luz), trazo[1])
				draw_line(p - Vector2(3, -3), p + Vector2(3, -3), Color(trazo[0] as Color, luz), trazo[1])
			draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 2)), Color(VIOLETA_LUZ, luz))


# ------------------------------------------------------------ Rex Moritur

func _ejercito(b: String) -> void:
	var t: TableroEstado = vista.combate.tablero
	if not t.tiene_gambit(b, "rex_moritur") or t.rey_de(b) != TableroVista.SIN_CASILLA:
		return
	var lado: float = TableroVista.LADO
	var edad: float = float(_sin_rey.get(b, PULSO_REX))
	var pulso: float = sin(edad / PULSO_REX * PI) if edad < PULSO_REX else 0.0
	var luz: float = 0.52 + 0.10 * sin(_t * 2.5) + pulso * 0.28
	for c: Vector2i in t.casillas_de(b):
		if vista.oculta(c):
			continue
		var centro: Vector2 = _centro(c)
		for x: int in [-1, 1]:
			var marca := Rect2((centro + Vector2(x * 0.16 - 0.065, 0.42) * lado).round(), Vector2(lado * 0.13, 2.0).round())
			draw_rect(marca.grow(1), Color("342311"))
			draw_rect(marca, Color(ORO, luz))
		if pulso > 0.0:
			var medio: float = lado * (0.33 + 0.06 * pulso)
			draw_rect(Rect2(centro - Vector2.ONE * medio, Vector2.ONE * medio * 2.0), Color(ORO, pulso * 0.75), false, 1.0)


func _pintar_coronas() -> void:
	if vista == null or vista.combate == null:
		return
	var t: TableroEstado = vista.combate.tablero
	for b: String in [Bando.BLANCAS, Bando.NEGRAS]:
		var rey: Vector2i = t.rey_de(b)
		if not t.tiene_gambit(b, "rex_moritur") or rey == TableroVista.SIN_CASILLA or vista.oculta(rey):
			continue
		var tam: float = TableroVista.LADO * 0.40
		var donde: Vector2 = _centro(rey) + Vector2(0.29, -0.28) * TableroVista.LADO
		Pixeles.fotograma(_frente, CORONA, 0, 4, Rect2(donde - Vector2.ONE * tam * 0.5, Vector2.ONE * tam), Color(1, 1, 1, 0.86))
