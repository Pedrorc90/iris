class_name IrisAnimator
extends Node
## Elige la animación del rig según el estado de Iris, sin cambiar su lógica: solo lee lo que iris.gd ya expone.
## Los golpes van sincronizados por fase (anticipación, activo, recuperación), no por reloj,
## para que el fotograma activo coincida siempre con la hitbox.

@export_group("Animación")
## Por debajo de esta velocidad horizontal (px/s) se ve el reposo aunque Iris aún se deslice.
@export var run_threshold := 40.0
## Duración del destello del diapasón al desviar o bloquear, en ticks de física.
@export var flash_ticks := 8
## Segundos quieta en reposo hasta que bosteza y se le cierran los ojos.
@export var long_idle_time := 6.0
## Segundos sin golpear ni tocar la nota hasta que guarda el diapasón y se sube la capucha.
@export var sheathe_time := 2.0
## Segundos que dura el bostezo antes de quedarse somnolienta.
@export var yawn_time := 1.5

## Fotogramas por segundo con los que están guardadas las animaciones (solo sirve para buscar el fotograma).
const ANIM_FPS := 12.0
const HURT_FRAMES := 3
const FORK_PATH := "Body/Rig/Skeleton/Hips/Torso/ArmFrontUpper/ArmFrontLower/HandFront/Fork/Fork"
## Piezas que cambian al sacar el diapasón (iris_rig.json, rules): las de la capucha salen y entran las del arma.
const HOOD_PIECES := ["HoodBackInk", "HoodRimInk", "Brooch", "HandFrontOpen"]
const WEAPON_PIECES := ["HairLong", "HoodFallenInk", "Ear", "Lock", "Fork", "HandFrontFist"]
const EXPRESSIONS := ["tierna", "decidida", "asustada", "triste", "somnolienta", "bostezo"]
const FLASH_SHADER := preload("res://shaders/flash.gdshader")

## Animación en curso (para las pruebas y el HUD).
var current := ""
## Fotograma en curso de una animación sincronizada; −1 si la animación va sola.
var frame := -1
## Si el diapasón está fuera (y la capucha caída).
var weapon_drawn := false
## Expresión que se ve (sufijo de expr_*).
var expression := "tierna"

var _phase_key := ""
var _phase_ticks := 0
var _hurt_ticks := -1
var _flash_left := 0
var _flash_material: ShaderMaterial
var _calm_time := 0.0
var _idle_time := 0.0
var _pieces := {}

@onready var _iris: Iris = get_parent()
@onready var _player: AnimationPlayer = get_parent().get_node("AnimationPlayer")
@onready var _fork_sprite: Sprite2D = get_parent().get_node(FORK_PATH)


func _ready() -> void:
	_iris.attack_received.connect(_on_attack_received)
	_flash_material = ShaderMaterial.new()
	_flash_material.shader = FLASH_SHADER
	_fork_sprite.material = _flash_material
	var rig := get_parent().get_node("Body/Rig")
	for piece_name: String in HOOD_PIECES + WEAPON_PIECES:
		_pieces[piece_name] = _piece(rig, piece_name)
	for e: String in EXPRESSIONS:
		_pieces[e] = _piece(rig, "Expr" + e.to_pascal_case())
	_apply_weapon(false)
	_apply_expression("tierna")


func _physics_process(delta: float) -> void:
	_update_flash()
	if _iris.is_stunned() or _iris.is_defeated():
		_hurt_ticks = -1
		_loop("stun")
	elif _hurt_ticks >= 0:
		_play_hurt()
	elif _iris.is_finishing():
		_play_phased("finisher", [_iris.finisher_windup_frames, _iris.finisher_active_frames, _iris.finisher_recovery_frames])
	elif _iris.is_attacking():
		if _iris.combo_step == Iris.DOWN_STEP:
			_play_phased("down_attack", [_iris.attack_windup_frames, _iris.down_attack_active_frames, _iris.attack_recovery_frames])
		else:
			_play_phased("attack_%d" % _iris.combo_step, [_iris.attack_windup_frames, _iris.attack_active_frames, _iris.attack_recovery_frames])
	elif _iris.is_noting():
		_loop("note")
	elif _iris.is_wrapping():
		_loop("wrap")
	elif not _iris.is_on_floor():
		_loop("jump_up" if _iris.velocity.y < 0.0 else "fall")
	elif absf(_iris.velocity.x) > run_threshold:
		_loop("run")
	else:
		_loop("idle")
	if not _is_phased(current):
		_phase_key = ""
	_update_weapon_and_face(delta)


