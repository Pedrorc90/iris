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

## Un golpe del combo ha tocado algo de la capa pesadillas.
signal hit_landed(target: Node2D, step: int)

enum AttackPhase { NONE, WINDUP, ACTIVE, RECOVERY }

const COMBO_LENGTH := 3
## Rotación de la horquilla (rad) en cada fase: alzada, golpe abajo, vuelta.
const FORK_POSES := { AttackPhase.NONE: 0.0, AttackPhase.WINDUP: -0.7, AttackPhase.ACTIVE: 1.9, AttackPhase.RECOVERY: 1.2 }

## 1 mirando a la derecha, -1 a la izquierda.
var facing := 1
var attack_phase := AttackPhase.NONE
## Golpe del combo en curso (1-3); 0 si no está golpeando.
var combo_step := 0

var _coyote_left := 0.0
var _buffer_left := 0.0
var _attack_buffer_left := 0.0
var _phase_ticks_left := 0
var _hit_targets: Array[Node2D] = []

@onready var _body: Node2D = $Body
@onready var _fork_pivot: Node2D = $Body/ForkPivot
@onready var _hitboxes: Array[Area2D] = [$Body/Hitboxes/Hit1, $Body/Hitboxes/Hit2, $Body/Hitboxes/Hit3]


func _ready() -> void:
	for hitbox in _hitboxes:
		hitbox.monitoring = false
		hitbox.body_entered.connect(_on_hitbox_touched)
		hitbox.area_entered.connect(_on_hitbox_touched)


func _physics_process(delta: float) -> void:
	var on_floor := is_on_floor()
	_update_timers(delta, on_floor)
	_update_attack(delta)
	_move_horizontal(delta, on_floor)
	_jump()
	_apply_gravity(delta)
	move_and_slide()


func _update_timers(delta: float, on_floor: bool) -> void:
	_coyote_left = coyote_time if on_floor else maxf(_coyote_left - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		_buffer_left = jump_buffer
	else:
		_buffer_left = maxf(_buffer_left - delta, 0.0)


func _update_attack(delta: float) -> void:
	if Input.is_action_just_pressed("attack"):
		_attack_buffer_left = attack_buffer
	else:
		_attack_buffer_left = maxf(_attack_buffer_left - delta, 0.0)
	if attack_phase != AttackPhase.NONE:
		_phase_ticks_left -= 1
		if _phase_ticks_left <= 0:
			_advance_attack_phase()
	if _attack_buffer_left > 0.0 and _can_start_attack():
		_attack_buffer_left = 0.0
		_start_attack(combo_step + 1 if attack_phase == AttackPhase.RECOVERY else 1)
	_fork_pivot.rotation = FORK_POSES[attack_phase]


func _can_start_attack() -> bool:
	return attack_phase == AttackPhase.NONE \
		or (attack_phase == AttackPhase.RECOVERY and combo_step < COMBO_LENGTH)


func _start_attack(step: int) -> void:
	combo_step = step
	_set_attack_phase(AttackPhase.WINDUP, attack_windup_frames)


func _advance_attack_phase() -> void:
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


func _set_attack_phase(phase: AttackPhase, anim_frames: int) -> void:
	attack_phase = phase
	_phase_ticks_left = maxi(roundi(anim_frames * Engine.physics_ticks_per_second / attack_anim_fps), 1)


func _on_hitbox_touched(target: Node2D) -> void:
	if attack_phase != AttackPhase.ACTIVE or target in _hit_targets:
		return
	_hit_targets.append(target)
	hit_landed.emit(target, combo_step)


func is_attacking() -> bool:
	return attack_phase != AttackPhase.NONE


func _move_horizontal(delta: float, on_floor: bool) -> void:
	var attacking := is_attacking()
	if attacking and not on_floor:
		return  # en el aire mantiene la inercia
	var dir := Input.get_axis("move_left", "move_right")
	var target_speed := dir * run_speed * (attack_move_factor if attacking else 1.0)
	var rate := acceleration if absf(dir) > 0.01 else deceleration
	if not on_floor:
		rate *= air_control
	velocity.x = move_toward(velocity.x, target_speed, rate * delta)
	if absf(dir) > 0.01 and not attacking:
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
