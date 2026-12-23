class_name EfectosActivos
extends RefCounted

# =========================================================
#  LO QUE ESTA ACTIVO AHORA en cada bando y lo que hace, para la lista de la
#  barra (EfectosBarra): las cartas que duran (TableroEstado.efectos), las
#  que se quedan en una pieza o en el tablero (la pieza de oro, la bomba, el
#  totem...), el turno que se va a perder y la pasiva del rey. Los gambits
#  no: ya estan en la mesa.
#
#  Cada linea es {clase, nombre, queda, texto}. 'clase' es la de su simbolo.
#  Los textos tienen dos caras: [si es tuyo, si es del rival], siempre
#  contados a quien mira.
# =========================================================

const POTENCIADOR := "potenciador"
const TABLERO := "tablero"

const CARTA := {
	"buen_regateador": ["La tienda te cuesta un 25 % menos.", "La tienda le cuesta un 25 % menos."],
	"gran_regateador": ["La tienda te cuesta un 40 % menos.", "La tienda le cuesta un 40 % menos."],
	"regateador_magistral": ["La tienda te cuesta la mitad.", "La tienda le cuesta la mitad."],
	"broche_del_constructor": ["La tienda te cuesta %d de oro menos.", "La tienda le cuesta %d de oro menos."],
	"tributo_forzoso": ["Cuando se acabe, devuelves 30 de oro.", "Cuando se acabe, devuelve 30 de oro."],
	"herencia_maldita": ["Cada turno, moneda: doblas tu oro o lo pierdes todo.", "Cada turno, moneda: dobla su oro o lo pierde todo."],
	"carronero": ["Ganas 8 de oro por cada pieza rival que muera por veneno o sangrado.", "Gana 8 de oro por cada pieza tuya que muera por veneno o sangrado."],
	"cazarrecompensas": ["Si capturas la pieza marcada, ganas su precio de tienda.", "Si captura tu pieza marcada, gana su precio de tienda."],
	"pieza_clave": ["Tu pieza de oro te da 3 de oro cada turno.", "Su pieza de oro le da 3 de oro cada turno."],
	"mercenarios": ["Ganas 5 de oro por cada captura de un mercenario tuyo.", "Gana 5 de oro por cada captura de un mercenario suyo."],
	"peon_rapido": ["Tus peones pueden avanzar 2 casillas.", "Sus peones pueden avanzar 2 casillas."],
	"pocion_de_velocidad": ["Tus piezas avanzan 1 casilla más hacia delante.", "Sus piezas avanzan 1 casilla más hacia delante."],
	"infiltracion_del_alfil": ["Tus alfiles pueden pasar a través de otras piezas.", "Sus alfiles atraviesan piezas."],
	"asalto_coordinado": ["Mueves dos piezas distintas.", "Mueve dos piezas distintas."],
	"impulso_tactico": ["Mueves otra vez, pero sin capturar.", "Mueve otra vez, pero sin capturar."],
	"regla_flexible": ["Tus piezas también pueden moverse como el rey.", "Sus piezas también pueden moverse como el rey."],
	"ascenso_en_campana": ["Tu próxima común que capture se convierte en lo que capture.", "Su próxima común que capture se convierte en lo que capture."],
	"mejora_de_pegaso": ["Tus pegasos pueden saltar 3 casillas y 1 de lado.", "Sus pegasos pueden saltar 3 casillas y 1 de lado."],
	"mejora_de_torre_bastion": ["Si tu torre bastión empuja a una rival contra otra pieza o contra un muro, la rival muere.", "Si su torre bastión empuja una pieza contra algo, la pieza muere."],
	"sentido_aracnido": ["Tus arañas saltan más lejos y su telaraña llega más lejos.", "Sus arañas saltan más lejos y su telaraña llega más lejos."],
	"dominio_imperial": ["Tu emperador congela lo que tenga a 2 casillas.", "Su emperador congela lo que tenga a 2 casillas."],
	"lobo_alfa": ["Tu lobo alfa puede andar 2 casillas donde antes andaba 1.", "Su lobo alfa puede andar 2 casillas donde antes andaba 1."],
	"fiebre_del_arconte": ["Tus reinas salen convertidas en arcontes.", "Sus reinas salen convertidas en arcontes."],
	"promocion_exclusiva": ["Tus peones que lleguen al final se convierten en arcontes.", "Sus peones que lleguen al final se convierten en arcontes."],
	"nigromancia": ["Cada vez que tu bruja captura, revives una pieza tuya.", "Cada vez que su bruja captura, revive una pieza suya."],
	"rosas_con_espinas": ["Quien capture a tu Rosa de los Vientos muere.", "Quien capture a su Rosa de los Vientos muere."],
	"rebote": ["Al capturar: 1 de cada 3 veces mueves otra vez y 1 de cada 5 tu pieza muere.", "Al capturar: 1 de cada 3 veces mueve otra vez y 1 de cada 5 su pieza muere."],
	"ultimo_aliento": ["Tu primera baja vuelve al inventario o explota.", "Su primera baja vuelve al inventario o explota."],
	"reservas_infinitas": ["Cada turno aparece una pieza tuya al azar.", "Cada turno aparece una pieza suya al azar."],
	"cura_mas_mas": ["Veneno, hielo y maldición no afectan a tus piezas.", "Veneno, hielo y maldición no afectan a sus piezas."],
	"fortificacion_real": ["Tu rey no puede ser atacado.", "Su rey no puede ser atacado."],
	"ultima_defensa": ["Si el rival da jaque, pierde esa pieza y su turno termina.", "Si das jaque, pierdes esa pieza y tu turno termina."],
	"totem_protector": ["Tu tótem protege a tus piezas adyacentes.", "Su tótem protege a sus piezas adyacentes hasta que lo captures."],
	"fuente_sagrada": ["Al acabar cada turno, tu fuente cura a tus piezas adyacentes.", "Al acabar cada turno, su fuente cura a sus piezas adyacentes."],
	"tregua": ["Nadie puede capturar.", "Nadie puede capturar."],
	"campo_encantado": ["Las piezas rivales no pueden moverse en diagonal.", "Tus piezas no pueden moverse en diagonal."],
	"silencio_de_guerra": ["El rival no puede usar cartas.", "No puedes usar cartas."],
	"prioridad_alterada": ["El rival solo puede mover su última pieza movida, salvo para salvar al rey.", "Solo puedes mover tu última pieza movida, salvo para salvar al rey."],
	"bomba_de_relojeria": ["Una pieza rival lleva una bomba: al explotar mueren ella y las adyacentes.", "Una pieza tuya lleva una bomba: al explotar mueren ella y las adyacentes."],
	"mal_de_ojo": ["Una pieza rival está maldita: 1 de cada 3 veces, falla al moverse.", "Una pieza tuya está maldita: 1 de cada 3 veces, falla al moverse."],
}
const TURNO_PERDIDO: Array[String] = ["Pierdes tu próximo turno.", "Pierde su próximo turno."]

