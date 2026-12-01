class_name TutorialOverlay
extends Control

signal completed

var steps: Array = []
var targets: Dictionary = {}
var step_index := 0
var title_label: Label
var body_label: Label
var count_label: Label
var back_button: Button
var next_button: Button
var card: PanelContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 80
	_build()
	hide()

func start(value: Array, target_map: Dictionary) -> void:
	steps = value
	targets = target_map
	step_index = 0
	show()
	_refresh()

func _build() -> void:
	card = PanelContainer.new()
	card.size = Vector2(360, 136)
	card.add_theme_stylebox_override("panel", _box(Color("#0b1a11"), Color("#66f099"), 2))
	add_child(card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	margin.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_color_override("font_color", Color("#80ffa8"))
	title_label.add_theme_font_size_override("font_size", 13)
	header.add_child(title_label)
	count_label = Label.new()
	count_label.add_theme_color_override("font_color", Color("#d6a84b"))
	count_label.add_theme_font_size_override("font_size", 9)
	header.add_child(count_label)
	body_label = Label.new()
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_label.add_theme_color_override("font_color", Color("#d6dfd5"))
	body_label.add_theme_font_size_override("font_size", 10)
	column.add_child(body_label)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(actions)
	back_button = Button.new()
	back_button.text = "ANTERIOR"
	back_button.custom_minimum_size = Vector2(76, 24)
	back_button.pressed.connect(_previous)
	actions.add_child(back_button)
	next_button = Button.new()
	next_button.text = "SIGUIENTE"
	next_button.custom_minimum_size = Vector2(82, 24)
	next_button.pressed.connect(_next)
	actions.add_child(next_button)

func _refresh() -> void:
	if steps.is_empty():
		_finish()
		return
	var step: Dictionary = steps[step_index]
	title_label.text = str(step.get("title", "Tutorial"))
	body_label.text = str(step.get("body", ""))
	count_label.text = "%d / %d" % [step_index + 1, steps.size()]
	back_button.disabled = step_index == 0
	next_button.text = "ENTENDIDO" if step_index == steps.size() - 1 else "SIGUIENTE"
	var target: Control = targets.get(str(step.get("target", "")), null)
	var target_center := Vector2(320, 180)
	if is_instance_valid(target):
		target_center = target.get_global_rect().get_center()
	if target_center.x < 230.0:
		card.position = Vector2(272, 24)
	elif target_center.x > 410.0:
		card.position = Vector2(16, 216 if target_center.y < 180.0 else 14)
	else:
		card.position = Vector2(140, 216 if target_center.y < 180.0 else 14)
	queue_redraw()

func _draw() -> void:
	if not visible or steps.is_empty():
		return
	var step: Dictionary = steps[step_index]
	var target: Control = targets.get(str(step.get("target", "")), null)
	var shade := Color(0.0, 0.02, 0.01, 0.72)
	if not is_instance_valid(target):
		draw_rect(Rect2(Vector2.ZERO, size), shade, true)
		return
	var global_rect: Rect2 = target.get_global_rect()
	var top_left: Vector2 = global_rect.position - global_position - Vector2(3, 3)
	var rect := Rect2(top_left, global_rect.size + Vector2(6, 6)).intersection(Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(0, 0, size.x, maxf(0, rect.position.y)), shade, true)
	draw_rect(Rect2(0, rect.end.y, size.x, maxf(0, size.y - rect.end.y)), shade, true)
	draw_rect(Rect2(0, rect.position.y, maxf(0, rect.position.x), rect.size.y), shade, true)
	draw_rect(Rect2(rect.end.x, rect.position.y, maxf(0, size.x - rect.end.x), rect.size.y), shade, true)
	draw_rect(rect, Color("#72f19b"), false, 2.0)

func _previous() -> void:
	step_index = maxi(0, step_index - 1)
	_refresh()

func _next() -> void:
	if step_index >= steps.size() - 1:
		_finish()
	else:
		step_index += 1
		_refresh()

func _finish() -> void:
	hide()
	completed.emit()

func _box(color: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(width)
	return style

