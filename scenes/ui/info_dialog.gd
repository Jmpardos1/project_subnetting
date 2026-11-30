class_name InfoDialogPanel
extends Control

signal closed

var title_label: Label
var summary_label: Label
var body_label: Label
var example_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 90
	_build()
	hide()

func show_page(page: Dictionary) -> void:
	title_label.text = str(page.get("title", "Ayuda"))
	summary_label.text = str(page.get("summary", ""))
	body_label.text = str(page.get("body", ""))
	example_label.text = "EJEMPLO\n" + str(page.get("example", ""))
	show()

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.03, 0.015, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(132, 70)
	panel.size = Vector2(376, 220)
	panel.add_theme_stylebox_override("panel", _box(Color("#b7b69a"), Color("#d6a84b"), 2))
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_color_override("font_color", Color("#172118"))
	title_label.add_theme_font_size_override("font_size", 17)
	header.add_child(title_label)
	var close_button := Button.new()
	close_button.text = "X"
	close_button.custom_minimum_size = Vector2(28, 24)
	close_button.tooltip_text = "Cerrar ayuda"
	close_button.pressed.connect(_close)
	header.add_child(close_button)

	var rule := HSeparator.new()
	rule.add_theme_color_override("separator", Color("#73765f"))
	column.add_child(rule)

	summary_label = Label.new()
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.add_theme_color_override("font_color", Color("#274733"))
	summary_label.add_theme_font_size_override("font_size", 11)
	column.add_child(summary_label)

	body_label = Label.new()
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.add_theme_color_override("font_color", Color("#172118"))
	body_label.add_theme_font_size_override("font_size", 10)
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body_label)

	var example_panel := PanelContainer.new()
	example_panel.add_theme_stylebox_override("panel", _box(Color("#93977b"), Color("#5e654f"), 1))
	column.add_child(example_panel)
	example_label = Label.new()
	example_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	example_label.add_theme_color_override("font_color", Color("#101710"))
	example_label.add_theme_font_size_override("font_size", 9)
	example_label.custom_minimum_size = Vector2(0, 42)
	example_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	example_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	example_panel.add_child(example_label)

func _close() -> void:
	hide()
	closed.emit()

func _box(color: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(width)
	style.corner_radius_top_left = 1
	style.corner_radius_top_right = 1
	style.corner_radius_bottom_left = 1
	style.corner_radius_bottom_right = 1
	return style

