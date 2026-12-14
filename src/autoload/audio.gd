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
#  El volumen lo guarda Ajustes (volumen_efectos, 0 a 1) y se aplica al bus.
# =========================================================

const DIR_EFECTOS := "res://assets/audio/sfx"
const BUS_EFECTOS := "Efectos"
const BUS_MUSICA := "Musica"
const VOCES := 12
const TONO_AZAR := 0.04

var indice: Dictionary = {}   # nombre -> Array[String] de rutas
var _voces: Array[AudioStreamPlayer] = []
var _siguiente: int = 0
var _rng := RandomNumberGenerator.new()
var _mudo: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # suena tambien con el juego en pausa
	_rng.randomize()
	_mudo = DisplayServer.get_name() == "headless"
	_crear_buses()
	indice = Sonido.montar_indice(DIR_EFECTOS)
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
	for v: AudioStreamPlayer in _voces:
		v.stop()
		v.stream = null
