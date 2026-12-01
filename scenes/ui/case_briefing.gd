class_name CaseBriefing
extends Control

signal finished
signal advanced

var character: ItCharacter
var speaker_label: Label
var role_label: Label
var dialogue_label: Label
var case_label: Label
var continue_button: Button
var dialogue_pages: Array[String] = []
var page_index := 0
var full_text := ""
var reveal_count := 0.0
var revealing := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 75
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	hide()

func play(ticket: Dictionary) -> void:
	var contact := str(ticket.get("it_contact", "Responsable de TI"))
	var role := str(ticket.get("it_role", "Tecnología · %s" % ticket.get("client", "Empresa")))
	character.configure(str(ticket.get("id", contact)))
	speaker_label.text = contact
	role_label.text = role
	case_label.text = "NUEVO PROYECTO · %s   /   %s" % [str(ticket.get("id", "")), str(ticket.get("difficulty", "CASO DE RED"))]
	dialogue_pages = []
	dialogue_pages.append(str(ticket.get("briefing", ticket.get("story", "Tenemos un proyecto de red."))))
	dialogue_pages.append("El bloque disponible es %s. Revisa la carpeta del proyecto para ver equipos, áreas y reglas antes de diseñar." % str(ticket.get("block", "")))
	if ticket.get("possible", true):
		dialogue_pages.append("Necesitamos una propuesta justificable. Puedes usar la calculadora, el manual y los bloques de la bandeja.")
	else:
		dialogue_pages.append("No asumas que todo pedido es realizable. Si los números no caben, espero un rechazo con el motivo técnico correcto.")
	page_index = 0
	show()
	modulate = Color(1, 1, 1, 0)
	position = Vector2(24, 0)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "modulate", Color.WHITE, 0.28)
	tween.tween_property(self, "position", Vector2.ZERO, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_show_page()

func _process(delta: float) -> void:
	if not visible or not revealing:
		return
	reveal_count += delta * 48.0
	dialogue_label.visible_characters = mini(int(reveal_count), full_text.length())
	if dialogue_label.visible_characters >= full_text.length():
		revealing = false
		continue_button.text = "CONTINUAR" if page_index < dialogue_pages.size() - 1 else "ABRIR EXPEDIENTE"

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color("#040a06")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var grid := Control.new()
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.draw.connect(func():
		for x in range(0, 640, 32): grid.draw_line(Vector2(x, 0), Vector2(x, 360), Color(0.1, 0.35, 0.2, 0.16), 1)
		for y in range(0, 360, 24): grid.draw_line(Vector2(0, y), Vector2(640, y), Color(0.1, 0.35, 0.2, 0.16), 1)
	)
	add_child(grid)
	case_label = Label.new()
	case_label.position = Vector2(24, 18)
	case_label.size = Vector2(590, 28)
	case_label.add_theme_color_override("font_color", Color("#d6a84b"))
	case_label.add_theme_font_size_override("font_size", 12)
	add_child(case_label)
	character = ItCharacter.new()
	character.position = Vector2(34, 70)
	character.size = Vector2(150, 220)
	add_child(character)

	var terminal := PanelContainer.new()
	terminal.position = Vector2(205, 62)
	terminal.size = Vector2(407, 238)
	var terminal_style := StyleBoxFlat.new()
	terminal_style.bg_color = Color("#0a1810")
	terminal_style.border_color = Color("#4e9b69")
	terminal_style.set_border_width_all(2)
	terminal.add_theme_stylebox_override("panel", terminal_style)
	add_child(terminal)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 16)
	terminal.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	speaker_label = Label.new()
	speaker_label.add_theme_color_override("font_color", Color("#72f19b"))
	speaker_label.add_theme_font_size_override("font_size", 18)
	column.add_child(speaker_label)
	role_label = Label.new()
	role_label.add_theme_color_override("font_color", Color("#7d9886"))
	role_label.add_theme_font_size_override("font_size", 9)
	column.add_child(role_label)
	var separator := HSeparator.new()
	separator.add_theme_color_override("separator", Color("#28583a"))
	column.add_child(separator)
	dialogue_label = Label.new()
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_label.add_theme_color_override("font_color", Color("#d6dfd5"))
	dialogue_label.add_theme_font_size_override("font_size", 12)
	column.add_child(dialogue_label)
	continue_button = Button.new()
	continue_button.text = "CONTINUAR"
	continue_button.custom_minimum_size = Vector2(0, 30)
	continue_button.pressed.connect(_advance)
	column.add_child(continue_button)

func _show_page() -> void:
	full_text = dialogue_pages[page_index]
	dialogue_label.text = full_text
	dialogue_label.visible_characters = 0
	reveal_count = 0.0
	revealing = true
	continue_button.text = "MOSTRAR TEXTO"

func _advance() -> void:
	advanced.emit()
	if revealing:
		dialogue_label.visible_characters = -1
		revealing = false
		continue_button.text = "CONTINUAR" if page_index < dialogue_pages.size() - 1 else "ABRIR EXPEDIENTE"
		return
	if page_index < dialogue_pages.size() - 1:
		page_index += 1
		_show_page()
	else:
		hide()
		finished.emit()

