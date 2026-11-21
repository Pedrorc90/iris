class_name Iris
extends CharacterBody2D
## Movimiento base de Iris: correr y saltar.
##
## Los valores son de partida (ver «Diseño en una página») y se ajustan
## jugando en la Fase 1. Todo se toca desde el Inspector sin abrir el código.

@export_group("Carrera")
## Velocidad máxima en px/s.
@export var run_speed := 420.0
## Cuánto tarda en arrancar (px/s²).
@export var acceleration := 3200.0
## Cuánto tarda en frenar al soltar (px/s²).
@export var deceleration := 3600.0
## Fracción del control horizontal que conserva en el aire.
@export_range(0.0, 1.0) var air_control := 0.8

@export_group("Salto")
## Altura máxima del salto en px.
@export var jump_height := 210.0
## Segundos hasta el punto más alto.
@export var time_to_peak := 0.38
## Segundos de caída desde el punto más alto (menos que la subida = salto con peso).
@export var time_to_fall := 0.30
## Al soltar el botón subiendo, la velocidad se multiplica por esto (salto corto).
@export_range(0.0, 1.0) var jump_cut := 0.45
## Margen para saltar justo después de dejar el borde.
@export var coyote_time := 0.10
## Margen para pulsar salto justo antes de tocar el suelo.
@export var jump_buffer := 0.12
## Velocidad máxima de caída en px/s.
@export var max_fall_speed := 1400.0

@export_group("Golpe")
## Fotogramas de animación por segundo; los tiempos del golpe se cuentan en estos fotogramas.
@export var attack_anim_fps := 12.0
## Fotogramas de anticipación antes de que el golpe toque.
@export_range(1, 10) var attack_windup_frames := 1
## Fotogramas con la hitbox encendida.
@export_range(1, 10) var attack_active_frames := 1
## Fotogramas de recuperación; pulsar golpe aquí encadena el siguiente del combo.
@export_range(1, 10) var attack_recovery_frames := 3
## Margen para pulsar golpe antes de que se pueda encadenar (s).
@export var attack_buffer := 0.15
## Fracción de la velocidad de carrera que conserva al golpear en el suelo.
@export_range(0.0, 1.0) var attack_move_factor := 0.2

@export_group("Nota")
## Ticks de física con desvío perfecto desde que se pulsa la nota (6 = 100 ms a 60 fps).
@export_range(1, 30) var note_perfect_ticks := 6
## Fracción de la velocidad de carrera que conserva con la nota mantenida.
@export_range(0.0, 1.0) var guard_move_factor := 0.35
## Velocidad del empujón hacia atrás al bloquear (px/s).
@export var block_push_speed := 480.0

@export_group("Resonancia")
## Lo que llena a Iris cada bloqueo; llena, queda Desvelada y aturdida.
@export var block_resonance := 25.0

@export_group("Remate")
## Fotogramas de anticipación del remate, a attack_anim_fps.
@export_range(1, 10) var finisher_windup_frames := 3
## Fotogramas activos: en el primero duerme a la pesadilla.
@export_range(1, 10) var finisher_active_frames := 1
## Fotogramas de recuperación; la nota no los corta.
@export_range(1, 10) var finisher_recovery_frames := 4

@export_group("Vida")
## Golpes que aguanta Iris.
@export_range(1, 20) var max_health := 5
## Segundos de invulnerabilidad tras recibir un golpe.
@export var hurt_invulnerable_time := 0.6
## Segundos desde la derrota hasta reaparecer en el inicio.
@export var respawn_delay := 1.0

@export_group("Arroparse")
## Segundos que tiene que mantener arroparse para recuperar 1 golpe.
@export var wrap_time := 1.0
## Hilo máximo que puede llevar.
@export_range(0, 10) var max_yarn := 3
## Hilo que da cada pesadilla dormida con el remate.
@export_range(0, 10) var yarn_per_sleep := 1
## Hilo al empezar.
@export_range(0, 10) var start_yarn := 1

## Ha cambiado la vida de Iris.
signal health_changed(health: int, max_health: int)
## Ha cambiado el hilo que lleva Iris.
signal yarn_changed(yarn: int)
## Iris se ha quedado sin vida.
signal defeated

## Un golpe del combo ha tocado algo de la capa pesadillas.
signal hit_landed(target: Node2D, step: int)
## Un ataque ha llegado a Iris: desviado, bloqueado, recibido o ignorado durante el remate.
signal attack_received(result: HitResult, source: Node2D)
## El remate ha dormido a una pesadilla.
signal nightmare_slept(target: Node)
## Distancia en ticks entre la pulsación de la nota y un ataque por delante:
## negativa si pulsó antes del golpe, positiva si pulsó después.
signal note_timing(ticks: int)

