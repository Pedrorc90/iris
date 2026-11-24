extends SceneTree
## Prueba del HUD de depuración: vida, hilo, Resonancias y ventana de desvío, sin ventana.
## Uso: godot --headless --path . --script tests/test_hud.gd
## Sale con código 0 si todo pasa y 1 si algo falla.

var _fallos := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, que: String) -> void:
	print(("OK    " if ok else "FALLO ") + que)
	if not ok:
		_fallos += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _lit(hud: Node) -> int:
	var count := 0
	for cell: ColorRect in hud.cells:
		if cell.color != hud.CELL_OFF:
			count += 1
	return count


func _run() -> void:
	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	var pesadilla: PesadillaPrueba = scene.get_node("PesadillaPrueba")
	var hud: Node = scene.get_node("HudDepuracion")
	pesadilla.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(30)

	_check(hud.iris == iris and hud.nightmare == pesadilla, "encuentra a Iris y a la pesadilla por grupo")
	_check(hud.health_label.text == "vida ■■■■■ 5/5 · hilo 1/3", "vida e hilo al empezar (%s)" % hud.health_label.text)

	# Vida e hilo, en el mismo tick.
	var front := Node2D.new()
	scene.add_child(front)
	front.global_position = iris.global_position + Vector2(100 * iris.facing, -80)
	iris.receive_attack(front)
	_check(hud.health_label.text == "vida ■■■■□ 4/5 · hilo 1/3", "un golpe se ve al momento (%s)" % hud.health_label.text)
	iris._set_yarn(0)
	_check(hud.health_label.text.ends_with("hilo 0/3"), "gastar hilo se ve al momento (%s)" % hud.health_label.text)

	# Resonancias.
	iris.resonance.add(35.0)
	_check(hud.iris_resonance_label.text == "Iris · 35/100", "la barra de Iris sigue su Resonancia (%s)" % hud.iris_resonance_label.text)
	_check(is_equal_approx(hud._iris_bar.size.x, hud.BAR_SIZE.x * 0.35), "el relleno mide el 35 %")
	pesadilla.resonance.add(pesadilla.resonance.max_value)
	_check(hud.nightmare_resonance_label.text.ends_with("DESVELADA") and hud._nightmare_bar.color == hud.UNSETTLED_COLOR, "llena, la pesadilla marca DESVELADA (%s)" % hud.nightmare_resonance_label.text)

	# Ventana de desvío: una casilla por tick.
	await _frames(40)
	var size: int = hud.cells.size()
	_check(size == iris.note_perfect_ticks, "la tira tiene %d casillas" % size)
	Input.action_press("note")
	# physics_frame se emite antes de procesar los nodos: cada lectura ve el tick anterior.
	await physics_frame
	var counts: Array[int] = []
	for i in size + 1:
		await physics_frame
		counts.append(_lit(hud))
	var expected: Array[int] = []
	for i in size:
		expected.append(i + 1)
	expected.append(size)
	_check(counts == expected, "enciende 1 casilla por tick hasta %d (%s)" % [size, counts])
	_check(hud.note_label.text == "nota · bloqueo" and hud.cells[0].color == hud.CELL_GUARD, "al séptimo tick, bloqueo (%s)" % hud.note_label.text)
	Input.action_release("note")
	await physics_frame
	_check(_lit(hud) == 0 and hud.note_label.text == "nota · suelta", "al soltar se apaga")

	# Medida de la nota.
	iris.note_timing.emit(-3)
	_check(hud.timing_label.text == "DESVÍO · 3 ticks antes", "medida −3 (%s)" % hud.timing_label.text)
	iris.note_timing.emit(-9)
	_check(hud.timing_label.text == "PRONTO · 9 ticks antes", "medida −9 (%s)" % hud.timing_label.text)
	iris.note_timing.emit(4)
	_check(hud.timing_label.text == "TARDE · 4 ticks después", "medida +4 (%s)" % hud.timing_label.text)

	# Ocultar con debug_hud.
	var was_visible: bool = hud.visible
	var press := InputEventAction.new()
	press.action = "debug_hud"
	press.pressed = true
	hud._unhandled_input(press)
	_check(hud.visible != was_visible, "debug_hud lo oculta y lo muestra")

	print("Fallos: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
