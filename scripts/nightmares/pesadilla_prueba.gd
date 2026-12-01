class_name PesadillaPrueba
extends CharacterBody2D
## Pesadilla de prueba de la Fase 1: se acerca a Iris y elige entre un zarpazo lento y
## bien avisado y un picotazo rápido. El cuerpo se llena de abajo arriba y el golpe cae al llenarse.

@export_group("Movimiento")
## Velocidad al acercarse a Iris (px/s).
@export var walk_speed := 140.0
## Distancia horizontal a Iris a la que se para y ataca (px).
@export var attack_distance := 200.0
## Para picar se acerca hasta esta distancia antes del aviso (px).
@export var peck_distance := 130.0
## Gravedad (px/s²).
@export var gravity := 2400.0

@export_group("Ataques")
## Descanso entre ataques, sin girarse (s).
@export var rest_time := 0.8
## Aviso del zarpazo antes de golpear (s).
@export var claw_windup := 0.6
## Golpe del zarpazo (s).
@export var claw_active := 0.1
## Aviso del picotazo antes de golpear (s).
@export var peck_windup := 0.38
## Golpe del picotazo (s).
@export var peck_active := 0.08
## Probabilidad de elegir zarpazo; el resto, picotazo.
@export_range(0.0, 1.0) var claw_weight := 0.6
## Señal de «ya»: los últimos segundos del aviso, con el cuerpo lleno y en verde. Igual en los dos ataques.
@export var cue_time := 0.3

@export_group("Resonancia")
## Lo que le llena desviar un zarpazo.
@export var claw_deflect_resonance := 20.0
## Lo que le llena desviar un picotazo.
@export var peck_deflect_resonance := 25.0
## Lo que le llena cada golpe del combo de Iris (golpes 1, 2 y 3).
@export var hit_resonance: PackedFloat32Array = [8.0, 8.0, 16.0]
## Resonancia que le suma el golpe hacia abajo de Iris.
@export var down_hit_resonance := 8.0

@export_group("Remate")
## Segundos que duerme tras el remate antes de despertar con la Resonancia a 0.
@export var sleep_time := 3.0

enum State { CHASE, WINDUP, ACTIVE, REST, UNSETTLED, ASLEEP }
enum Attack { CLAW, PECK }

const CLAW_COLOR := Color(0.478, 0.271, 0.659, 1)
const PECK_COLOR := Color(0.9, 0.45, 0.15, 1)
const CUE_COLOR := Color(0.2, 0.85, 0.35, 1)
const ACTIVE_COLOR := Color(0.85, 0.2, 0.2, 1)
const UNSETTLED_COLOR := Color(0.95, 0.72, 0.18, 1)
const SLEEP_COLOR := Color(0.42, 0.5, 0.62, 1)
const BODY_SIZE := Vector2(110, 190)

var state := State.CHASE
var attack := Attack.CLAW
## 1 mirando a la derecha, -1 a la izquierda.
var facing := -1
var rng := RandomNumberGenerator.new()

var _state_left := 0.0
var _hit_this_attack: Array[Node2D] = []
var _player: Node2D
## Ataque elegido al entrar en distancia, a la espera de acercarse si es un picotazo; -1 si ninguno.
var _planned := -1

@onready var _body: Node2D = $Body
@onready var _fill: Polygon2D = $Fill
@onready var _hitboxes := { Attack.CLAW: $Body/ClawHitbox as Area2D, Attack.PECK: $Body/PeckHitbox as Area2D }
@onready var resonance: Resonance = $Resonance


func _ready() -> void:
	rng.randomize()
	add_to_group("nightmares")
	for hitbox: Area2D in _hitboxes.values():
		hitbox.monitoring = false
		hitbox.body_entered.connect(_on_attack_touched)
	resonance.unsettled.connect(_on_unsettled)
	resonance.settled.connect(_on_settled)
	_body.scale.x = facing


func _physics_process(delta: float) -> void:
	match state:
		State.CHASE:
			_chase()
		State.WINDUP:
			velocity.x = 0.0
			if _tick(delta):
				_start_active()
		State.ACTIVE:
			if _tick(delta):
				_start_rest()
		State.REST:
			if _tick(delta):
				state = State.CHASE
		State.UNSETTLED:
			velocity.x = 0.0
		State.ASLEEP:
			velocity.x = 0.0
			if _tick(delta):
				state = State.CHASE
	velocity.y += gravity * delta
	move_and_slide()
	_update_fill()


