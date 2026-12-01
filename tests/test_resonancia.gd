extends SceneTree
## Prueba de la Resonancia (postura) de Iris y de la pesadilla, sin ventana.
## Uso: godot --headless --path . --script tests/test_resonancia.gd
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


func _run() -> void:
	await _test_resonance_node()
	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	# Esta prueba no mide la vida: sin invulnerabilidad ni derrota tras cada golpe.
	iris.hurt_invulnerable_time = 0.0
	iris.max_health = 99
	iris.health = 99
	var pesadilla: PesadillaPrueba = scene.get_node("PesadillaPrueba")
	pesadilla.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(30)
	await _test_deflects(scene, iris, pesadilla)
	await _test_combo(iris, pesadilla)
	await _test_iris_stun(scene, iris)
	print("Fallos: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _test_resonance_node() -> void:
	var res := Resonance.new()
	root.add_child(res)
	var settled := [false]
	res.settled.connect(func() -> void: settled[0] = true)
	res.add(30.0)
	_check(is_equal_approx(res.value, 30.0), "llena lo que recibe (%.1f)" % res.value)
	await _frames(_secs(res.drain_delay) - 5)
	_check(is_equal_approx(res.value, 30.0), "no se vacía durante la pausa")
	await _frames(_secs(0.25))
	_check(res.value < 30.0 and res.value > 0.0, "tras la pausa se vacía sola (%.1f)" % res.value)
	res.add(500.0)
	_check(is_equal_approx(res.value, res.max_value) and res.is_unsettled(), "no pasa del máximo y queda Desvelada")
	res.add(10.0)
	_check(is_equal_approx(res.value, res.max_value), "Desvelada no suma")
	await _frames(_secs(res.unsettled_time) + 2)
	_check(not res.is_unsettled() and res.value == 0.0 and settled[0], "al acabar la Desvelada vuelve a 0")
	res.queue_free()


func _test_deflects(scene: Node, iris: Iris, pesadilla: PesadillaPrueba) -> void:
	iris.global_position = pesadilla.global_position + Vector2(-110, -10)
	await _frames(5)
	var perfect := func() -> bool: return iris.note_phase == Iris.NotePhase.PERFECT
	# Picotazos desviados hasta llenarla, leídos de los @export.
	var max_value := pesadilla.resonance.max_value
	var pecks := ceili(max_value / pesadilla.peck_deflect_resonance)
	var attacks := []
	var expected := []
	for i in pecks:
		attacks.append(PesadillaPrueba.Attack.PECK)
		expected.append(minf((i + 1) * pesadilla.peck_deflect_resonance, max_value))
	for i in attacks.size():
		Input.action_press("note")
		await _until(perfect)
		# Simula el fotograma activo del ataque tocando a Iris.
		pesadilla.attack = attacks[i]
		pesadilla.state = PesadillaPrueba.State.ACTIVE
		pesadilla._hit_this_attack.clear()
		pesadilla._on_attack_touched(iris)
		_check(is_equal_approx(pesadilla.resonance.value, expected[i]), "desvío %d suma lo de su ataque (%.0f)" % [i + 1, pesadilla.resonance.value])
		Input.action_release("note")
		await _frames(3)
	_check(pesadilla.resonance.is_unsettled(), "%d picotazos desviados la dejan Desvelada (%.0f)" % [pecks, pesadilla.resonance.value])
	_check(iris.resonance.value == 0.0, "desviar no llena la Resonancia de Iris")

	var attacked := [false]
	var on_attack := func(_r: Iris.HitResult, _s: Node2D) -> void: attacked[0] = true
	iris.attack_received.connect(on_attack)
	pesadilla.process_mode = Node.PROCESS_MODE_INHERIT
	await _frames(_secs(pesadilla.resonance.unsettled_time) - 10)
	_check(not attacked[0] and pesadilla.resonance.is_unsettled(), "Desvelada no ataca durante %.1f s" % pesadilla.resonance.unsettled_time)
	await _frames(15)
	_check(not pesadilla.resonance.is_unsettled() and pesadilla.resonance.value == 0.0, "al acabar vuelve a 0")
	pesadilla.process_mode = Node.PROCESS_MODE_DISABLED
	iris.attack_received.disconnect(on_attack)
	await _frames(5)


func _test_combo(iris: Iris, pesadilla: PesadillaPrueba) -> void:
	# PROCESS_MODE_DISABLED saca la hurtbox de la física: solo se para el script.
	pesadilla.process_mode = Node.PROCESS_MODE_INHERIT
	pesadilla.set_physics_process(false)
	iris.global_position = pesadilla.global_position + Vector2(-100, -10)
	await _frames(5)
	var expected := 0.0
	for v in pesadilla.hit_resonance:
		expected += v
	for step in 3:
		Input.action_press("attack")
		await _until(func() -> bool: return iris.combo_step == step + 1)
		Input.action_release("attack")
		await _until(func() -> bool: return iris.attack_phase == Iris.AttackPhase.RECOVERY)
	await _until(func() -> bool: return not iris.is_attacking())
	_check(is_equal_approx(pesadilla.resonance.value, expected), "un combo completo suma %.0f, una vez por golpe (%.1f)" % [expected, pesadilla.resonance.value])
	await _frames(_secs(3.0))


func _test_iris_stun(scene: Node, iris: Iris) -> void:
	var front := Node2D.new()
	scene.add_child(front)
	iris.global_position = Vector2(300, 990)
	await _frames(20)
	front.global_position = iris.global_position + Vector2(100, -80)
	_check(iris.receive_attack(front) == Iris.HitResult.HIT and iris.resonance.value == 0.0, "un golpe recibido no llena la Resonancia de Iris")

	Input.action_press("note")
	await _until(func() -> bool: return iris.note_phase == Iris.NotePhase.GUARD)
	var blocks := 0
	while not iris.is_stunned() and blocks < 10:
		front.global_position = iris.global_position + Vector2(100, -80)
		iris.receive_attack(front)
		blocks += 1
	_check(blocks == 4 and iris.is_stunned(), "4 bloqueos dejan Desvelada a Iris (%d)" % blocks)
	await _frames(2)
	_check(not iris.is_noting(), "aturdida, la nota deja de sonar aunque se mantenga")
	Input.action_release("note")

	await _frames(15)
	var x := iris.global_position.x
	Input.action_press("move_right")
	Input.action_press("attack")
	await _frames(15)
	Input.action_release("attack")
	_check(not iris.is_attacking(), "aturdida no golpea")
	_check(absf(iris.global_position.x - x) < 1.0, "aturdida no se mueve (%.1f px)" % (iris.global_position.x - x))
	Input.action_press("note")
	await _frames(2)
	_check(not iris.is_noting(), "aturdida no hace sonar la nota")
	front.global_position = iris.global_position + Vector2(100, -80)
	_check(iris.receive_attack(front) == Iris.HitResult.HIT, "aturdida, un ataque la alcanza")
	Input.action_release("note")

	await _until(func() -> bool: return not iris.is_stunned(), _secs(iris.resonance.unsettled_time) + 5)
	await _frames(10)
	_check(not iris.is_stunned() and iris.velocity.x > 0.0, "al acabar vuelve a moverse")
	Input.action_release("move_right")
