extends SceneTree
## Prueba del golpe de horquilla de Iris, sin ventana.
## Uso: godot --headless --path . --script tests/test_golpe.gd
## Sale con código 0 si todo pasa y 1 si algo falla.

var _fallos := 0
var _hits: Array[int] = []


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


## Diana en la capa pesadillas, delante de Iris, a la altura del pecho.
func _add_target(scene: Node, at: Vector2) -> StaticBody2D:
	var target := StaticBody2D.new()
	target.collision_layer = 4
	target.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(60, 60)
	shape.shape = rect
	target.add_child(shape)
	target.position = at
	scene.add_child(target)
	return target


func _run() -> void:
	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	await _frames(30)
	_add_target(scene, iris.position + Vector2(100, -100))
	iris.hit_landed.connect(func(_target: Node2D, step: int) -> void: _hits.append(step))
	await _frames(2)

	# Un golpe suelto: anticipación sin daño, luego toca una vez, luego vuelve a reposo.
	await _tap("attack")
	await physics_frame
	_check(iris.attack_phase == Iris.AttackPhase.WINDUP and iris.combo_step == 1, "pulsar golpe empieza la anticipación del golpe 1")
	await _frames(3)
	_check(_hits.is_empty(), "la anticipación no hace daño")
	await _frames(10)
	_check(_hits == [1], "el golpe 1 toca la diana una sola vez")
	await _frames(20)
	_check(iris.attack_phase == Iris.AttackPhase.NONE and iris.combo_step == 0, "sin más pulsaciones el combo vuelve a reposo")

	# Combo completo: cada pulsación durante el golpe encadena el siguiente.
	_hits.clear()
	var max_step := 0
	for i in 4:
		await _tap("attack")
		for f in 12:
			await physics_frame
			max_step = maxi(max_step, iris.combo_step)
	await _frames(40)
	_check(_hits == [1, 2, 3], "el combo encadena los golpes 1, 2 y 3 (%s)" % [_hits])
	_check(max_step == Iris.COMBO_LENGTH, "no hay cuarto golpe")
	_check(iris.attack_phase == Iris.AttackPhase.NONE, "tras el golpe 3 vuelve a reposo")

	# La hitbox sigue a la orientación: mirando a la izquierda no toca la diana de la derecha.
	_hits.clear()
	Input.action_press("move_left")
	await _frames(3)
	Input.action_release("move_left")
	await _frames(20)
	await _tap("attack")
	await _frames(40)
	_check(iris.facing == -1 and _hits.is_empty(), "mirando a la izquierda no golpea detrás")

	# En el suelo frena al golpear y no se gira.
	Input.action_press("move_right")
	await _frames(40)
	await _tap("attack")
	await _frames(12)
	var slow := iris.run_speed * iris.attack_move_factor
	_check(absf(iris.velocity.x - slow) < 1.0, "golpeando en el suelo va a %.0f px/s (%.0f)" % [slow, iris.velocity.x])
	Input.action_release("move_right")
	Input.action_press("move_left")
	await _frames(5)
	Input.action_release("move_left")
	_check(iris.facing == 1, "no se gira a mitad de golpe")

	print("Fallos: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
