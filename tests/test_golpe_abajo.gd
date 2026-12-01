extends SceneTree
## Prueba del golpe hacia abajo de Iris y su rebote, sin ventana.
## Uso: godot --headless --path . --script tests/test_golpe_abajo.gd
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


## Diana en la capa pesadillas.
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


## Coloca a Iris quieta en el aire, lejos del suelo.
func _put_in_air(iris: Iris, at: Vector2) -> void:
	iris.global_position = at
	iris.velocity = Vector2.ZERO
	await _frames(2)


func _run() -> void:
	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	var pesadilla: PesadillaPrueba = scene.get_node("PesadillaPrueba")
	await _frames(30)
	iris.hit_landed.connect(func(_target: Node2D, step: int) -> void: _hits.append(step))
	var ground := iris.global_position

	# En el suelo, abajo + golpe es el golpe 1 del combo.
	Input.action_press("move_down")
	await _tap("attack")
	await physics_frame
	_check(iris.is_on_floor() and iris.combo_step == 1, "en el suelo, abajo + golpe es el golpe 1 (paso %d)" % iris.combo_step)
	Input.action_release("move_down")
	await _frames(40)

	# En el aire, abajo + golpe pincha hacia abajo y toca una vez.
	var air := ground + Vector2(-400, -500)
	_add_target(scene, air + Vector2(0, 150))
	await _put_in_air(iris, air)
	Input.action_press("move_down")
	await _tap("attack")
	await physics_frame
	_check(not iris.is_on_floor() and iris.combo_step == Iris.DOWN_STEP, "en el aire, abajo + golpe es el golpe hacia abajo (paso %d)" % iris.combo_step)
	Input.action_release("move_down")
	var hit_y := [0.0]
	iris.hit_landed.connect(func(_target: Node2D, _step: int) -> void: hit_y[0] = iris.global_position.y, CONNECT_ONE_SHOT)
	var peak := iris.global_position.y
	var hit_seen := false
	var chain_checked := false
	for i in 90:
		await physics_frame
		if not _hits.is_empty():
			hit_seen = true
			peak = minf(peak, iris.global_position.y)
		# Durante la recuperación, otro golpe no encadena combo.
		if not chain_checked and iris.attack_phase == Iris.AttackPhase.RECOVERY and iris.combo_step == Iris.DOWN_STEP:
			chain_checked = true
			await _tap("attack")
			_check(iris.combo_step != 2, "el golpe hacia abajo no encadena combo")
		if hit_seen and iris.velocity.y >= 0.0:
			break
	_check(_hits == [Iris.DOWN_STEP], "toca la diana una sola vez (%s)" % [_hits])
	var rise: float = hit_y[0] - peak
	_check(absf(rise - iris.bounce_height) <= 10.0, "rebota %.0f px (esperado %.0f ±10)" % [rise, iris.bounce_height])

	# Soltar el salto durante el rebote no lo corta.
	_hits.clear()
	await _frames(30)  # deja acabar el golpe que dejó en el búfer la comprobación del combo
	var air2 := ground + Vector2(300, -500)
	_add_target(scene, air2 + Vector2(0, 150))
	await _put_in_air(iris, air2)
	Input.action_press("move_down")
	await _tap("attack")
	await physics_frame
	Input.action_release("move_down")
	for i in 30:
		await physics_frame
		if not _hits.is_empty():
			break
	_check(not _hits.is_empty(), "el segundo golpe hacia abajo toca (paso %d)" % iris.combo_step)
	Input.action_press("jump")
	await physics_frame
	var v0 := iris.velocity.y
	Input.action_release("jump")
	await physics_frame
	_check(v0 < 0.0 and iris.velocity.y < v0 * 0.9, "soltar el salto no corta el rebote (%.0f → %.0f)" % [v0, iris.velocity.y])

	# Llena la Resonancia de la pesadilla con su propio valor.
	pesadilla.resonance.reset()
	pesadilla.receive_hit(Iris.DOWN_STEP)
	_check(is_equal_approx(pesadilla.resonance.value, pesadilla.down_hit_resonance), "suma down_hit_resonance (%.0f)" % pesadilla.resonance.value)

	quit(1 if _fallos > 0 else 0)
