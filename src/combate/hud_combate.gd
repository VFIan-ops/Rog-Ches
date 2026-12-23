class_name HudCombate
extends CanvasLayer

# =========================================================
#  LA BARRA DE ARRIBA, el boton de PASAR TURNO (con su tecla dibujada), los
#  mensajes que cruzan el tablero. Los nodos estan puestos en combate.tscn:
#  aqui se visten y se rellenan.
#
#  En la barra, de izquierda a derecha: la pausa; la pastilla del turno
#  ("TU TURNO · 3"), marfil en el tuyo y pizarra en el del rival, con una
#  ficha de cada color; lo que te queda por mover ("mov 1 · infanteria +1");
#  el registro y las misiones con su tecla; cuantas piezas has desplegado y cuantas cartas
#  has usado este turno; y el oro. Cuando solo te queda la infanteria, la pastilla y el
#  aviso de mover una comun laten.
# =========================================================

signal fin_turno_pulsado
signal pausa_pulsada

# La pastilla del turno: fondo, filo, letra y la ficha del cuadradito.
const PASTILLA := {
	"blancas": [Color("f4d99e"), Color("a7864f"), Color("2a1a10"), Color("ffefc1")],
	"negras": [Color("4e5258"), Color("8a9099"), Color("fbeabf"), Color("17191c")],
}
const CABALLOS := Color("f0c460")
const LIMITE := Color("cfc3a6")      # la cuenta de un limite
const AGOTADO := Color("ff6b6b")     # ... ya alcanzado
const LATE_PASTILLA := Color(1.35, 1.15, 0.6)
const LATE_AVISO := Color(1.45, 1.3, 0.85)
const SEPARA_MONEDA := 12.0          # del centro de la moneda al numero
const EFECTOS := Vector2(1017, 9)     # los medallones de efectos, en la barra
const REGISTRO := Vector2(713, 9)     # el icono del registro
const MISIONES := Vector2(763, 9)     # y el icono de las misiones
# Las monedas que vuelan al contador cuando ganas oro: como mucho 12, una
# cada 0,06 s, en arco; la cifra cambia cuando llega la primera.
const MONEDAS_MAX := 12
const MONEDAS_CADA := 0.06
const LLEGADA := 0.55
const LADO_MONEDA := 12.0
const LATE_ORO := 1.35                # lo que crece la moneda del contador al llegarle

@onready var _quien: Label = %Quien
@onready var _pastilla: Panel = %Pastilla
@onready var _punto: ColorRect = %Punto
@onready var _movs: RichTextLabel = %Movimientos
@onready var _limite_piezas: RichTextLabel = %LimitePiezas
@onready var _limite_cartas: RichTextLabel = %LimiteCartas
@onready var _moneda: TextureRect = %Moneda
@onready var _oro: Label = %Oro
var efectos: EfectosBarra
var misiones: PanelMisiones
var registro: PanelRegistro
var centro_tablero := Vector2.ZERO    # de donde salen las monedas si no se dice otra cosa
var desde_oro := Vector2.ZERO         # y de donde salen las proximas (una captura, una venta)
const MENSAJE_CORTO := 34
const LETRA_MENSAJE := 28
const LETRA_MENSAJE_LARGO := 18
const LATIDOS := 3
var _tw_oro: Tween
var _latidos_limite: Dictionary[RichTextLabel, Tween] = {}
var _oro_meta: int = -1               # el oro de verdad
var _oro_visto: int = -1              # el que pone el contador (sin las monedas en el aire)
var _partida: int = 0                 # sube con cada combate: las monedas de otro no cuentan
@onready var _fin_turno: Button = %FinTurno
@onready var _mensaje: Label = %Mensaje

var combate: Combate
var bandos_humanos: Array[String] = [Bando.BLANCAS]
var _tw_msg: Tween
var _tw_hueco_sorteo: Tween
var _y_mensaje: float
var _estilo_pastilla := StyleBoxFlat.new()


