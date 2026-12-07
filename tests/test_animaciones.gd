extends SceneTree
## Prueba de las animaciones de Iris · C, la soñadora (Fase 2, tarea 2), sin ventana.
## Uso: godot --headless --path . --script tests/test_animaciones.gd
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


func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)


## Si una pieza pintable del rig se ve (el diapasón comparte nombre con su hueso).
func _shown(iris: Iris, piece_name: String) -> bool:
	for n in iris.get_node("Body/Rig").find_children(piece_name, "", true, false):
		if n is Sprite2D or n is Polygon2D:
			return n.visible
	return false


func _until(cond: Callable, max_frames := 120) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


## Recorre un golpe tick a tick y comprueba que el fotograma activo coincide con la fase ACTIVE.
## Con chain, pulsa golpe al entrar en la recuperación y vuelve en cuanto empieza el siguiente.
func _check_attack_sync(iris: Iris, anim: IrisAnimator, label: String, active_start: int, chain := false) -> void:
	var ok := true
	var saw_active := false
	var step := iris.combo_step
	var pressed := false
	for i in 60:
		if not iris.is_attacking() or iris.combo_step != step:
			break
		if chain and not pressed and iris.attack_phase == Iris.AttackPhase.RECOVERY:
			pressed = true
			Input.action_press("attack")
		var expected_active := iris.attack_phase == Iris.AttackPhase.ACTIVE
		var in_active := anim.frame >= active_start and anim.frame < active_start + 1 + (1 if label == "down_attack" else 0)
		if expected_active:
			saw_active = true
		if expected_active != in_active:
			ok = false
			print("      %s: fase %d, fotograma %d" % [label, iris.attack_phase, anim.frame])
		await physics_frame
		if pressed:
			Input.action_release("attack")
	_check(ok and saw_active, "%s: el fotograma activo coincide con la fase activa" % label)


func _run() -> void:
	var lib: AnimationLibrary = load("res://scenes/player/iris_animations.tres")
	var idle := lib.get_animation("idle")
	_check(idle.get_track_count() > 0 and is_equal_approx(idle.length, 6.0 / 8.0) and idle.loop_mode == Animation.LOOP_LINEAR,
		"reposo: 6 fotogramas a 8 fps, en bucle (%.3f s)" % idle.length)
	_check(idle.track_get_interpolation_type(0) == Animation.INTERPOLATION_NEAREST, "las claves van a saltos, sin interpolar")

	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	var anim: IrisAnimator = iris.get_node("IrisAnimator")
	scene.get_node("PesadillaPrueba").queue_free()
	await _frames(30)
	_check(anim.current == "idle", "quieta: reposo (%s)" % anim.current)
	_check(not anim.weapon_drawn and _shown(iris, "Brooch") and not _shown(iris, "Fork") and anim.expression == "tierna",
		"en calma: capucha con broche, sin diapasón y cara tierna")

	# Reposo largo: bosteza y luego se queda somnolienta.
	await _frames(roundi(anim.long_idle_time * 60) + 5)
	_check(anim.expression == "bostezo" and _shown(iris, "ExprBostezo"), "quieta %.0f s: bosteza (%s)" % [anim.long_idle_time, anim.expression])
	await _frames(roundi(anim.yawn_time * 60) + 5)
	_check(anim.expression == "somnolienta", "tras bostezar, somnolienta (%s)" % anim.expression)

	Input.action_press("move_right")
	await _frames(20)
	_check(anim.current == "run", "corriendo: run (%s)" % anim.current)
	_check(anim.expression == "tierna", "al moverse abre los ojos (%s)" % anim.expression)
	Input.action_release("move_right")
	await _until(func() -> bool: return anim.current == "idle")
	_check(anim.current == "idle", "al frenar vuelve al reposo")

	Input.action_press("jump")
	await _frames(4)
	_check(anim.current == "jump_up", "subiendo: jump_up (%s)" % anim.current)
	Input.action_release("jump")
	await _until(func() -> bool: return iris.velocity.y > 0.0)
	await physics_frame
	_check(anim.current == "fall", "cayendo: fall (%s)" % anim.current)
	await _until(func() -> bool: return iris.is_on_floor())
	await _frames(10)

	# Combo de 3: cada golpe con su animación y el activo sincronizado.
	await _tap("attack")
	await physics_frame
	_check(anim.weapon_drawn and _shown(iris, "Fork") and _shown(iris, "HandFrontFist") and _shown(iris, "HairLong")
		and not _shown(iris, "Brooch") and not _shown(iris, "HoodBackInk") and anim.expression == "decidida",
		"al golpear cae la capucha, sale el diapasón y cara decidida")
	for step in 3:
		await _until(func() -> bool: return iris.combo_step == step + 1, 30)
		_check(anim.current == "attack_%d" % (step + 1), "golpe %d: attack_%d (%s)" % [step + 1, step + 1, anim.current])
		await _check_attack_sync(iris, anim, "attack_%d" % (step + 1), iris.attack_windup_frames, step < 2)
	await _frames(10)
	await _until(func() -> bool: return not anim.weapon_drawn, roundi(anim.sheathe_time * 60) + 30)
	_check(not anim.weapon_drawn and _shown(iris, "Brooch") and not _shown(iris, "Fork"),
		"tras %.0f s en calma guarda el diapasón y vuelve la capucha" % anim.sheathe_time)

	# Golpe hacia abajo en el aire.
	Input.action_press("jump")
	await _frames(10)
	Input.action_press("move_down")
	await _tap("attack")
	await physics_frame
	Input.action_release("move_down")
	Input.action_release("jump")
	_check(anim.current == "down_attack", "en el aire, abajo + golpe: down_attack (%s)" % anim.current)
	await _check_attack_sync(iris, anim, "down_attack", iris.attack_windup_frames)
	await _until(func() -> bool: return iris.is_on_floor())
	await _frames(10)

	# Nota y destello del diapasón al desviar.
	Input.action_press("note")
	await _frames(2)
	_check(anim.current == "note", "nota mantenida: note (%s)" % anim.current)
	var front := Node2D.new()
	scene.add_child(front)
	front.global_position = iris.global_position + Vector2(iris.facing * 80, 0)
	var result := iris.receive_attack(front)
	var fork: Sprite2D = iris.get_node(IrisAnimator.FORK_PATH)
	var amount: float = (fork.material as ShaderMaterial).get_shader_parameter("flash_amount")
	_check(result == Iris.HitResult.DEFLECTED and amount > 0.0, "desviar destella el diapasón (%s)" % amount)
	Input.action_release("note")
	await _frames(20)

	# Recibir golpe: respingo y vuelta.
	var behind := Node2D.new()
	scene.add_child(behind)
	behind.global_position = iris.global_position - Vector2(iris.facing * 80, 0)
	iris.receive_attack(behind)
	await physics_frame
	_check(anim.current == "hurt" and anim.expression == "asustada", "recibir golpe: hurt y cara asustada (%s, %s)" % [anim.current, anim.expression])
	await _frames(20)
	_check(anim.current != "hurt", "el respingo acaba (%s)" % anim.current)

	# Arroparse (le falta 1 de vida y tiene hilo).
	await _frames(60)
	Input.action_press("wrap")
	await _frames(3)
	_check(iris.is_wrapping() and anim.current == "wrap", "arropándose: wrap (%s)" % anim.current)
	Input.action_release("wrap")
	await _frames(5)

	# Aturdida al llenar su Resonancia.
	iris.resonance.add(iris.resonance.max_value)
	await physics_frame
	_check(anim.current == "stun", "aturdida: stun (%s)" % anim.current)

	quit(1 if _fallos > 0 else 0)
