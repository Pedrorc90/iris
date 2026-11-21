extends SceneTree
## Prueba del remate de Iris sobre la pesadilla Desvelada, sin ventana.
## Uso: godot --headless --path . --script tests/test_remate.gd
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


## Espera hasta que se cumpla la condición, como mucho max_frames.
func _until(cond: Callable, max_frames := 30) -> void:
	for i in max_frames:
		if cond.call():
			return
		await physics_frame


func _secs(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)


func _unsettle(pesadilla: PesadillaPrueba) -> void:
	pesadilla.resonance.reset()
	pesadilla.resonance.add(pesadilla.resonance.max_value)


## Pulsa golpe y devuelve si empezó el remate (true) o el golpe 1 del combo (false).
func _press_attack(iris: Iris) -> bool:
	Input.action_press("attack")
	await _until(func() -> bool: return iris.is_attacking())
	Input.action_release("attack")
	var finishing := iris.is_finishing()
	await _until(func() -> bool: return not iris.is_attacking(), 90)
	await _frames(5)
	return finishing


func _run() -> void:
	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	var pesadilla: PesadillaPrueba = scene.get_node("PesadillaPrueba")
	# Sin su script no ataca, pero su hurtbox sigue en la física.
	pesadilla.set_physics_process(false)
	await _frames(30)
	var slept: Array[Node] = []
	iris.nightmare_slept.connect(func(target: Node) -> void: slept.append(target))

	# Cuándo golpe es remate y cuándo combo.
	iris.global_position = pesadilla.global_position + Vector2(-100, -10)
	await _frames(5)
	_check(not await _press_attack(iris), "sin Desvelar, golpe lanza el combo")
	_unsettle(pesadilla)
	iris.global_position = pesadilla.global_position + Vector2(100, -10)
	await _frames(5)
	_check(not await _press_attack(iris), "de espaldas, golpe lanza el combo")
	_unsettle(pesadilla)
	iris.global_position = pesadilla.global_position + Vector2(-400, -10)
	await _frames(5)
	_check(not await _press_attack(iris), "lejos, golpe lanza el combo")
	_check(slept.is_empty(), "nada de lo anterior duerme a la pesadilla")

	# El remate: fija el objetivo y cae aunque la Desvelada acabara durante la anticipación.
	iris.global_position = pesadilla.global_position + Vector2(-100, -10)
	await _frames(5)
	_unsettle(pesadilla)
	pesadilla.resonance._unsettled_left = 0.05  # acabaría en 3 ticks
	var front := Node2D.new()
	scene.add_child(front)
	Input.action_press("attack")
	await _until(func() -> bool: return iris.is_finishing())
	Input.action_release("attack")
	var start := Engine.get_physics_frames()
	_check(iris.is_finishing() and iris.attack_phase == Iris.AttackPhase.WINDUP, "Desvelada y delante, golpe lanza el remate")
	Input.action_press("note")
	await _frames(5)
	_check(iris.is_finishing() and not iris.is_noting(), "la nota no corta el remate")
	front.global_position = iris.global_position + Vector2(100, -80)
	_check(iris.receive_attack(front) == Iris.HitResult.IMMUNE, "durante el remate un ataque no alcanza")
	await _until(func() -> bool: return pesadilla.is_asleep())
	var windup := Engine.get_physics_frames() - start
	var expected_windup := roundi(iris.finisher_windup_frames * 60 / iris.attack_anim_fps)
	_check(absi(windup - expected_windup) <= 1, "duerme al acabar la anticipación (%d ticks, esperado %d)" % [windup, expected_windup])
	await _until(func() -> bool: return not iris.is_attacking(), 90)
	var total := Engine.get_physics_frames() - start
	var frames := iris.finisher_windup_frames + iris.finisher_active_frames + iris.finisher_recovery_frames
	var expected_total := roundi(frames * 60 / iris.attack_anim_fps)
	_check(absi(total - expected_total) <= 1, "el remate dura %d fotogramas (%d ticks, esperado %d)" % [frames, total, expected_total])
	_check(slept.size() == 1 and slept[0] == pesadilla, "nightmare_slept se emite una vez")
	await _frames(2)
	_check(iris.is_noting(), "la nota mantenida suena al acabar el remate")
	Input.action_release("note")

	# Dormida: no ataca durante sleep_time y despierta a 0.
	var attacked := [false]
	iris.attack_received.connect(func(_r: Iris.HitResult, _s: Node2D) -> void: attacked[0] = true)
	iris.global_position = pesadilla.global_position + Vector2(-110, -10)
	pesadilla.set_physics_process(true)
	await _frames(_secs(pesadilla.sleep_time) - 30)
	_check(pesadilla.is_asleep() and not attacked[0], "dormida no ataca durante %.1f s" % pesadilla.sleep_time)
	_check(not pesadilla.can_be_finished(), "dormida no se puede volver a rematar")
	await _frames(35)
	_check(not pesadilla.is_asleep() and pesadilla.resonance.value == 0.0 and pesadilla.resonance.visible, "despierta con la Resonancia a 0")
	pesadilla.set_physics_process(false)
	await _frames(30)

	# Desde la recuperación del combo también se remata.
	iris.global_position = pesadilla.global_position + Vector2(-100, -10)
	await _frames(5)
	pesadilla.resonance.reset()
	Input.action_press("attack")
	await _until(func() -> bool: return iris.attack_phase == Iris.AttackPhase.RECOVERY)
	Input.action_release("attack")
	_unsettle(pesadilla)
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")
	_check(iris.is_finishing(), "desde la recuperación del combo se remata")
	await _until(func() -> bool: return not iris.is_attacking(), 90)

	print("Fallos: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
