extends SceneTree
## Prueba de movimiento de Iris, sin ventana.
## Uso: godot --headless --path . --script tests/test_movimiento.gd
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


func _run() -> void:
	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	await _frames(30)
	_check(iris.is_on_floor(), "Iris empieza en el suelo")

	var x0 := iris.position.x
	Input.action_press("move_right")
	await _frames(60)
	Input.action_release("move_right")
	_check(is_equal_approx(iris.velocity.x, iris.run_speed), "alcanza la velocidad de carrera")
	_check(iris.position.x - x0 > 300.0, "avanza a la derecha")
	await _frames(40)

	var y0 := iris.position.y
	var min_y := y0
	Input.action_press("jump")
	for i in 40:
		await physics_frame
		min_y = minf(min_y, iris.position.y)
	Input.action_release("jump")
	var largo := y0 - min_y
	_check(absf(largo - iris.jump_height) < iris.jump_height * 0.1, "salto largo cerca de jump_height (%.0f px)" % largo)
	await _frames(60)
	_check(iris.is_on_floor(), "vuelve al suelo")

	y0 = iris.position.y
	min_y = y0
	Input.action_press("jump")
	await _frames(4)
	Input.action_release("jump")
	for i in 60:
		await physics_frame
		min_y = minf(min_y, iris.position.y)
	_check(y0 - min_y < largo * 0.6, "soltar pronto da un salto corto (%.0f px)" % (y0 - min_y))

	Input.action_press("move_left")
	await _frames(10)
	Input.action_release("move_left")
	_check(iris.facing == -1, "se gira a la izquierda")

	print("Fallos: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