# La pasiva del rey (Reyes), contada cuando es del rival. La tuya es la de su
# ficha (ReyDef.pasiva_txt).
const PASIVA_RIVAL := {
	"interes": "Interés: al empezar su turno, +1 de oro por cada 10 que tenga (máximo +8).",
	"tres_despliegues": "Despliega 3 piezas por turno en vez de 2.",
	"evolucion_gratis": "Una pieza suya evoluciona gratis cada 5 turnos.",
	"carga": "Sus caballos se mueven dos veces cada 3 turnos.",
	"proteger_aleatoria": "Cada turno protege a una pieza suya al azar (nunca la misma dos turnos seguidos).",
	"torres_guardia": "Sus torres quedan protegidas 1 turno después de moverse.",
	"helada_real": "Congela las casillas adyacentes al moverse.",
	"amenaza_venenosa": "Las casillas que amenazan su rey y sus arañas envenenan a tus piezas.",
	"alfiles_fantasma": "Sus alfiles atraviesan piezas.",
	"caballos_evolucionados": "Sus caballos salen ya evolucionados.",
	"revivir_peon": "Cada segunda pieza que pierde vuelve como peón.",
	"sed_de_sangre": "Cada 3 capturas gana un movimiento extra.",
	"anular_gambit": "Te anula un gambit y su primer reroll de cada turno es gratis.",
	"tres_gambits": "Lleva 3 gambits en vez de 2.",
}
const CLASE_PASIVA := {
	"interes": "economia", "anular_gambit": "economia",
	"tres_despliegues": "movimiento", "carga": "movimiento", "alfiles_fantasma": "movimiento", "sed_de_sangre": "movimiento",
	"proteger_aleatoria": "proteccion", "torres_guardia": "proteccion", "revivir_peon": "proteccion",
	"helada_real": TABLERO, "amenaza_venenosa": TABLERO,
}