enum AttackPhase { NONE, WINDUP, ACTIVE, RECOVERY }
enum NotePhase { NONE, PERFECT, GUARD }
enum HitResult { DEFLECTED, BLOCKED, HIT, IMMUNE }

const COMBO_LENGTH := 3
## Rotación de la horquilla (rad) en cada fase: alzada, golpe abajo, vuelta.
const FORK_POSES := { AttackPhase.NONE: 0.0, AttackPhase.WINDUP: -0.7, AttackPhase.ACTIVE: 1.9, AttackPhase.RECOVERY: 1.2 }
## Horquilla inclinada hacia delante mientras suena la nota.
const FORK_NOTE_POSE := 0.35
## Horquilla muy alzada en la anticipación del remate.
const FORK_FINISHER_WINDUP_POSE := -1.5
const FORK_COLOR := Color(0.078, 0.086, 0.102, 1)
const DEFLECT_COLOR := Color(0.95, 0.72, 0.18, 1)
const BLOCK_COLOR := Color(0.55, 0.55, 0.6, 1)
## Duración de los destellos provisionales, en ticks.
const FLASH_TICKS := 8
## Color al que se va llenando la capa mientras se arropa.
const WRAP_COLOR := Color(0.96, 0.94, 0.9, 1)
## Hasta cuántos ticks después de un golpe recibido se mide «llegaste tarde».
const LATE_WINDOW_TICKS := 30
## Ticks que se ve la lectura provisional de la nota encima de Iris.
const TIMING_LABEL_TICKS := 90

## 1 mirando a la derecha, -1 a la izquierda.
var facing := 1
var attack_phase := AttackPhase.NONE
## Golpe del combo en curso (1-3); 0 si no está golpeando.
var combo_step := 0
var note_phase := NotePhase.NONE
## Pesadilla fijada por el remate en curso; null si no está rematando.
var finisher_target: Node = null
var health := 0
var yarn := 0

var _coyote_left := 0.0
var _buffer_left := 0.0
var _attack_buffer_left := 0.0
var _phase_ticks_left := 0
var _hit_targets: Array[Node2D] = []
var _note_ticks := 0
## La nota se pulsó durante el fotograma activo del golpe: suena en cuanto acabe.
var _note_pending := false
var _flash_ticks_left := 0
var _blink_ticks_left := 0
var _ticks_since_front_hit := LATE_WINDOW_TICKS
var _timing_label_ticks_left := 0
## Lectura provisional de la nota; la sustituirá el HUD de depuración (pieza 08).
var _timing_label: Label
## Lectura provisional de vida e hilo; la sustituirá el HUD de depuración (pieza 08).
var _status_label: Label
var _invulnerable_left := 0.0
var _wrapping := false
var _wrap_left := 0.0
var _defeated_left := 0.0
var _spawn_position := Vector2.ZERO
var _cape_color := Color.WHITE

@onready var _body: Node2D = $Body
@onready var _cape: Polygon2D = $Body/Cape
@onready var _fork_pivot: Node2D = $Body/ForkPivot
@onready var _fork: Line2D = $Body/ForkPivot/Fork
@onready var _hitboxes: Array[Area2D] = [$Body/Hitboxes/Hit1, $Body/Hitboxes/Hit2, $Body/Hitboxes/Hit3]
@onready var resonance: Resonance = $Resonance
@onready var _finisher_reach: Area2D = $Body/FinisherReach


func _ready() -> void:
	for hitbox in _hitboxes:
		hitbox.monitoring = false
		hitbox.body_entered.connect(_on_hitbox_touched)
		hitbox.area_entered.connect(_on_hitbox_touched)
	_timing_label = Label.new()
	_timing_label.position = Vector2(-160, -250)
	_timing_label.size = Vector2(320, 40)
	_timing_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timing_label.add_theme_font_size_override("font_size", 26)
	_timing_label.add_theme_color_override("font_color", FORK_COLOR)
	_timing_label.visible = false
	add_child(_timing_label)
	note_timing.connect(_show_note_timing)
	_status_label = Label.new()
	_status_label.position = Vector2(-160, -300)
	_status_label.size = Vector2(320, 40)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 26)
	_status_label.add_theme_color_override("font_color", FORK_COLOR)
	add_child(_status_label)
	_cape_color = _cape.color
	_spawn_position = global_position
	_set_health(max_health)
	_set_yarn(start_yarn)


