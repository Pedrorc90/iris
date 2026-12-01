extends SceneTree
## Prueba de la nota (desvío y bloqueo) de Iris, sin ventana.
## Uso: godot --headless --path . --script tests/test_nota.gd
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


func _source(scene: Node, offset: Vector2, iris: Iris) -> Node2D:
	var node := Node2D.new()
	scene.add_child(node)
	node.global_position = iris.global_position + offset
	return node


func _run() -> void:
	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	# Esta prueba no mide la vida: sin invulnerabilidad ni derrota tras cada golpe.
	iris.hurt_invulnerable_time = 0.0
	iris.max_health = 99
	iris.health = 99
	scene.get_node("PesadillaPrueba").process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(30)
	var front := _source(scene, Vector2(100, -80), iris)
	var back := _source(scene, Vector2(-100, -80), iris)
	var noting := func() -> bool: return iris.note_phase == Iris.NotePhase.PERFECT

	var timings: Array[int] = []
	iris.note_timing.connect(func(ticks: int) -> void: timings.append(ticks))
	_check(iris.receive_attack(front) == Iris.HitResult.HIT, "con la nota suelta el ataque alcanza")

	# Ventana perfecta: note_perfect_ticks desde la pulsación, luego bloqueo.
	Input.action_press("note")
	await _until(noting)
	_check(iris.receive_attack(front) == Iris.HitResult.DEFLECTED, "en el tick de la pulsación desvía")
	_check(timings.size() == 2 and timings[0] > 0 and timings[1] == 0, "la lectura marca tarde tras el golpe y 0 ticks al desviar (%s)" % [timings])
	_check(absf(iris.velocity.x) < 1.0, "desviar no empuja")
	await _frames(iris.note_perfect_ticks - 1)
	_check(iris.receive_attack(front) == Iris.HitResult.DEFLECTED, "en el último tick de la ventana aún desvía")
	await _frames(1)
	_check(iris.note_phase == Iris.NotePhase.GUARD, "tras %d ticks pasa a bloqueo" % iris.note_perfect_ticks)
	_check(iris.receive_attack(front) == Iris.HitResult.BLOCKED, "con la nota mantenida bloquea")
	_check(iris.velocity.x < 0.0, "bloquear empuja hacia atrás")
	_check(iris.receive_attack(back) == Iris.HitResult.HIT, "por la espalda alcanza aunque bloquee")
	Input.action_release("note")
	await _frames(20)

	# Por la espalda también alcanza en la ventana perfecta.
	Input.action_press("note")
	await _until(noting)
	_check(iris.receive_attack(back) == Iris.HitResult.HIT, "por la espalda alcanza en la ventana perfecta")

	# Con la nota mantenida camina despacio y no se gira.
	Input.action_press("move_left")
	var slow := -iris.run_speed * iris.guard_move_factor
	await _until(func() -> bool: return absf(iris.velocity.x - slow) < 1.0, 20)
	_check(absf(iris.velocity.x - slow) < 1.0, "con la nota mantenida va a %.0f px/s (%.0f)" % [slow, iris.velocity.x])
	_check(iris.facing == 1, "con la nota mantenida no se gira")
	Input.action_release("move_left")
	Input.action_release("note")
	await _frames(30)

	# Corta la anticipación del golpe.
	Input.action_press("attack")
	await _until(func() -> bool: return iris.attack_phase == Iris.AttackPhase.WINDUP)
	Input.action_release("attack")
	Input.action_press("note")
	await _frames(2)  # la pulsación simulada llega al tick siguiente
	_check(iris.attack_phase == Iris.AttackPhase.NONE and iris.note_phase == Iris.NotePhase.PERFECT, "la nota corta la anticipación")
	Input.action_release("note")
	await _frames(30)

	# Respeta el fotograma activo y suena en cuanto acaba.
	Input.action_press("attack")
	await _until(func() -> bool: return iris.attack_phase == Iris.AttackPhase.ACTIVE)
	Input.action_release("attack")
	Input.action_press("note")
	await _frames(1)
	_check(iris.attack_phase == Iris.AttackPhase.ACTIVE and not iris.is_noting(), "el fotograma activo no se corta")
	await _until(noting)
	_check(iris.attack_phase == Iris.AttackPhase.NONE and iris.note_phase == Iris.NotePhase.PERFECT, "la nota suena al acabar el activo y corta la recuperación")
	Input.action_release("note")
	await _frames(30)

	# Corta la recuperación.
	Input.action_press("attack")
	await _until(func() -> bool: return iris.attack_phase == Iris.AttackPhase.RECOVERY)
	Input.action_release("attack")
	Input.action_press("note")
	await _frames(2)  # la pulsación simulada llega al tick siguiente
	_check(iris.attack_phase == Iris.AttackPhase.NONE and iris.is_noting(), "la nota corta la recuperación")
	Input.action_release("note")
	await _frames(30)

	# La pesadilla ataca a Iris si está delante de ella.
	var pesadilla: PesadillaPrueba = scene.get_node("PesadillaPrueba")
	var results: Array[int] = []
	iris.attack_received.connect(func(result: Iris.HitResult, _source: Node2D) -> void: results.append(result))
	iris.global_position = pesadilla.global_position + Vector2(-110, -10)
	pesadilla.process_mode = Node.PROCESS_MODE_INHERIT
	await _frames(75)
	_check(results.size() == 1 and results[0] == Iris.HitResult.HIT, "la pesadilla alcanza una vez por ataque (%s)" % [results])

	print("Fallos: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
