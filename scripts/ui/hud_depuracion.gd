extends CanvasLayer
## HUD de depuración provisional (Fase 1): vida, hilo, Resonancias y ventana de desvío.
## Busca a Iris en el grupo «player» y a la pesadilla en «nightmares»; F3 (debug_hud) lo oculta.

@export_group("HUD")
## Tamaño del texto del panel.
@export var font_size := 26
## Si el panel sale visible al arrancar.
@export var start_visible := true

const TEXT_COLOR := Color(0.96, 0.94, 0.9, 1)
const PANEL_COLOR := Color(0.078, 0.086, 0.102, 0.82)
const BAR_BACK := Color(0.96, 0.94, 0.9, 0.18)
const BAR_FILL := Color(0.478, 0.271, 0.659, 1)
const UNSETTLED_COLOR := Color(0.95, 0.72, 0.18, 1)
const CELL_OFF := Color(0.96, 0.94, 0.9, 0.18)
const CELL_PERFECT := Color(0.95, 0.72, 0.18, 1)
const CELL_GUARD := Color(0.55, 0.55, 0.6, 1)
const BAR_SIZE := Vector2(260, 14)
const CELL_SIZE := Vector2(30, 22)

var iris: Node = null
var nightmare: Node = null

var health_label: Label
var iris_resonance_label: Label
var nightmare_resonance_label: Label
var note_label: Label
var timing_label: Label
var cells: Array[ColorRect] = []

var _iris_bar: ColorRect
var _nightmare_bar: ColorRect


func _ready() -> void:
	_build()
	visible = start_visible
	iris = get_tree().get_first_node_in_group("player")
	nightmare = get_tree().get_first_node_in_group("nightmares")
	if iris != null:
		iris.health_changed.connect(_on_health_changed.unbind(2))
		iris.yarn_changed.connect(_on_health_changed.unbind(1))
		iris.note_timing.connect(_on_note_timing)
		_on_health_changed()
		_connect_resonance(iris.resonance, iris_resonance_label, _iris_bar, "Iris")
	if nightmare != null:
		_connect_resonance(nightmare.resonance, nightmare_resonance_label, _nightmare_bar, "Pesadilla")
	_update_note_strip()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_hud"):
		visible = not visible


func _physics_process(_delta: float) -> void:
	_update_note_strip()
	if nightmare != null and nightmare.is_asleep():
		nightmare_resonance_label.text = "Pesadilla · dormida"


func _build() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(24, 24)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	health_label = _add_label(box)
	iris_resonance_label = _add_label(box)
	_iris_bar = _add_bar(box)
	nightmare_resonance_label = _add_label(box)
	_nightmare_bar = _add_bar(box)
	note_label = _add_label(box)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 4)
	box.add_child(strip)
	var count: int = 6
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		count = player.note_perfect_ticks
	for i in count:
		var cell := ColorRect.new()
		cell.custom_minimum_size = CELL_SIZE
		cell.color = CELL_OFF
		strip.add_child(cell)
		cells.append(cell)
	timing_label = _add_label(box)
	timing_label.text = "desvío · sin medida"


func _add_label(parent: Control) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	parent.add_child(label)
	return label


## Barra hecha de dos ColorRect: el fondo y el relleno (hijo) que se estira.
func _add_bar(parent: Control) -> ColorRect:
	var back := ColorRect.new()
	back.custom_minimum_size = BAR_SIZE
	back.color = BAR_BACK
	parent.add_child(back)
	var fill := ColorRect.new()
	fill.size = Vector2(0.0, BAR_SIZE.y)
	fill.color = BAR_FILL
	back.add_child(fill)
	return fill


func _connect_resonance(resonance: Resonance, label: Label, bar: ColorRect, who: String) -> void:
	var refresh := func() -> void:
		var unsettled := resonance.is_unsettled()
		label.text = "%s · %d/%d%s" % [who, roundi(resonance.value), roundi(resonance.max_value), " · DESVELADA" if unsettled else ""]
		var ratio := resonance.value / resonance.max_value if resonance.max_value > 0.0 else 0.0
		bar.size = Vector2(BAR_SIZE.x * ratio, BAR_SIZE.y)
		bar.color = UNSETTLED_COLOR if unsettled else BAR_FILL
	resonance.changed.connect(refresh.unbind(2))
	resonance.unsettled.connect(refresh)
	resonance.settled.connect(refresh)
	refresh.call()


func _on_health_changed() -> void:
	var hearts := "■".repeat(iris.health) + "□".repeat(iris.max_health - iris.health)
	health_label.text = "vida %s %d/%d · hilo %d/%d" % [hearts, iris.health, iris.max_health, iris.yarn, iris.max_yarn]


func _update_note_strip() -> void:
	var lit := 0
	var color := CELL_PERFECT
	var text := "nota · suelta"
	if iris != null and iris.note_phase == iris.NotePhase.PERFECT:
		lit = mini(iris.note_ticks() + 1, cells.size())
		text = "nota · ventana %d/%d" % [lit, cells.size()]
	elif iris != null and iris.note_phase == iris.NotePhase.GUARD:
		lit = cells.size()
		color = CELL_GUARD
		text = "nota · bloqueo"
	note_label.text = text
	for i in cells.size():
		cells[i].color = color if i < lit else CELL_OFF


func _on_note_timing(ticks: int) -> void:
	if ticks > 0:
		timing_label.text = "TARDE · %d ticks después" % ticks
	elif -ticks < cells.size():
		timing_label.text = "DESVÍO · %d ticks antes" % -ticks
	else:
		timing_label.text = "PRONTO · %d ticks antes" % -ticks
