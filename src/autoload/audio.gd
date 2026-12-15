extends Node

# =========================================================
#  AUDIO (autoload): hace sonar lo que se pide con Sonido.efecto().
#
#  Al arrancar mira que hay en assets/audio/sfx/ y monta un indice:
#  "mover" -> [mover_1.ogg, mover_2.ogg], "desplegar_rara" -> [...]. Con
#  ResourceLoader.list_directory, que tambien funciona en el juego exportado
#  (alli DirAccess veria los .import y no los .ogg).
#
#  Un efecto pedido con variante busca nombre_variante y, si no hay, nombre.
#  Suena en una de VOCES reproductoras del bus "Efectos", con el tono un poco
#  al azar (TONO_AZAR) para que repetido no canse.
#
#  En headless (pruebas, servidor) no suena nada: alli el AudioServer no
#  mezcla y los sonidos se quedarian cargados al cerrar.
#
#  MUSICA: musica(nombre) cruza a la pista de esa pantalla
#  (assets/audio/musica/nombre.ogg, o nombre_1, nombre_2... = trozos). Dos
#  reproductores que se van cruzando CRUCE segundos: al acabar un trozo entra
#  otro al azar (sin repetir el ultimo; el primero siempre es el _1) y una
#  pista de un solo fichero se cruza consigo misma, asi no hay hueco al dar la
#  vuelta. Pedir la que ya suena no hace nada (del menu a opciones no corta).
#  cortinilla(nombre, luego) apaga la musica, toca la cortinilla
#  (assets/audio/cortinillas/) y al acabar pasa a la pista 'luego'.
#
#  El volumen lo guarda Ajustes (volumen_efectos, 0 a 1) y se aplica al bus.
# =========================================================

const DIR_EFECTOS := "res://assets/audio/sfx"
const DIR_MUSICA := "res://assets/audio/musica"
const DIR_CORTINILLAS := "res://assets/audio/cortinillas"
const CRUCE := 2.0
const CRUCE_RAPIDO := 0.4
const SILENCIO_DB := -40.0
const BUS_EFECTOS := "Efectos"
const BUS_MUSICA := "Musica"
const VOCES := 12
const TONO_AZAR := 0.04

var indice: Dictionary = {}   # nombre -> Array[String] de rutas
var _voces: Array[AudioStreamPlayer] = []
var _siguiente: int = 0
var _rng := RandomNumberGenerator.new()
var _mudo: bool = false
var musicas: Dictionary = {}
var cortinillas: Dictionary = {}
var _mus: Array[AudioStreamPlayer] = []
var _activo: int = 0
var _pista: String = ""
var _ultimo_trozo: String = ""
var _cruzando: bool = false
var _jingle: AudioStreamPlayer
var _luego: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # suena tambien con el juego en pausa
	_rng.randomize()
	_mudo = DisplayServer.get_name() == "headless"
	_crear_buses()
	indice = Sonido.montar_indice(DIR_EFECTOS)
	musicas = Sonido.montar_indice(DIR_MUSICA)
	cortinillas = Sonido.montar_indice(DIR_CORTINILLAS)
	for i: int in 2:
		var m := AudioStreamPlayer.new()
		m.bus = BUS_MUSICA
		add_child(m)
		_mus.append(m)
	_jingle = AudioStreamPlayer.new()
	_jingle.bus = BUS_MUSICA
	_jingle.finished.connect(_al_acabar_cortinilla)
	add_child(_jingle)
	for i: int in VOCES:
		var v := AudioStreamPlayer.new()
		v.bus = BUS_EFECTOS
		# suelto el sonido al acabar: si no, sigue cargado al cerrar el juego
		v.finished.connect(func() -> void: v.stream = null)
		add_child(v)
		_voces.append(v)
	var aj: Node = get_node_or_null("/root/Ajustes")
	Sonido.poner_volumen(BUS_EFECTOS, float(aj.get("volumen_efectos")) if aj != null else 0.8)
	Sonido.poner_volumen(BUS_MUSICA, float(aj.get("volumen_musica")) if aj != null else 0.7)


