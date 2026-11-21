class_name Resonance
extends Node2D
## Resonancia (postura) reutilizable: se llena al recibir, se vacía sola si deja de recibir
## y, llena, deja al dueño Desvelado unos segundos antes de volver a 0.
## Dibuja una barra provisional encima del dueño; se quita con el HUD de depuración (pieza 08).

## Ha cambiado el valor de la Resonancia.
signal changed(value: float, max_value: float)
## Se ha llenado: el dueño queda Desvelado.
signal unsettled
## Ha acabado la Desvelada y la Resonancia ha vuelto a 0.
signal settled

@export_group("Resonancia")
## Lo que cabe antes de quedar Desvelado.
@export var max_value := 100.0
## Segundos sin recibir antes de empezar a vaciarse.
@export var drain_delay := 1.0
## Velocidad de vaciado, en unidades por segundo.
@export var drain_rate := 40.0
## Segundos que dura la Desvelada.
@export var unsettled_time := 1.0

const BAR_SIZE := Vector2(120, 8)
const BAR_BACK := Color(0.078, 0.086, 0.102, 0.25)
const BAR_FILL := Color(0.478, 0.271, 0.659, 1)
const BAR_UNSETTLED := Color(0.95, 0.72, 0.18, 1)

var value := 0.0

var _drain_wait_left := 0.0
var _unsettled_left := 0.0
## Congelada: ni se vacía ni avanza la Desvelada (p. ej. mientras la rematan).
var _held := false


## Suma a la Resonancia. No hace nada mientras está Desvelada.
func add(amount: float) -> void:
	if is_unsettled() or amount <= 0.0:
		return
	_drain_wait_left = drain_delay
	_set_value(minf(value + amount, max_value))
	if value >= max_value:
		_unsettled_left = unsettled_time
		queue_redraw()
		unsettled.emit()


func is_unsettled() -> bool:
	return _unsettled_left > 0.0


## Congela o descongela la Resonancia tal como está.
func hold(enabled: bool) -> void:
	_held = enabled


## Vuelve a 0 sin emitir settled, y se descongela.
func reset() -> void:
	_held = false
	_unsettled_left = 0.0
	_drain_wait_left = 0.0
	_set_value(0.0)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _held:
		return
	if is_unsettled():
		_unsettled_left -= delta
		if _unsettled_left <= 0.0:
			_unsettled_left = 0.0
			_set_value(0.0)
			settled.emit()
		return
	if _drain_wait_left > 0.0:
		_drain_wait_left = maxf(_drain_wait_left - delta, 0.0)
	elif value > 0.0:
		_set_value(maxf(value - drain_rate * delta, 0.0))


func _set_value(new_value: float) -> void:
	if is_equal_approx(new_value, value):
		value = new_value
		return
	value = new_value
	changed.emit(value, max_value)
	queue_redraw()


func _draw() -> void:
	var origin := Vector2(-BAR_SIZE.x / 2.0, 0.0)
	draw_rect(Rect2(origin, BAR_SIZE), BAR_BACK)
	var ratio := value / max_value if max_value > 0.0 else 0.0
	var fill_color := BAR_UNSETTLED if is_unsettled() else BAR_FILL
	draw_rect(Rect2(origin, Vector2(BAR_SIZE.x * ratio, BAR_SIZE.y)), fill_color)