func _ready() -> void:
	(get_node("Barra") as Panel).add_theme_stylebox_override("panel", ArteCombate.placa(42))
	efectos = EfectosBarra.new()
	efectos.name = "Efectos"
	get_node("Barra").add_child(efectos)
	efectos.position = EFECTOS
	efectos.size = Vector2(EfectosBarra.LADO + EfectosBarra.PASO, EfectosBarra.LADO)
	misiones = PanelMisiones.new()
	misiones.name = "Misiones"
	get_node("Barra").add_child(misiones)
	misiones.position = MISIONES
	misiones.cumplida.connect(_al_cumplir_mision)
	registro = PanelRegistro.new(get_node("Ficha"))
	add_child(registro)
	move_child(registro, get_node("Ficha").get_index() + 1)
	get_node("Barra").add_child(registro.icono)
	registro.icono.position = REGISTRO
	ArteCombate.boton_placa(_fin_turno, Disposicion.PASAR.size.y)
	_fin_turno.add_theme_color_override("font_outline_color", ArteCombate.SOMBRA)
	_fin_turno.add_theme_constant_override("outline_size", 3)
	Tecla.en(_fin_turno, "pasar_turno", Tecla.DENTRO)
	_estilo_pastilla.set_border_width_all(1)
	_estilo_pastilla.set_corner_radius_all(4)
	_pastilla.add_theme_stylebox_override("panel", _estilo_pastilla)
	_quien.add_theme_color_override("font_outline_color", ArteCombate.SOMBRA)
	for l: RichTextLabel in [_movs, _limite_piezas, _limite_cartas]:
		l.add_theme_font_override("normal_font", ArteCombate.espaciada())
		l.add_theme_font_size_override("normal_font_size", 13)
		l.add_theme_color_override("default_color", ArteCombate.CREMA)
		l.add_theme_color_override("font_outline_color", ArteCombate.SOMBRA)
		l.add_theme_constant_override("outline_size", 3)
	_oro.add_theme_color_override("font_color", ArteCombate.CREMA)
	_oro.add_theme_color_override("font_outline_color", ArteCombate.SOMBRA)
	_oro.add_theme_constant_override("outline_size", 3)
	(%Pausa as TextureButton).pressed.connect(func() -> void: pausa_pulsada.emit())
	_fin_turno.pressed.connect(func() -> void: fin_turno_pulsado.emit())
	_mensaje.modulate.a = 0.0
	_y_mensaje = _mensaje.position.y
	set_process(false)


func montar(c: Combate) -> void:
	combate = c
	if _tw_hueco_sorteo != null:
		_tw_hueco_sorteo.kill()
		_tw_hueco_sorteo = null
	_mensaje.position.y = _y_mensaje
	_oro_meta = -1
	_oro_visto = -1
	_partida += 1
	misiones.montar(c.misiones)
	registro.montar(c.registro)
	c.turno_cambiado.connect(func(_n: int, _b: String) -> void: refrescar())
	c.jugada_hecha.connect(func(_d: Vector2i, _h: Vector2i, _p: Pieza) -> void: refrescar())
	c.economia.oro_cambiado.connect(func(_b: String, _o: int) -> void: refrescar())
	c.estado_cambiado.connect(refrescar)
	c.carta_usada.connect(func(_b: String, _id: String) -> void: refrescar())
	c.terminado.connect(func(_g: String, _m: String) -> void: refrescar())
	refrescar()


func refrescar() -> void:
	if combate == null:
		return
	var t: Turno = combate.turno
	var humano: bool = t.bando in bandos_humanos
	# de quien son las cuentas: del que juega si es humano; si no, las tuyas
	var mio: String = t.bando if humano else bandos_humanos[0]
	_pintar_pastilla(t, humano)
	_movs.text = _texto_movimientos(t, humano, mio)
	var juega: bool = t.bando == mio
	var piezas: int = int(combate.economia.despliegues[mio]) if juega else 0
	var cartas_usadas: int = combate.cartas_usadas if juega else 0
	_limite_piezas.text = _limite("Piezas %s", piezas, int(combate.economia.limite_despliegues[mio]))
	_limite_cartas.text = _limite("Cartas %s", cartas_usadas, Cartas.LIMITE_POR_TURNO)
	_al_oro(int(combate.economia.oro[bandos_humanos[0]]))
	efectos.refrescar(combate, bandos_humanos[0])
	_fin_turno.disabled = not humano or combate.acabado
	var espera: bool = _espera_infanteria(t, humano)
	set_process(espera)
	if not espera:
		_pastilla.modulate = Color.WHITE
		_movs.scale = Vector2.ONE
		_movs.modulate = Color.WHITE


func _pintar_pastilla(t: Turno, humano: bool) -> void:
	var texto: String
	if bandos_humanos.size() > 1:
		texto = tr("BLANCAS · %d") if t.bando == Bando.BLANCAS else tr("NEGRAS · %d")
	else:
		texto = tr("TU TURNO · %d") if humano else tr("TURNO RIVAL · %d")
	_quien.text = texto % t.numero
	var colores: Array = PASTILLA[t.bando]
	_estilo_pastilla.bg_color = colores[0]
	_estilo_pastilla.border_color = colores[1]
	_quien.add_theme_color_override("font_color", colores[2])
	# sin contorno sobre el marfil: lo emborrona
	_quien.add_theme_constant_override("outline_size", 0 if t.bando == Bando.BLANCAS else 3)
	_punto.color = colores[3]