func _physics_process(delta: float) -> void:
	if is_defeated():
		_update_defeat(delta)
		return
	var on_floor := is_on_floor()
	_update_timers(delta, on_floor)
	if is_stunned():
		_update_stun(delta)
	else:
		_update_wrap(delta)
		if not is_wrapping():
			_update_note()
			_update_attack(delta)
	_update_feedback()
	if is_wrapping():
		_brake(delta, on_floor)
	elif not is_stunned():
		_move_horizontal(delta, on_floor)
		_jump()
	if not is_wrapping():
		_apply_gravity(delta)
	move_and_slide()


func _update_timers(delta: float, on_floor: bool) -> void:
	_coyote_left = coyote_time if on_floor else maxf(_coyote_left - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		_buffer_left = jump_buffer
	else:
		_buffer_left = maxf(_buffer_left - delta, 0.0)
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)


## Arroparse: mantenerlo wrap_time cura 1 golpe y gasta 1 hilo; encadena mientras se mantenga.
func _update_wrap(delta: float) -> void:
	if not Input.is_action_pressed("wrap"):
		_stop_wrap()
		return
	if not is_wrapping():
		if _can_start_wrap():
			_wrapping = true
			_wrap_left = wrap_time
		return
	_wrap_left -= delta
	if _wrap_left > 0.0:
		return
	_set_health(health + 1)
	_set_yarn(yarn - 1)
	if _can_start_wrap():
		_wrap_left = wrap_time
	else:
		_stop_wrap()


func _can_start_wrap() -> bool:
	return health < max_health and yarn >= 1 and not is_attacking() and not is_noting()


func is_wrapping() -> bool:
	return _wrapping


func _stop_wrap() -> void:
	_wrapping = false
	_cape.color = _cape_color


## Arropada no responde a la dirección y frena; en el aire se queda suspendida.
func _brake(delta: float, on_floor: bool) -> void:
	velocity.x = move_toward(velocity.x, 0.0, deceleration * delta)
	if not on_floor:
		velocity.y = 0.0
	_buffer_left = 0.0


func _set_health(value: int) -> void:
	health = clampi(value, 0, max_health)
	health_changed.emit(health, max_health)
	_update_status_label()


func _set_yarn(value: int) -> void:
	yarn = clampi(value, 0, max_yarn)
	yarn_changed.emit(yarn)
	_update_status_label()


func _update_status_label() -> void:
	if _status_label != null:
		_status_label.text = "vida %d/%d · hilo %d" % [health, max_health, yarn]


func is_defeated() -> bool:
	return _defeated_left > 0.0


func _defeat() -> void:
	_stop_wrap()
	_cancel_attack()
	note_phase = NotePhase.NONE
	_note_pending = false
	resonance.reset()
	resonance.visible = false
	velocity = Vector2.ZERO
	_blink_ticks_left = 0
	_body.visible = false
	_defeated_left = respawn_delay
	defeated.emit()


func _update_defeat(delta: float) -> void:
	_defeated_left = maxf(_defeated_left - delta, 0.0)
	if is_defeated():
		return
	global_position = _spawn_position
	velocity = Vector2.ZERO
	_invulnerable_left = 0.0
	_body.visible = true
	resonance.visible = true
	_set_health(max_health)


func _update_note() -> void:
	if not Input.is_action_pressed("note"):
		note_phase = NotePhase.NONE
		_note_pending = false
		return
	if Input.is_action_just_pressed("note") or _note_pending:
		if attack_phase == AttackPhase.ACTIVE or is_finishing():
			_note_pending = true  # el fotograma activo y el remate se respetan
			return
		_note_pending = false
		_cancel_attack()
		note_phase = NotePhase.PERFECT
		_note_ticks = 0
		if _ticks_since_front_hit < LATE_WINDOW_TICKS:
			note_timing.emit(_ticks_since_front_hit)
			_ticks_since_front_hit = LATE_WINDOW_TICKS
		return
	if note_phase == NotePhase.NONE:
		return
	_note_ticks += 1
	if note_phase == NotePhase.PERFECT and _note_ticks >= note_perfect_ticks:
		note_phase = NotePhase.GUARD


func _cancel_attack() -> void:
	for hitbox in _hitboxes:
		hitbox.monitoring = false
	attack_phase = AttackPhase.NONE
	combo_step = 0
	finisher_target = null
	_attack_buffer_left = 0.0


## Iris Desvelada: aturdida, sin nota ni golpe y frenando hasta que vuelva a 0.
func is_stunned() -> bool:
	return resonance.is_unsettled()


