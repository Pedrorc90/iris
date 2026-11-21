extends SceneTree
## Prueba de la vida de Iris, el hilo y arroparse, sin ventana.
## Uso: godot --headless --path . --script tests/test_vida.gd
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
	return roundi(seconds * Engine.physics_ticks_per_second)


func _wait_vulnerable(iris: Iris) -> void:
	await _frames(_secs(iris.hurt_invulnerable_time) + 2)


func _run() -> void:
	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	var pesadilla: PesadillaPrueba = scene.get_node("PesadillaPrueba")
	# Sin su script no ataca, pero su cuerpo sigue en la física para el remate.
	pesadilla.set_physics_process(false)
	await _frames(30)
	var spawn := iris.global_position
	var front := Node2D.new()
	scene.add_child(front)
	var hit_front := func() -> Iris.HitResult:
		front.global_position = iris.global_position + Vector2(100, -80)
		return iris.receive_attack(front)

	_check(iris.health == 5 and iris.yarn == 1, "empieza con 5 de vida y 1 de hilo (%d, %d)" % [iris.health, iris.yarn])

	# Golpes, invulnerabilidad, desvío y bloqueo.
	_check(hit_front.call() == Iris.HitResult.HIT and iris.health == 4, "un ataque que alcanza quita 1")
	_check(hit_front.call() == Iris.HitResult.IMMUNE and iris.health == 4, "justo después, el siguiente devuelve IMMUNE")
	await _wait_vulnerable(iris)
	Input.action_press("note")
	await _until(func() -> bool: return iris.note_phase == Iris.NotePhase.PERFECT)
	_check(hit_front.call() == Iris.HitResult.DEFLECTED and iris.health == 4, "desviar no quita vida")
	await _until(func() -> bool: return iris.note_phase == Iris.NotePhase.GUARD)
	_check(hit_front.call() == Iris.HitResult.BLOCKED and iris.health == 4, "bloquear no quita vida")
	Input.action_release("note")
	await _frames(10)

	# El remate da hilo, sin pasar del máximo.
	iris.global_position = pesadilla.global_position + Vector2(-100, -10)
	await _frames(5)
	pesadilla.resonance.add(pesadilla.resonance.max_value)
	Input.action_press("attack")
	await _until(func() -> bool: return iris.is_finishing())
	Input.action_release("attack")
	await _until(func() -> bool: return not iris.is_attacking(), 90)
	_check(iris.yarn == 2, "dormir a la pesadilla da 1 hilo (%d)" % iris.yarn)
	iris._set_yarn(iris.yarn + 10)
	_check(iris.yarn == iris.max_yarn, "el hilo no pasa de %d" % iris.max_yarn)
	iris.global_position = spawn
	await _frames(20)

	# Arroparse: cura 1 y gasta 1 por segundo mantenido, y encadena.
	iris.health = 3
	Input.action_press("wrap")
	await _until(func() -> bool: return iris.is_wrapping())
	await _frames(_secs(iris.wrap_time) + 1)
	_check(iris.health == 4 and iris.yarn == 2, "1 s arropada cura 1 y gasta 1 (%d, %d)" % [iris.health, iris.yarn])
	await _frames(_secs(iris.wrap_time) + 1)
	_check(iris.health == 5 and iris.yarn == 1, "mantenido, encadena otro (%d, %d)" % [iris.health, iris.yarn])
	await _frames(2)
	_check(not iris.is_wrapping(), "con la vida llena deja de arroparse")
	Input.action_release("wrap")
	await _frames(2)

	# Con vida llena o sin hilo no empieza.
	Input.action_press("wrap")
	await _frames(5)
	_check(not iris.is_wrapping(), "con la vida llena no empieza")
	Input.action_release("wrap")
	iris.health = 4
	iris._set_yarn(0)
	Input.action_press("wrap")
	await _frames(5)
	_check(not iris.is_wrapping(), "sin hilo no empieza")
	Input.action_release("wrap")
	iris._set_yarn(2)
	await _frames(2)

	# Soltar antes corta sin curar ni gastar.
	Input.action_press("wrap")
	await _until(func() -> bool: return iris.is_wrapping())
	await _frames(_secs(iris.wrap_time * 0.5))
	Input.action_release("wrap")
	await _frames(3)
	_check(not iris.is_wrapping() and iris.health == 4 and iris.yarn == 2, "soltar antes no cura ni gasta")

	# Arropada no se mueve; un golpe la corta.
	Input.action_press("wrap")
	await _until(func() -> bool: return iris.is_wrapping())
	await _frames(5)
	var x := iris.global_position.x
	Input.action_press("move_right")
	await _frames(20)
	_check(absf(iris.global_position.x - x) < 1.0 and iris.is_wrapping(), "arropada no se mueve aunque pulses dirección (%.1f px)" % (iris.global_position.x - x))
	Input.action_release("move_right")
	_check(hit_front.call() == Iris.HitResult.HIT and not iris.is_wrapping(), "un golpe corta el arroparse")
	_check(iris.health == 3 and iris.yarn == 2, "cortado, no cura ni gasta (%d, %d)" % [iris.health, iris.yarn])
	Input.action_release("wrap")
	await _wait_vulnerable(iris)

	# También en el aire.
	Input.action_press("jump")
	await _until(func() -> bool: return not iris.is_on_floor())
	Input.action_release("jump")
	Input.action_press("wrap")
	await _frames(3)
	_check(iris.is_wrapping() and not iris.is_on_floor(), "se puede arropar en el aire")
	var y := iris.global_position.y
	await _frames(20)
	_check(absf(iris.global_position.y - y) < 0.5 and not iris.is_on_floor(), "arropada en el aire se queda suspendida (%.1f px)" % (iris.global_position.y - y))
	await _frames(_secs(iris.wrap_time))
	_check(iris.health == 4 and not iris.is_on_floor(), "suspendida, se cura igual (%d)" % iris.health)
	Input.action_release("wrap")
	await _until(func() -> bool: return iris.is_on_floor(), 90)
	_check(iris.is_on_floor(), "al soltar, cae")
	await _frames(5)

	# Derrota y vuelta al inicio.
	var defeats := [0]
	iris.defeated.connect(func() -> void: defeats[0] += 1)
	iris.global_position = spawn + Vector2(300, 0)
	await _frames(5)
	iris.health = 1
	hit_front.call()
	_check(iris.health == 0 and iris.is_defeated() and defeats[0] == 1, "a 0 de vida emite defeated una vez")
	_check(hit_front.call() == Iris.HitResult.IMMUNE, "derrotada no recibe ataques")
	await _frames(_secs(iris.respawn_delay) + 2)
	_check(not iris.is_defeated() and iris.health == iris.max_health, "al cabo de %.1f s vuelve con la vida llena" % iris.respawn_delay)
	_check(absf(iris.global_position.x - iris._spawn_position.x) < 1.0 and absf(iris.global_position.y - iris._spawn_position.y) < 15.0, "reaparece en el inicio (%s, inicio %s)" % [iris.global_position, iris._spawn_position])

	print("Fallos: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