# "mov 1 · infanteria +1 · caballos +2", con la cuenta de la pasiva de tu rey
# al final; en el turno del rival, que esta jugando; y si solo te queda la
# infanteria, que muevas una comun o pases.
func _texto_movimientos(t: Turno, humano: bool, mio: String) -> String:
	if not humano:
		return _color(ArteCombate.GRIS, tr("el rival está jugando"))
	if _espera_infanteria(t, humano):
		return _color(ArteCombate.ORO, tr("mueve una común o pasa"))
	var partes: Array[String] = [tr("mov %d") % (t.normales + t.extras)]
	if t.extras_caballo > 0:
		partes.append(_color(CABALLOS, tr("caballos +%d") % t.extras_caballo))
	partes.append(_color(ArteCombate.VERDE, tr("infantería +%d") % (1 + t.extras_infanteria)) if t.infanteria_libre else _color(ArteCombate.GRIS, tr("infantería usada")))
	var cuenta: Array = Reyes.medidor(combate, mio)
	if not cuenta.is_empty():
		var def: ReyDef = Catalogo.rey(String(combate.reyes[mio]))
		partes.append("%s %d/%d" % [tr(def.nombre), cuenta[0], cuenta[1]])
	return " · ".join(partes)


# Solo te queda el movimiento de infanteria: el turno espera a una comun.
func _espera_infanteria(t: Turno, humano: bool) -> bool:
	return humano and not combate.acabado and t.infanteria_libre \
		and t.normales + t.extras + t.extras_caballo == 0 and combate.puede_mover_infanteria()


# "Piezas 1/2": la cuenta, en rojo si ya llega al limite.
func _limite(clave: String, usadas: int, tope: int) -> String:
	var cuenta: String = _color(AGOTADO if usadas >= tope else LIMITE, "%d/%d" % [usadas, tope])
	return "[center]%s[/center]" % (tr(clave) % cuenta)


static func _color(c: Color, texto: String) -> String:
	return "[color=#%s]%s[/color]" % [c.to_html(false), texto]


# El oro de la barra. Si sube, las monedas vuelan desde donde se ha ganado
# hasta el contador (despues de lo que pase en este fotograma, que puede
# decir de donde salen); si baja, cambia enseguida.
func _al_oro(oro: int) -> void:
	if _oro_meta < 0:
		_oro_meta = oro
		_oro_visto = oro
		_poner_oro(oro)
		return
	var antes: int = _oro_meta
	_oro_meta = oro
	if oro > antes:
		_lanzar_monedas.call_deferred(oro - antes)
	elif oro < antes:
		_oro_visto -= antes - oro
		_poner_oro(_oro_visto)