func _update_stun(delta: float) -> void:
	_stop_wrap()
	_cancel_attack()
	note_phase = NotePhase.NONE
	_note_pending = false
	_buffer_left = 0.0
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, deceleration * delta)


## Entrada de cualquier ataque de pesadilla. Devuelve si Iris lo desvió, lo bloqueó o lo recibió.
func receive_attack(source: Node2D) -> HitResult:
	if is_finishing() or is_defeated() or _invulnerable_left > 0.0:
		attack_received.emit(HitResult.IMMUNE, source)
		return HitResult.IMMUNE
	var from_front := (source.global_position.x - global_position.x) * facing >= 0.0
	var result := HitResult.HIT
	if from_front and note_phase == NotePhase.PERFECT:
		result = HitResult.DEFLECTED
	elif from_front and note_phase == NotePhase.GUARD:
		result = HitResult.BLOCKED
		resonance.add(block_resonance)
	if from_front and is_noting():
		note_timing.emit(-_note_ticks)
	elif from_front:
		_ticks_since_front_hit = 0
	match result:
		HitResult.DEFLECTED:
			_flash_fork(DEFLECT_COLOR)
		HitResult.BLOCKED:
			_flash_fork(BLOCK_COLOR)
			velocity.x = -facing * block_push_speed
		HitResult.HIT:
			_stop_wrap()
			_invulnerable_left = hurt_invulnerable_time
			_blink_ticks_left = maxi(roundi(hurt_invulnerable_time * Engine.physics_ticks_per_second), 1)
	attack_received.emit(result, source)
	if result == HitResult.HIT:
		_set_health(health - 1)
		if health <= 0:
			_defeat()
	return result


func is_noting() -> bool:
	return note_phase != NotePhase.NONE


func _flash_fork(color: Color) -> void:
	_fork.default_color = color
	_flash_ticks_left = FLASH_TICKS


## Respuesta visual provisional hasta la Fase 2: pose de la horquilla, destellos y parpadeo.
func _update_feedback() -> void:
	if is_noting():
		_fork_pivot.rotation = FORK_NOTE_POSE
	elif is_finishing() and attack_phase == AttackPhase.WINDUP:
		_fork_pivot.rotation = FORK_FINISHER_WINDUP_POSE
	else:
		_fork_pivot.rotation = FORK_POSES[attack_phase]
	if is_wrapping():
		_cape.color = _cape_color.lerp(WRAP_COLOR, clampf(1.0 - _wrap_left / wrap_time, 0.0, 1.0))
	if _flash_ticks_left > 0:
		_flash_ticks_left -= 1
		if _flash_ticks_left == 0:
			_fork.default_color = FORK_COLOR
	if _blink_ticks_left > 0:
		_blink_ticks_left -= 1
		_body.visible = _blink_ticks_left % 4 < 2
	_ticks_since_front_hit = mini(_ticks_since_front_hit + 1, LATE_WINDOW_TICKS)
	if _timing_label_ticks_left > 0:
		_timing_label_ticks_left -= 1
		_timing_label.visible = _timing_label_ticks_left > 0


func _show_note_timing(ticks: int) -> void:
	if ticks > 0:
		_timing_label.text = "TARDE · %d ticks después del golpe" % ticks
	elif -ticks < note_perfect_ticks:
		_timing_label.text = "DESVÍO · %d ticks antes del golpe" % -ticks
	else:
		_timing_label.text = "PRONTO · %d ticks antes (ventana %d)" % [-ticks, note_perfect_ticks]
	_timing_label.visible = true
	_timing_label_ticks_left = TIMING_LABEL_TICKS


func _update_attack(delta: float) -> void:
	if Input.is_action_just_pressed("attack"):
		_attack_buffer_left = attack_buffer
	else:
		_attack_buffer_left = maxf(_attack_buffer_left - delta, 0.0)
	if attack_phase != AttackPhase.NONE:
		_phase_ticks_left -= 1
		if _phase_ticks_left <= 0:
			_advance_attack_phase()
	if _attack_buffer_left <= 0.0:
		return
	var target := _find_finisher_target()
	if target != null:
		_attack_buffer_left = 0.0
		_start_finisher(target)
	elif _can_start_attack():
		_attack_buffer_left = 0.0
		_start_attack(combo_step + 1 if attack_phase == AttackPhase.RECOVERY else 1)