## Resta tiempo al estado actual; devuelve true si se ha acabado.
func _tick(delta: float) -> bool:
	_state_left -= delta
	return _state_left <= 0.0


func _chase() -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node2D
	if _player == null:
		velocity.x = 0.0
		return
	var dx := _player.global_position.x - global_position.x
	if absf(dx) > 0.5:
		facing = 1 if dx > 0.0 else -1
		_body.scale.x = facing
	if _planned < 0 and absf(dx) <= attack_distance:
		_planned = pick_attack()
	var reach := peck_distance if _planned == Attack.PECK else attack_distance
	if absf(dx) > reach:
		velocity.x = facing * walk_speed
	else:
		velocity.x = 0.0
		start_attack(_planned as Attack)


func pick_attack() -> Attack:
	return Attack.CLAW if rng.randf() < claw_weight else Attack.PECK


func start_attack(which: Attack) -> void:
	_planned = -1
	attack = which
	state = State.WINDUP
	_state_left = claw_windup if which == Attack.CLAW else peck_windup


func _start_active() -> void:
	_hit_this_attack.clear()
	_hitboxes[attack].monitoring = true
	state = State.ACTIVE
	_state_left = claw_active if attack == Attack.CLAW else peck_active


func _start_rest() -> void:
	_hitboxes_off()
	state = State.REST
	_state_left = rest_time


func _hitboxes_off() -> void:
	for hitbox: Area2D in _hitboxes.values():
		hitbox.monitoring = false


func _on_attack_touched(body: Node2D) -> void:
	if state != State.ACTIVE or body in _hit_this_attack or not body.has_method("receive_attack"):
		return
	_hit_this_attack.append(body)
	if body.receive_attack(self) == Iris.HitResult.DEFLECTED:
		resonance.add(claw_deflect_resonance if attack == Attack.CLAW else peck_deflect_resonance)


## Golpe de la horquilla de Iris (step 1-3). No interrumpe su ataque.
func receive_hit(step: int) -> void:
	if state == State.ASLEEP:
		return
	if step == Iris.DOWN_STEP:
		resonance.add(down_hit_resonance)
	elif step >= 1 and step <= hit_resonance.size():
		resonance.add(hit_resonance[step - 1])


## True durante la señal: el tramo final del aviso, justo antes de golpear.
func is_cueing() -> bool:
	return state == State.WINDUP and _state_left <= cue_time


func is_asleep() -> bool:
	return state == State.ASLEEP


func can_be_finished() -> bool:
	return resonance.is_unsettled() and state != State.ASLEEP


## Empieza un remate: la Desvelada se congela hasta que caiga el golpe.
func hold_finisher() -> void:
	resonance.hold(true)


## Cae el remate: se duerme.
func receive_finisher() -> void:
	_planned = -1
	resonance.reset()
	_hitboxes_off()
	state = State.ASLEEP
	_state_left = sleep_time


func _on_unsettled() -> void:
	_planned = -1
	_hitboxes_off()
	state = State.UNSETTLED


func _on_settled() -> void:
	if state == State.UNSETTLED:
		state = State.CHASE


## Respuesta visual provisional: el aviso llena el cuerpo de abajo arriba.
func _update_fill() -> void:
	var amount := 0.0
	var color := CLAW_COLOR
	match state:
		State.WINDUP:
			var windup := claw_windup if attack == Attack.CLAW else peck_windup
			var fill_time := maxf(windup - cue_time, 0.001)
			amount = clampf((windup - _state_left) / fill_time, 0.0, 1.0)
			color = CLAW_COLOR if attack == Attack.CLAW else PECK_COLOR
			if is_cueing():
				color = CUE_COLOR
		State.ACTIVE:
			amount = 1.0
			color = ACTIVE_COLOR
		State.UNSETTLED:
			amount = 1.0
			color = UNSETTLED_COLOR
		State.ASLEEP:
			amount = 1.0
			color = SLEEP_COLOR
	_fill.color = color
	var half := BODY_SIZE.x / 2.0
	var top := -BODY_SIZE.y * amount
	_fill.polygon = PackedVector2Array([Vector2(-half, top), Vector2(half, top), Vector2(half, 0), Vector2(-half, 0)])