func _lanzar_monedas(n: int) -> void:
	var desde: Vector2 = desde_oro if desde_oro != Vector2.ZERO else centro_tablero
	desde_oro = Vector2.ZERO
	var hasta: Vector2 = _moneda.get_global_rect().get_center()
	for i: int in mini(n, MONEDAS_MAX):
		_moneda_vuela(desde, hasta, MONEDAS_CADA * i)
	var partida: int = _partida
	get_tree().create_timer(LLEGADA).timeout.connect(func() -> void:
		if partida != _partida:
			return
		_oro_visto += n
		_poner_oro(_oro_visto)
		_moneda.pivot_offset = _moneda.size / 2.0
		_moneda.scale = Vector2.ONE * LATE_ORO
		create_tween().tween_property(_moneda, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


# Una moneda sale desperdigada alrededor de 'desde', sube en arco y cae en
# el contador.
func _moneda_vuela(desde: Vector2, hasta: Vector2, retardo: float) -> void:
	var m: TextureRect = ArteCombate.icono(ArteCombate.MONEDA, LADO_MONEDA)
	add_child(m)
	var salida: Vector2 = desde + Vector2(randf_range(-46.0, 46.0), randf_range(-34.0, 34.0))
	m.position = salida - m.size / 2.0
	m.pivot_offset = m.size / 2.0
	m.modulate.a = 0.0
	var alto: float = randf_range(50.0, 100.0)
	var volar := func(k: float) -> void:
		var p: Vector2 = salida.lerp(hasta, k)
		p.y -= sin(k * PI) * alto
		m.position = p - m.size / 2.0
	var tw := m.create_tween()
	tw.tween_interval(retardo)
	tw.tween_property(m, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_method(volar, 0.0, 1.0, randf_range(0.45, 0.65)).set_trans(Tween.TRANS_SINE)
	tw.tween_property(m, "modulate:a", 0.0, 0.1)
	tw.parallel().tween_property(m, "scale", Vector2.ONE * 0.4, 0.1)
	tw.tween_callback(m.queue_free)


# El numero del oro, centrado en su sitio, y la moneda justo delante: se
# mueve con lo que ocupe el numero (5, 60, 999...).
func _poner_oro(oro: int) -> void:
	_oro.text = str(oro)
	var fuente: Font = _oro.get_theme_font("font")
	var ancho: float = fuente.get_string_size(_oro.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _oro.get_theme_font_size("font_size")).x
	var centro := Vector2(_oro.position.x + _oro.size.x / 2.0 - ancho / 2.0 - SEPARA_MONEDA, _oro.position.y + _oro.size.y / 2.0)
	_moneda.position = (centro - _moneda.size / 2.0).round()


# Mientras el turno espera a la infanteria, la pastilla late en dorado, suave,
# y el aviso palpita como un corazon: dos golpes y una pausa, creciendo un
# poco desde su borde izquierdo.
func _process(_delta: float) -> void:
	var s: float = Time.get_ticks_msec() / 1000.0
	_pastilla.modulate = Color.WHITE.lerp(LATE_PASTILLA, 0.5 + 0.5 * sin(s * TAU / 0.9))
	var f: float = fmod(s, 1.1)
	var golpe: float = maxf(0.0, 1.0 - absf(f - 0.12) / 0.12) + 0.6 * maxf(0.0, 1.0 - absf(f - 0.38) / 0.12)
	_movs.pivot_offset = Vector2(0.0, _movs.size.y / 2.0)
	_movs.scale = Vector2.ONE * (1.0 + 0.09 * golpe)
	_movs.modulate = Color.WHITE.lerp(LATE_AVISO, golpe)


# El oro late en rojo: no te llega para eso.
func latir_oro() -> void:
	if _tw_oro != null and _tw_oro.is_valid():
		_tw_oro.kill()
	_oro.pivot_offset = _oro.size / 2.0
	_tw_oro = create_tween()
	for i: int in LATIDOS:
		_tw_oro.tween_callback(func() -> void: _oro.modulate = Color("ff5a4a"))
		_tw_oro.tween_property(_oro, "scale", Vector2.ONE * 1.25, 0.1)
		_tw_oro.tween_property(_oro, "scale", Vector2.ONE, 0.16)
	_tw_oro.tween_property(_oro, "modulate", Color.WHITE, 0.2)


func latir_limite(cartas: bool) -> void:
	var rotulo: RichTextLabel = _limite_cartas if cartas else _limite_piezas
	var anterior: Tween = _latidos_limite.get(rotulo)
	if anterior != null and anterior.is_valid():
		anterior.kill()
	rotulo.pivot_offset = rotulo.size / 2.0
	var latido: Tween = create_tween()
	_latidos_limite[rotulo] = latido
	for i: int in LATIDOS:
		latido.tween_property(rotulo, "scale", Vector2.ONE * 1.15, 0.1)
		latido.tween_property(rotulo, "scale", Vector2.ONE, 0.16)


func _al_cumplir_mision(oro: int, desde: Vector2) -> void:
	desde_oro = desde
	Sonido.efecto("mision")
	mensaje(tr("MISIÓN CUMPLIDA\n+%d ORO") % oro)


func boton_pasar() -> Button:
	return _fin_turno


func callar() -> void:
	if _tw_msg != null and _tw_msg.is_valid():
		_tw_msg.kill()
	_mensaje.modulate.a = 0.0


func hacer_sitio_al_sorteo(segundos: float) -> void:
	# Los avisos de misión o de turno quedan por encima de la tirada.
	if _tw_hueco_sorteo != null:
		_tw_hueco_sorteo.kill()
	_mensaje.position.y = 48.0
	_tw_hueco_sorteo = create_tween()
	_tw_hueco_sorteo.tween_interval(segundos)
	_tw_hueco_sorteo.tween_callback(func() -> void: _mensaje.position.y = _y_mensaje)


# Una frase corta va en grande; las largas, mas pequenas (si no, tapan el
# tablero) y el doble de tiempo.
func mensaje(texto: String, segundos: float = 1.2) -> void:
	var dicho: String = tr(texto)
	var largo: bool = dicho.length() > MENSAJE_CORTO
	_mensaje.text = dicho
	_mensaje.add_theme_font_size_override("font_size", LETRA_MENSAJE_LARGO if largo else LETRA_MENSAJE)
	if largo:
		segundos = maxf(segundos, 2.4)
	if _tw_msg != null and _tw_msg.is_valid():
		_tw_msg.kill()
	_mensaje.modulate.a = 1.0
	_tw_msg = create_tween()
	_tw_msg.tween_interval(segundos)
	_tw_msg.tween_property(_mensaje, "modulate:a", 0.0, 0.35)
