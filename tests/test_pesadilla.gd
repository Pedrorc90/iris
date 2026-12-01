extends SceneTree
## Prueba de la pesadilla de prueba: acercarse, dos ataques, descanso y estados sin ataque.
## Uso: godot --headless --path . --script tests/test_pesadilla.gd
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


func _run() -> void:
	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	var pesadilla: PesadillaPrueba = scene.get_node("PesadillaPrueba")
	var received: Array[int] = []
	iris.attack_received.connect(func(_r: Iris.HitResult, _s: Node2D) -> void: received.append(Engine.get_physics_frames()))

	# Se acerca y se para a la distancia de cada ataque; con Iris quieta, los dos la alcanzan.
	var weight := pesadilla.claw_weight
	for which in [PesadillaPrueba.Attack.CLAW, PesadillaPrueba.Attack.PECK]:
		var name := "zarpazo" if which == PesadillaPrueba.Attack.CLAW else "picotazo"
		var stop := pesadilla.attack_distance if which == PesadillaPrueba.Attack.CLAW else pesadilla.peck_distance
		pesadilla.claw_weight = 1.0 if which == PesadillaPrueba.Attack.CLAW else 0.0
		iris.global_position = pesadilla.global_position + Vector2(-500, -10)
		await _frames(2)
		pesadilla.state = PesadillaPrueba.State.CHASE
		received.clear()
		await _until(func() -> bool: return pesadilla.state == PesadillaPrueba.State.WINDUP, 400)
		var dx := absf(pesadilla.global_position.x - iris.global_position.x)
		_check(pesadilla.attack == which and absf(dx - stop) < 5.0, "para el %s se para a %.0f px de Iris (%.1f)" % [name, stop, dx])
		_check(pesadilla.facing == -1, "mira hacia Iris")
		await _until(func() -> bool: return pesadilla.state == PesadillaPrueba.State.REST, 60)
		_check(received.size() == 1, "el %s alcanza a Iris quieta, una vez (%d)" % [name, received.size()])
	pesadilla.claw_weight = weight

	# Cada ataque golpea al acabar su aviso.
	for which in [PesadillaPrueba.Attack.CLAW, PesadillaPrueba.Attack.PECK]:
		var name := "zarpazo" if which == PesadillaPrueba.Attack.CLAW else "picotazo"
		var windup := pesadilla.claw_windup if which == PesadillaPrueba.Attack.CLAW else pesadilla.peck_windup
		iris.global_position = pesadilla.global_position + Vector2(-140, -10)
		await _frames(2)
		received.clear()
		pesadilla.start_attack(which)
		var start := Engine.get_physics_frames()
		await _until(func() -> bool: return pesadilla.is_cueing(), 60)
		var cue_ticks := Engine.get_physics_frames() - start
		var cue_lead := _secs(windup) - cue_ticks
		_check(absi(cue_lead - _secs(pesadilla.cue_time)) <= 2 and pesadilla.get_node("Fill").color == PesadillaPrueba.CUE_COLOR,
				"el %s destella en verde %.2f s antes de golpear (%d ticks)" % [name, pesadilla.cue_time, cue_lead])
		await _until(func() -> bool: return pesadilla.state == PesadillaPrueba.State.REST, 60)
		var ticks := received[0] - start if received.size() > 0 else -1
		_check(received.size() == 1 and absi(ticks - _secs(windup)) <= 2, "el %s golpea al acabar su aviso de %.2f s (%d ticks)" % [name, windup, ticks])

	# Durante el descanso no se gira.
	iris.global_position = pesadilla.global_position + Vector2(300, -10)
	await _frames(_secs(pesadilla.rest_time) - 10)
	_check(pesadilla.facing == -1 and pesadilla.state == PesadillaPrueba.State.REST, "durante el descanso no se gira")
	await _until(func() -> bool: return pesadilla.facing == 1, 30)
	_check(pesadilla.facing == 1, "al acabar el descanso se gira hacia Iris")

	# Desvelada y dormida no atacan.
	iris.global_position = pesadilla.global_position + Vector2(140, -10)
	await _frames(2)
	received.clear()
	pesadilla.resonance.add(pesadilla.resonance.max_value)
	await _frames(_secs(pesadilla.resonance.unsettled_time) - 10)
	_check(received.is_empty() and pesadilla.state == PesadillaPrueba.State.UNSETTLED, "Desvelada no ataca")
	pesadilla.hold_finisher()
	pesadilla.receive_finisher()
	await _frames(_secs(pesadilla.sleep_time) - 10)
	_check(received.is_empty() and pesadilla.is_asleep(), "dormida no ataca")
	await _until(func() -> bool: return not pesadilla.is_asleep(), 30)
	_check(pesadilla.resonance.value == 0.0, "despierta con la Resonancia a 0")

	# La elección respeta claw_weight.
	pesadilla.rng.seed = 12345
	var claws := 0
	for i in 200:
		if pesadilla.pick_attack() == PesadillaPrueba.Attack.CLAW:
			claws += 1
	var ratio := claws / 200.0
	_check(absf(ratio - pesadilla.claw_weight) <= 0.1, "elige zarpazo un %.0f %% de las veces (%.0f %%)" % [pesadilla.claw_weight * 100, ratio * 100])

	print("Fallos: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