# Todo lo que tiene 'bando', contado para 'mira': primero lo que acaba antes,
# luego lo que dura siempre y al final la pasiva de su rey.
static func de(c: Combate, bando: String, mira: String) -> Array[Dictionary]:
	var cara: int = 0 if bando == mira else 1
	var con_turnos: Array = []   # [turnos, linea]
	var siempre: Array[Dictionary] = []
	if int(c.turnos_perdidos[bando]) > 0:
		con_turnos.append([0, _linea(TABLERO, "Turno perdido", "próximo turno", TURNO_PERDIDO[cara])])
	var cartas: Dictionary = _cartas(c, bando)
	for id: String in cartas:
		var def: CartaDef = Catalogo.carta(id)
		var turnos: int = cartas[id][0]
		var texto: String = _tr(CARTA[id][cara] if CARTA.has(id) else def.texto)
		if "%d" in texto:
			texto = texto % Cartas.rebaja_broche(c, bando)
		if turnos < 0:
			siempre.append(_linea(clase(def), def.nombre, def.duracion, texto))
		else:
			con_turnos.append([turnos, _linea(clase(def), def.nombre, _queda(turnos, cartas[id][1]), texto)])
	con_turnos.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var out: Array[Dictionary] = []
	for par: Array in con_turnos:
		out.append(par[1])
	out.append_array(siempre)
	var rey: Dictionary = _pasiva(c, bando, cara)
	if not rey.is_empty():
		out.append(rey)
	return out


# id -> [turnos (-1 siempre), si aun espera].
static func _cartas(c: Combate, bando: String) -> Dictionary:
	var out: Dictionary = {}
	var efectos: Dictionary = c.tablero.efectos.get(bando, {})
	for id: String in efectos:
		if Catalogo.carta(id) != null:
			out[id] = [int(efectos[id]["turnos"]), int(efectos[id]["espera"]) > 0]
	for casilla: Vector2i in c.tablero.casillas_de(bando):
		var p: Pieza = c.tablero.pieza_en(casilla)
		if p.de_oro:
			out["pieza_clave"] = [-1, false]
		if p.alfa:
			out["lobo_alfa"] = [-1, false]
		if p.mercenario > 0:
			out["mercenarios"] = [p.mercenario, false]
		if p.es_objeto():
			out["totem_protector" if p.tipo == "totem" else "fuente_sagrada"] = [-1, false]
	for casilla: Vector2i in c.tablero.casillas_de(Bando.contrario(bando)):
		var p: Pieza = c.tablero.pieza_en(casilla)
		if p.bomba > 0:
			out["bomba_de_relojeria"] = [p.bomba, false]
		if p.maldita > 0:
			out["mal_de_ojo"] = [p.maldita, false]
	if c.fiebre_arconte.get(bando, false):
		out["fiebre_del_arconte"] = [-1, false]
	elif c.corona_a[bando] == "arconte":
		out["promocion_exclusiva"] = [-1, false]
	return out


static func _queda(turnos: int, espera: bool) -> String:
	if espera:
		return "próximo turno"
	if turnos == 0:
		return "este turno"
	return "1 turno" if turnos == 1 else _tr("%d turnos") % turnos


static func _pasiva(c: Combate, bando: String, cara: int) -> Dictionary:
	var pasiva: String = c.tablero.pasiva(bando)
	if not PASIVA_RIVAL.has(pasiva):
		return {}
	var def: ReyDef = Catalogo.rey(c.reyes[bando])
	var cuenta: Array = Reyes.medidor(c, bando)
	return _linea(CLASE_PASIVA.get(pasiva, POTENCIADOR), def.nombre, "%d/%d" % cuenta if not cuenta.is_empty() else "",
		def.pasiva_txt if cara == 0 else PASIVA_RIVAL[pasiva])


static func _linea(p_clase: String, nombre: String, queda: String, texto: String) -> Dictionary:
	return {"clase": p_clase, "nombre": _tr(nombre), "queda": _tr(queda), "texto": _tr(texto)}


# La clase de una carta, por sus etiquetas.
static func clase(def: CartaDef) -> String:
	for e: String in def.etiquetas:
		match e:
			"movimiento", "economia", "proteccion":
				return e
			"tablero", "enemigo":
				return TABLERO
	return POTENCIADOR


static func _tr(t: String) -> String:
	return String(TranslationServer.translate(t)) if t != "" else ""
