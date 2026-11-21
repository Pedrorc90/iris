class_name Metronomo
extends Node2D
## Dummy provisional para practicar la nota: ataca hacia la izquierda a ritmo fijo.
## Se ilumina antes de cada ataque. Se borra cuando llegue la pesadilla de prueba (pieza 06).

@export_group("Ritmo")
## Segundos entre el inicio de un ataque y el siguiente.
@export var interval := 1.5
## Segundos que se ilumina avisando antes de atacar.
@export var warning_time := 0.5
## Segundos que la hitbox del ataque está encendida.
@export var active_time := 0.1

@export_group("Resonancia")
## Lo que le llena cada ataque que Iris desvía.
@export var deflect_resonance := 34.0
## Lo que le llena cada golpe del combo de Iris (golpes 1, 2 y 3).
@export var hit_resonance: PackedFloat32Array = [8.0, 8.0, 16.0]

@export_group("Remate")
## Segundos que duerme tras el remate antes de despertar con la Resonancia a 0.
@export var sleep_time := 3.0

const WARNING_COLOR := Color(0.478, 0.271, 0.659, 1)
const ACTIVE_COLOR := Color(0.85, 0.2, 0.2, 1)
const UNSETTLED_COLOR := Color(0.95, 0.72, 0.18, 1)
const SLEEP_COLOR := Color(0.42, 0.5, 0.62, 1)
const BOX_SIZE := Vector2(80, 140)

var _time := 0.0
var _hit_this_attack: Array[Node2D] = []
var _sleep_left := 0.0

@onready var _fill: Polygon2D = $Fill
@onready var _hitbox: Area2D = $Hitbox
@onready var resonance: Resonance = $Resonance


func _ready() -> void:
	_hitbox.monitoring = false
	_hitbox.body_entered.connect(_on_body_entered)
	resonance.settled.connect(_on_settled)


func _physics_process(delta: float) -> void:
	if is_asleep():
		_sleep_left = maxf(_sleep_left - delta, 0.0)
		_hitbox.monitoring = false
		_fill.color = SLEEP_COLOR
		_set_fill(1.0)
		if not is_asleep():
			resonance.visible = true
			_time = 0.0
		return
	if resonance.is_unsettled():
		# Desvelado: no ataca; es la ventana del remate.
		_hitbox.monitoring = false
		_fill.color = UNSETTLED_COLOR
		_set_fill(1.0)
		return
	_time = fmod(_time + delta, interval)
	var attack_start := interval - active_time
	var warning_start := attack_start - warning_time
	var active := _time >= attack_start
	if active and not _hitbox.monitoring:
		_hit_this_attack.clear()
	_hitbox.monitoring = active
	# El aviso llena la caja de abajo arriba; el golpe cae justo cuando está llena.
	var fill := 0.0
	if active:
		fill = 1.0
	elif _time >= warning_start:
		fill = (_time - warning_start) / warning_time
	_fill.color = ACTIVE_COLOR if active else WARNING_COLOR
	_set_fill(fill)


func _set_fill(amount: float) -> void:
	var half := BOX_SIZE.x / 2.0
	var top := -BOX_SIZE.y * amount
	_fill.polygon = PackedVector2Array([Vector2(-half, top), Vector2(half, top), Vector2(half, 0), Vector2(-half, 0)])


func _on_body_entered(body: Node2D) -> void:
	if body in _hit_this_attack or not body.has_method("receive_attack"):
		return
	_hit_this_attack.append(body)
	if body.receive_attack(self) == Iris.HitResult.DEFLECTED:
		resonance.add(deflect_resonance)


## Golpe de la horquilla de Iris (step 1-3).
func receive_hit(step: int) -> void:
	if is_asleep():
		return
	if step >= 1 and step <= hit_resonance.size():
		resonance.add(hit_resonance[step - 1])


func is_asleep() -> bool:
	return _sleep_left > 0.0


func can_be_finished() -> bool:
	return resonance.is_unsettled() and not is_asleep()


## Empieza un remate: la Desvelada se congela hasta que caiga el golpe.
func hold_finisher() -> void:
	resonance.hold(true)


## Cae el remate: se duerme.
func receive_finisher() -> void:
	resonance.reset()
	resonance.visible = false
	_hitbox.monitoring = false
	_sleep_left = sleep_time


func _on_settled() -> void:
	_time = 0.0