## Pesadilla Desvelada a su alcance por delante, si puede empezar un remate ahora.
func _find_finisher_target() -> Node:
	if is_noting() or is_finishing():
		return null
	if attack_phase != AttackPhase.NONE and attack_phase != AttackPhase.RECOVERY:
		return null
	var candidates: Array[Node] = []
	candidates.append_array(_finisher_reach.get_overlapping_areas())
	candidates.append_array(_finisher_reach.get_overlapping_bodies())
	for candidate in candidates:
		# La hurtbox suele ser hija de quien recibe el remate.
		var receiver: Node = candidate if candidate.has_method("can_be_finished") else candidate.get_parent()
		if receiver != null and receiver.has_method("can_be_finished") and receiver.can_be_finished():
			return receiver
	return null


func _start_finisher(target: Node) -> void:
	_cancel_attack()
	finisher_target = target
	target.hold_finisher()
	_set_attack_phase(AttackPhase.WINDUP, finisher_windup_frames)


func is_finishing() -> bool:
	return finisher_target != null


func _can_start_attack() -> bool:
	if is_noting() or is_finishing():
		return false
	return attack_phase == AttackPhase.NONE \
		or (attack_phase == AttackPhase.RECOVERY and combo_step < COMBO_LENGTH)


func _start_attack(step: int) -> void:
	combo_step = step
	_set_attack_phase(AttackPhase.WINDUP, attack_windup_frames)


func _advance_attack_phase() -> void:
	if is_finishing():
		_advance_finisher_phase()
		return
	match attack_phase:
		AttackPhase.WINDUP:
			_hit_targets.clear()
			_hitboxes[combo_step - 1].monitoring = true
			_set_attack_phase(AttackPhase.ACTIVE, attack_active_frames)
		AttackPhase.ACTIVE:
			_hitboxes[combo_step - 1].monitoring = false
			_set_attack_phase(AttackPhase.RECOVERY, attack_recovery_frames)
		AttackPhase.RECOVERY:
			combo_step = 0
			attack_phase = AttackPhase.NONE


func _advance_finisher_phase() -> void:
	match attack_phase:
		AttackPhase.WINDUP:
			finisher_target.receive_finisher()
			_set_yarn(yarn + yarn_per_sleep)
			_flash_fork(DEFLECT_COLOR)
			nightmare_slept.emit(finisher_target)
			_set_attack_phase(AttackPhase.ACTIVE, finisher_active_frames)
		AttackPhase.ACTIVE:
			_set_attack_phase(AttackPhase.RECOVERY, finisher_recovery_frames)
		AttackPhase.RECOVERY:
			finisher_target = null
			attack_phase = AttackPhase.NONE


func _set_attack_phase(phase: AttackPhase, anim_frames: int) -> void:
	attack_phase = phase
	_phase_ticks_left = maxi(roundi(anim_frames * Engine.physics_ticks_per_second / attack_anim_fps), 1)


func _on_hitbox_touched(target: Node2D) -> void:
	if attack_phase != AttackPhase.ACTIVE or target in _hit_targets:
		return
	_hit_targets.append(target)
	hit_landed.emit(target, combo_step)
	# La hurtbox suele ser hija de quien recibe el golpe.
	var receiver: Node = target if target.has_method("receive_hit") else target.get_parent()
	if receiver != null and receiver.has_method("receive_hit"):
		receiver.receive_hit(combo_step)


func is_attacking() -> bool:
	return attack_phase != AttackPhase.NONE


func _move_horizontal(delta: float, on_floor: bool) -> void:
	var attacking := is_attacking()
	if attacking and not on_floor:
		return  # en el aire mantiene la inercia
	var dir := Input.get_axis("move_left", "move_right")
	var speed_factor := 1.0
	if attacking:
		speed_factor = attack_move_factor
	elif is_noting():
		speed_factor = guard_move_factor
	var target_speed := dir * run_speed * speed_factor
	var rate := acceleration if absf(dir) > 0.01 else deceleration
	if not on_floor:
		rate *= air_control
	velocity.x = move_toward(velocity.x, target_speed, rate * delta)
	if absf(dir) > 0.01 and not attacking and not is_noting():
		facing = 1 if dir > 0.0 else -1
		_body.scale.x = facing


func _jump() -> void:
	if _buffer_left > 0.0 and _coyote_left > 0.0:
		velocity.y = jump_velocity()
		_buffer_left = 0.0
		_coyote_left = 0.0
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut


func _apply_gravity(delta: float) -> void:
	var gravity := gravity_up() if velocity.y < 0.0 else gravity_down()
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


## Velocidad inicial para alcanzar jump_height en time_to_peak.
func jump_velocity() -> float:
	return -2.0 * jump_height / time_to_peak


func gravity_up() -> float:
	return 2.0 * jump_height / (time_to_peak * time_to_peak)


func gravity_down() -> float:
	return 2.0 * jump_height / (time_to_fall * time_to_fall)