## Arma fuera al pelear y guardada tras sheathe_time de calma; expresión según lo que pasa.
func _update_weapon_and_face(delta: float) -> void:
	var fighting := _is_phased(current) or current == "note"
	_calm_time = 0.0 if fighting else _calm_time + delta
	var drawn := fighting or (weapon_drawn and _calm_time < sheathe_time)
	if drawn != weapon_drawn:
		_apply_weapon(drawn)
	_idle_time = _idle_time + delta if current == "idle" and not weapon_drawn else 0.0
	var face := "decidida" if weapon_drawn else "tierna"
	if current == "hurt":
		face = "asustada"
	elif current == "stun":
		face = "triste"
	elif _idle_time >= long_idle_time:
		face = "bostezo" if _idle_time < long_idle_time + yawn_time else "somnolienta"
	if face != expression:
		_apply_expression(face)


func _apply_weapon(drawn: bool) -> void:
	weapon_drawn = drawn
	for piece_name: String in HOOD_PIECES:
		_pieces[piece_name].visible = not drawn
	for piece_name: String in WEAPON_PIECES:
		_pieces[piece_name].visible = drawn


func _apply_expression(face: String) -> void:
	expression = face
	for e: String in EXPRESSIONS:
		_pieces[e].visible = e == face


## Pieza pintable del rig por nombre (el diapasón comparte nombre con su hueso).
func _piece(rig: Node, piece_name: String) -> CanvasItem:
	for n in rig.find_children(piece_name, "", true, false):
		if n is Sprite2D or n is Polygon2D:
			return n
	push_error("IrisAnimator: falta la pieza %s" % piece_name)
	return null


## Animación que corre sola (en bucle o de una vez); empieza desde el principio al entrar.
func _loop(anim: String) -> void:
	frame = -1
	if current != anim:
		current = anim
		_player.play(anim)


## Golpes y remate: el fotograma sale de la fase en curso y de los ticks que lleva en ella.
func _play_phased(anim: String, counts: Array) -> void:
	var phase: int = _iris.attack_phase
	var key := "%s:%d" % [anim, phase]
	if key != _phase_key:
		_phase_key = key
		_phase_ticks = 0
	else:
		_phase_ticks += 1
	var start := 0
	var index := phase - Iris.AttackPhase.WINDUP  # 0 anticipación, 1 activo, 2 recuperación
	for i in index:
		start += counts[i]
	# Los golpes cuentan sus fotogramas a la velocidad de iris.gd, no a la de la animación guardada.
	var in_phase := mini(_ticks_to_frames(_phase_ticks, _iris.attack_anim_fps), counts[index] - 1)
	_seek(anim, start + in_phase)


func _play_hurt() -> void:
	var f := _ticks_to_frames(_hurt_ticks, ANIM_FPS)
	if f >= HURT_FRAMES:
		_hurt_ticks = -1
		current = ""  # vuelve a elegir en el siguiente tick
		return
	_seek("hurt", f)
	_hurt_ticks += 1


func _seek(anim: String, at_frame: int) -> void:
	if current != anim or _player.is_playing():
		current = anim
		_player.play(anim)
		_player.pause()
	frame = at_frame
	_player.seek(at_frame / ANIM_FPS, true)


func _ticks_to_frames(ticks: int, fps: float) -> int:
	return floori(ticks * fps / Engine.physics_ticks_per_second)


func _is_phased(anim: String) -> bool:
	return anim.begins_with("attack_") or anim == "down_attack" or anim == "finisher"


func _on_attack_received(result: Iris.HitResult, _source: Node2D) -> void:
	match result:
		Iris.HitResult.HIT:
			_hurt_ticks = 0
		Iris.HitResult.DEFLECTED:
			_flash(Iris.DEFLECT_COLOR)
		Iris.HitResult.BLOCKED:
			_flash(Iris.BLOCK_COLOR)


func _flash(color: Color) -> void:
	_flash_material.set_shader_parameter("flash_color", color)
	_flash_material.set_shader_parameter("flash_amount", 1.0)
	_flash_left = flash_ticks


func _update_flash() -> void:
	if _flash_left <= 0:
		return
	_flash_left -= 1
	if _flash_left == 0:
		_flash_material.set_shader_parameter("flash_amount", 0.0)
