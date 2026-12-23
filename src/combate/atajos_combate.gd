class_name AtajosCombate
extends Node

# =========================================================
#  LOS ATAJOS DE TECLADO DEL COMBATE. Cada tecla pulsa EL MISMO BOTON que
#  el raton: si el boton esta apagado (no es tu turno, no hay carta
#  abierta...), la tecla tampoco hace nada, sin repetir aqui sus guardas.
#
#     ESPACIO   PASAR TURNO
#     R         cambiar la tienda
#     TAB       abre el inventario; abierto, cambia entre PIEZAS y CARTAS
#     1..6      el hueco N del inventario, de la pestana que este puesta
#     A         USAR la carta que esta en grande
#     S         VENDER lo que tengas bajo el raton en el inventario abierto;
#               si no, la carta en grande o la pieza elegida
#     D         CERRAR la carta que esta en grande
#     M  B  L   las misiones, la bandeja y el registro
#
#  Las teclas son las de Ajustes (se cambian en Opciones > CONTROLES) y se
#  ven dibujadas en cada boton (Tecla): las pone cada panel al montarse.
#  Si la tecla de un numero no es de ningun atajo, vale su sitio en el
#  teclado (en un teclado frances la fila de arriba da '&', 'e'...). Nada
#  funciona con una guia abierta ni con el combate acabado; con la pausa,
#  la escena no recibe teclas.
# =========================================================

var escena: CombateEscena


func _init(p_escena: CombateEscena = null) -> void:
	name = "Atajos"
	escena = p_escena


func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if atender(k.keycode, k.physical_keycode):
		get_viewport().set_input_as_handled()


# Hace lo de la tecla. Devuelve si ha hecho algo (y entonces se gasta).
func atender(codigo: Key, en_teclado: Key = KEY_NONE) -> bool:
	var aj: Node = get_node_or_null("/root/Ajustes")
	if aj == null:
		return false
	var atajo: String = aj.call("atajo_de", codigo)
	if atajo == "" and en_teclado >= KEY_0 and en_teclado <= KEY_9:
		atajo = aj.call("atajo_de", en_teclado)
	if atajo == "" or not se_puede():
		return false
	if atajo.begins_with("hueco_"):
		return _hueco(int(atajo.trim_prefix("hueco_")) - 1)
	match atajo:
		"pasar_turno":
			return _pulsar(escena.hud.boton_pasar())
		"cambiar_tienda":
			return _pulsar(escena.tienda.boton_cambiar())
		"inventario":
			return _inventario()
		"misiones":
			if escena.combate.misiones == null:
				return false
			escena.hud.misiones.fijar()
			return true
		"registro":
			if escena.combate.registro == null:
				return false
			escena.hud.registro.alternar()
			return true
		"bandeja":
			return escena.bandeja.abrir()
		"usar":
			return _pulsar(escena.carta_grande.boton_usar())
		"vender":
			return _vender()
		"cerrar":
			return _pulsar(escena.carta_grande.boton_cerrar())
	return false


func se_puede() -> bool:
	if escena == null or escena.combate == null or escena.combate.acabado or escena.pausa != null or escena.apertura != null:
		return false
	return get_tree().get_nodes_in_group(Guia.GRUPO).is_empty()


# Pulsa el boton como el raton, si se ve y no esta apagado.
func _pulsar(b: Button) -> bool:
	if b == null or b.disabled or not b.is_visible_in_tree():
		return false
	b.pressed.emit()
	return true


# Plegado, lo abre; abierto, cambia de pestana.
func _inventario() -> bool:
	var inv: PanelInventario = escena.inventario
	if not inv.abierto:
		inv.abrir()
		return true
	return _pulsar(inv.boton_pestana("cartas" if inv.pestana == "piezas" else "piezas"))


# El hueco n de la pestana puesta. Vale con el cajon plegado.
func _hueco(n: int) -> bool:
	var huecos: Array[Button] = escena.inventario.huecos_de(escena.inventario.pestana)
	if n < 0 or n >= huecos.size() or huecos[n].disabled:
		return false
	huecos[n].pressed.emit()
	return true


func _vender() -> bool:
	var inv: PanelInventario = escena.inventario
	if inv.abierto:
		var raton: Vector2 = inv.get_global_mouse_position()
		var huecos: Array[Button] = inv.huecos_de(inv.pestana)
		for i: int in huecos.size():
			var b: Button = huecos[i]
			if not b.disabled and b.is_visible_in_tree() and b.get_global_rect().has_point(raton):
				return inv.vender(i) if inv.pestana == "piezas" else escena.vender_carta(i)
	if escena.carta_grande.visible:
		return _pulsar(escena.carta_grande.boton_vender())
	return inv.seleccion >= 0 and inv.vender(inv.seleccion)
