class_name OfficeWindow
extends PanelContainer

signal closed

var body: VBoxContainer
var title_label: Label
var dragging := false
var drag_offset := Vector2.ZERO

func setup(title: String, window_size: Vector2) -> void:
	size = window_size
	z_index = 60
	mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#b7b69a")
	style.border_color = Color("#d6a84b")
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 28)
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.gui_input.connect(_header_input)
	column.add_child(header)
	title_label = Label.new()
	title_label.text = "  %s" % title
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_color_override("font_color", Color("#172118"))
	title_label.add_theme_font_size_override("font_size", 12)
	header.add_child(title_label)
	var drag_hint := Label.new()
	drag_hint.text = "ARRASTRAR"
	drag_hint.add_theme_color_override("font_color", Color("#61664f"))
	drag_hint.add_theme_font_size_override("font_size", 7)
	header.add_child(drag_hint)
	var close_button := Button.new()
	close_button.text = "X"
	close_button.custom_minimum_size = Vector2(30, 24)
	close_button.pressed.connect(_close)
	header.add_child(close_button)
	var rule := HSeparator.new()
	rule.add_theme_color_override("separator", Color("#676b54"))
	column.add_child(rule)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	column.add_child(margin)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	margin.add_child(body)

func _header_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		drag_offset = get_global_mouse_position() - global_position
	elif event is InputEventMouseMotion and dragging:
		var next := get_global_mouse_position() - drag_offset
		position = Vector2(clampf(next.x, 0, 640 - size.x), clampf(next.y, 34, 360 - size.y))

func _close() -> void:
	hide()
	closed.emit()

func show_animated() -> void:
	show()
	move_to_front()
	pivot_offset = size * 0.5
	modulate = Color(1, 1, 1, 0)
	scale = Vector2(0.94, 0.94)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "modulate", Color.WHITE, 0.16)
	tween.tween_property(self, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