func _crear_buses() -> void:
	for nombre: String in [BUS_MUSICA, BUS_EFECTOS]:
		if AudioServer.get_bus_index(nombre) == -1:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nombre)
			AudioServer.set_bus_send(i, "Master")


func rutas(nombre: String, variante: String = "") -> Array:
	if variante != "" and indice.has(nombre + "_" + variante):
		return indice[nombre + "_" + variante]
	return indice.get(nombre, [])


func efecto(nombre: String, variante: String = "", volumen: float = 1.0) -> void:
	var lista: Array = rutas(nombre, variante)
	if _mudo or lista.is_empty():
		return
	var stream: AudioStream = load(String(lista[_rng.randi_range(0, lista.size() - 1)]))
	if stream == null:
		return
	var v: AudioStreamPlayer = _voces[_siguiente]
	_siguiente = (_siguiente + 1) % _voces.size()
	v.stream = stream
	v.volume_db = linear_to_db(clampf(volumen, 0.01, 1.0))
	v.pitch_scale = 1.0 + _rng.randf_range(-TONO_AZAR, TONO_AZAR)
	v.play()


func _exit_tree() -> void:
	for v: AudioStreamPlayer in _voces + _mus + [_jingle]:
		v.stop()
		v.stream = null


# ------------------------------------------------------------ musica

func musica(nombre: String) -> void:
	if nombre == _pista or (_jingle.playing and nombre == _luego):
		return   # ya suena, o entra al acabar la cortinilla
	_pista = nombre
	_luego = ""
	_ultimo_trozo = ""
	if _jingle.playing:
		_jingle.stop()
	_siguiente_trozo(CRUCE)


func cortinilla(nombre: String, luego: String) -> void:
	_pista = ""
	_luego = luego
	_apagar(_mus[_activo], CRUCE_RAPIDO)
	var lista: Array = cortinillas.get(nombre, [])
	if _mudo or lista.is_empty():
		_al_acabar_cortinilla()
		return
	_jingle.stream = load(String(lista[0]))
	_jingle.volume_db = 0.0
	_jingle.play()


func _al_acabar_cortinilla() -> void:
	var luego: String = _luego
	_luego = ""
	if luego != "":
		musica(luego)


# Cruza al trozo siguiente de la pista que toca (o a nada si no hay).
func _siguiente_trozo(cruce: float) -> void:
	var saliente: AudioStreamPlayer = _mus[_activo]
	_apagar(saliente, cruce)
	var lista: Array = musicas.get(_pista, [])
	if _mudo or lista.is_empty():
		return
	var ruta: String = String(lista[0])
	if _ultimo_trozo != "" and lista.size() > 1:
		var otros: Array = lista.filter(func(r: Variant) -> bool: return String(r) != _ultimo_trozo)
		ruta = String(otros[_rng.randi_range(0, otros.size() - 1)])
	_ultimo_trozo = ruta
	_activo = 1 - _activo
	var nuevo: AudioStreamPlayer = _mus[_activo]
	nuevo.stop()
	nuevo.stream = load(ruta)
	nuevo.volume_db = SILENCIO_DB
	nuevo.play()
	_cruzando = false
	create_tween().tween_property(nuevo, "volume_db", 0.0, cruce)


func _apagar(p: AudioStreamPlayer, segundos: float) -> void:
	if not p.playing:
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", SILENCIO_DB, segundos)
	tw.tween_callback(func() -> void:
		if p != _mus[_activo] or _pista == "":
			p.stop()
			p.stream = null)


# Antes de que acabe el trozo, entra el siguiente.
func _process(_d: float) -> void:
	if _mudo or _pista == "" or _cruzando:
		return
	var p: AudioStreamPlayer = _mus[_activo]
	if p.stream == null or not p.playing:
		return
	if p.stream.get_length() - p.get_playback_position() <= CRUCE:
		_cruzando = true
		_siguiente_trozo(CRUCE)
