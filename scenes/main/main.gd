extends Control

const BG := Color("#06100a")
const PANEL := Color("#0b1a11")
const PANEL_ALT := Color("#102519")
const BORDER := Color("#28583a")
const PHOSPHOR := Color("#72f19b")
const PHOSPHOR_DIM := Color("#5fa474")
const AMBER := Color("#d6a84b")
const PAPER := Color("#b7b69a")
const PAPER_DARK := Color("#92947a")
const INK := Color("#172118")
const TEXT := Color("#d6dfd5")
const MUTED := Color("#82998a")
const ERROR := Color("#c35b55")

var tickets: Array = []
var manual_pages: Dictionary = {}
var tutorial_steps: Array = []
var ticket: Dictionary = {}
var row_controls: Dictionary = {}
var section_targets: Dictionary = {}
var planned_subnets: Dictionary = {}

var day_label: Label
var case_label: Label
var score_label: Label
var ticket_code_label: Label
var client_label: Label
var story_label: Label
var block_label: Label
var requirements_box: VBoxContainer
var hint_label: Label
var hint_button: Button
var rows_box: VBoxContainer
var table_header: HBoxContainer
var ruler: AddressRuler
var approve_button: Button
var reject_button: Button
var reject_reason: OptionButton
var design_scroll: ScrollContainer
var vlan_controls: VBoxContainer
var trunk_check: CheckBox
var l3_check: CheckBox
var info_dialog: InfoDialogPanel
var tutorial: TutorialOverlay
var briefing: CaseBriefing
var token_tray: HBoxContainer
var project_window: OfficeWindow
var project_content: VBoxContainer
var calculator_window: OfficeWindow
var calculator_hosts: LineEdit
var calculator_network: LineEdit
var calculator_gateway: CheckBox
var calculator_output: Label
var sound: SoundBoard
var sound_button: Button
var result_layer: Control
var result_dim: ColorRect
var result_panel: PanelContainer
var result_title: Label
var result_body: VBoxContainer
var result_action: Button
var result_success := false
var result_final := false

func _ready() -> void:
	_load_content()
	SaveSystem.load_game()
	_build_theme()
	_build_interface()
	_load_ticket(clampi(GameState.current_ticket, 0, tickets.size() - 1))

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(result_layer) and result_layer.visible:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			_result_action_pressed()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("open_manual"):
		_show_info("fundamentos")
	elif event.is_action_pressed("open_project"):
		_toggle_project_window()
	elif event.is_action_pressed("open_calculator"):
		_toggle_calculator_window()
	elif event.is_action_pressed("toggle_sound"):
		_toggle_sound()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F11:
		_toggle_fullscreen()
	elif event.is_action_pressed("ui_cancel"):
		if is_instance_valid(project_window):
			project_window.hide()
		if is_instance_valid(calculator_window):
			calculator_window.hide()

func _load_content() -> void:
	for path in ["res://data/tickets/day1.json", "res://data/tickets/day2.json", "res://data/tickets/day3.json"]:
		var value = _read_json(path)
		if typeof(value) == TYPE_ARRAY:
			tickets.append_array(value)
	var manual = _read_json("res://data/manual/pages.json")
	if typeof(manual) == TYPE_DICTIONARY:
		manual_pages = manual
	var lesson = _read_json("res://data/lessons/day1.json")
	if typeof(lesson) == TYPE_ARRAY:
		tutorial_steps = lesson

func _read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("No se pudo abrir %s" % path)
		return null
	var value = JSON.parse_string(file.get_as_text())
	if value == null:
		push_error("JSON inválido: %s" % path)
	return value

func _build_theme() -> void:
	var ui_theme := Theme.new()
	ui_theme.default_font_size = 9
	ui_theme.set_color("font_color", "Label", TEXT)
	ui_theme.set_color("font_color", "Button", TEXT)
	ui_theme.set_color("font_hover_color", "Button", PHOSPHOR)
	ui_theme.set_color("font_pressed_color", "Button", BG)
	ui_theme.set_color("font_color", "LineEdit", PHOSPHOR)
	ui_theme.set_color("caret_color", "LineEdit", AMBER)
	ui_theme.set_color("font_color", "CheckBox", TEXT)
	ui_theme.set_color("font_color", "OptionButton", TEXT)
	ui_theme.set_stylebox("normal", "Button", _box(PANEL_ALT, BORDER, 1))
	ui_theme.set_stylebox("hover", "Button", _box(Color("#173524"), PHOSPHOR_DIM, 1))
	ui_theme.set_stylebox("pressed", "Button", _box(PHOSPHOR, PHOSPHOR, 1))
	ui_theme.set_stylebox("focus", "Button", _box(Color("#173524"), AMBER, 1))
	ui_theme.set_stylebox("normal", "LineEdit", _box(Color("#06100a"), BORDER, 1))
	ui_theme.set_stylebox("focus", "LineEdit", _box(Color("#07150d"), PHOSPHOR, 1))
	ui_theme.set_stylebox("read_only", "LineEdit", _box(Color("#101710"), BORDER, 1))
	ui_theme.set_stylebox("normal", "OptionButton", _box(PANEL_ALT, BORDER, 1))
	ui_theme.set_stylebox("hover", "OptionButton", _box(Color("#173524"), PHOSPHOR_DIM, 1))
	ui_theme.set_stylebox("pressed", "OptionButton", _box(PHOSPHOR, PHOSPHOR, 1))
	ui_theme.set_stylebox("panel", "PanelContainer", _box(PANEL, BORDER, 1))
	theme = ui_theme

func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	sound = SoundBoard.new()
	add_child(sound)

	_build_top_bar()
	_build_client_panel()
	_build_workspace()
	_build_office_tools()

	info_dialog = InfoDialogPanel.new()
	add_child(info_dialog)
	tutorial = TutorialOverlay.new()
	tutorial.completed.connect(_tutorial_completed)
	add_child(tutorial)
	briefing = CaseBriefing.new()
	briefing.finished.connect(_briefing_finished)
	briefing.advanced.connect(sound.play_click)
	add_child(briefing)
	_build_result_overlay()

	var scanlines := ScanlineOverlay.new()
	scanlines.z_index = 100
	add_child(scanlines)

func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.position = Vector2(0, 0)
	bar.size = Vector2(640, 34)
	bar.add_theme_stylebox_override("panel", _box(Color("#08160e"), PHOSPHOR_DIM, 1))
	add_child(bar)
	var margin := _margin(8, 5, 8, 4)
	bar.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	margin.add_child(row)
	var mark := Label.new()
	mark.text = "/24"
	mark.add_theme_color_override("font_color", BG)
	mark.add_theme_color_override("font_shadow_color", PHOSPHOR)
	mark.add_theme_constant_override("shadow_offset_x", 1)
	mark.add_theme_constant_override("shadow_offset_y", 1)
	mark.add_theme_font_size_override("font_size", 13)
	row.add_child(mark)
	var title := Label.new()
	title.text = "SUBNETTING: MISIÓN /24"
	title.add_theme_color_override("font_color", PHOSPHOR)
	title.add_theme_font_size_override("font_size", 12)
	row.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	day_label = _status_label("DÍA 1")
	case_label = _status_label("TUTORIAL")
	score_label = _status_label("PTS 1000")
	row.add_child(day_label)
	row.add_child(case_label)
	row.add_child(score_label)
	var project_button := Button.new()
	project_button.text = "CARPETA"
	project_button.tooltip_text = "Abrir las especificaciones del proyecto"
	project_button.pressed.connect(_toggle_project_window)
	row.add_child(project_button)
	section_targets["proyecto"] = project_button
	var calculator_button := Button.new()
	calculator_button.text = "CALC."
	calculator_button.tooltip_text = "Abrir la calculadora de subredes"
	calculator_button.pressed.connect(_toggle_calculator_window)
	row.add_child(calculator_button)
	section_targets["calculadora"] = calculator_button
	var manual_button := Button.new()
	manual_button.text = "MANUAL"
	manual_button.tooltip_text = "Abrir el manual en cualquier momento"
	manual_button.pressed.connect(_show_info.bind("fundamentos"))
	row.add_child(manual_button)
	section_targets["ayuda"] = manual_button
	sound_button = Button.new()
	sound_button.text = "SFX"
	sound_button.tooltip_text = "Activar o silenciar efectos [S]"
	sound_button.custom_minimum_size = Vector2(32, 0)
	sound_button.pressed.connect(_toggle_sound)
	row.add_child(sound_button)

func _build_client_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(8, 42)
	panel.size = Vector2(184, 310)
	panel.add_theme_stylebox_override("panel", _box(PANEL, BORDER, 1))
	add_child(panel)
	section_targets["solicitud"] = panel
	var margin := _margin(8, 8, 8, 8)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	margin.add_child(column)

	var header := _section_header("VENTANILLA · EXPEDIENTE", "solicitud")
	column.add_child(header)
	ticket_code_label = Label.new()
	ticket_code_label.add_theme_color_override("font_color", AMBER)
	ticket_code_label.add_theme_font_size_override("font_size", 8)
	column.add_child(ticket_code_label)
	client_label = Label.new()
	client_label.add_theme_color_override("font_color", PHOSPHOR)
	client_label.add_theme_font_size_override("font_size", 13)
	client_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(client_label)
	story_label = Label.new()
	story_label.custom_minimum_size = Vector2(0, 42)
	story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_label.add_theme_color_override("font_color", MUTED)
	story_label.add_theme_font_size_override("font_size", 8)
	column.add_child(story_label)

	var paper := PanelContainer.new()
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	paper.add_theme_stylebox_override("panel", _box(PAPER, PAPER_DARK, 1))
	column.add_child(paper)
	var paper_margin := _margin(7, 6, 7, 5)
	paper.add_child(paper_margin)
	var paper_column := VBoxContainer.new()
	paper_column.add_theme_constant_override("separation", 3)
	paper_margin.add_child(paper_column)
	var block_header := HBoxContainer.new()
	paper_column.add_child(block_header)
	var block_title := _paper_label("BLOQUE ASIGNADO", 8)
	block_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block_header.add_child(block_title)
	section_targets["bloque"] = block_header
	block_header.add_child(_info_button("bloque", true))
	block_label = _paper_label("—", 11)
	block_label.add_theme_color_override("font_color", Color("#8b3238"))
	paper_column.add_child(block_label)
	var line := HSeparator.new()
	line.add_theme_color_override("separator", Color("#73765f"))
	paper_column.add_child(line)
	requirements_box = VBoxContainer.new()
	requirements_box.add_theme_constant_override("separation", 2)
	paper_column.add_child(requirements_box)

	hint_label = Label.new()
	hint_label.hide()
	hint_label.custom_minimum_size = Vector2(0, 34)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.add_theme_color_override("font_color", AMBER)
	hint_label.add_theme_font_size_override("font_size", 8)
	column.add_child(hint_label)
	hint_button = Button.new()
	hint_button.text = "SOLICITAR PISTA · 0/3"
	hint_button.tooltip_text = "Las pistas son graduales y reducen 5 puntos"
	hint_button.pressed.connect(_show_hint)
	column.add_child(hint_button)

func _build_workspace() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(200, 42)
	panel.size = Vector2(432, 310)
	panel.add_theme_stylebox_override("panel", _box(PANEL, BORDER, 1))
	add_child(panel)
	var margin := _margin(8, 7, 8, 7)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	margin.add_child(column)

	var header := _section_header("MESA DE DISEÑO · PROPUESTA", "diseno")
	column.add_child(header)
	section_targets["diseno"] = header

	var ruler_panel := PanelContainer.new()
	ruler_panel.custom_minimum_size = Vector2(0, 84)
	ruler_panel.add_theme_stylebox_override("panel", _box(Color("#07140c"), BORDER, 1))
	column.add_child(ruler_panel)
	section_targets["regla"] = ruler_panel
	var ruler_margin := _margin(6, 4, 6, 5)
	ruler_panel.add_child(ruler_margin)
	var ruler_column := VBoxContainer.new()
	ruler_column.add_theme_constant_override("separation", 2)
	ruler_margin.add_child(ruler_column)
	var ruler_header := HBoxContainer.new()
	ruler_column.add_child(ruler_header)
	var ruler_title := Label.new()
	ruler_title.text = "REGLA DE DIRECCIONES · 0%                              100%"
	ruler_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ruler_title.add_theme_color_override("font_color", MUTED)
	ruler_title.add_theme_font_size_override("font_size", 7)
	ruler_header.add_child(ruler_title)
	ruler_header.add_child(_info_button("regla"))
	token_tray = HBoxContainer.new()
	token_tray.custom_minimum_size = Vector2(0, 22)
	token_tray.add_theme_constant_override("separation", 4)
	ruler_column.add_child(token_tray)
	section_targets["bandeja"] = token_tray
	ruler = AddressRuler.new()
	ruler.subnet_dropped.connect(_on_subnet_dropped)
	ruler_column.add_child(ruler)

	table_header = HBoxContainer.new()
	table_header.add_theme_constant_override("separation", 4)
	column.add_child(table_header)
	_build_table_header(false)

	design_scroll = ScrollContainer.new()
	design_scroll.custom_minimum_size = Vector2(0, 79)
	design_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	design_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(design_scroll)
	rows_box = VBoxContainer.new()
	rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_box.add_theme_constant_override("separation", 3)
	design_scroll.add_child(rows_box)

	vlan_controls = VBoxContainer.new()
	vlan_controls.add_theme_constant_override("separation", 1)
	vlan_controls.hide()
	column.add_child(vlan_controls)
	trunk_check = CheckBox.new()
	trunk_check.text = "Trunk permite todas las VLAN"
	trunk_check.tooltip_text = "Un trunk 802.1Q transporta varias VLAN entre dispositivos"
	vlan_controls.add_child(trunk_check)
	l3_check = CheckBox.new()
	l3_check.text = "Router-on-a-stick por VLAN"
	l3_check.tooltip_text = "La comunicación entre VLANs necesita un dispositivo de capa 3"
	vlan_controls.add_child(l3_check)

	var decision_panel := PanelContainer.new()
	decision_panel.custom_minimum_size = Vector2(0, 39)
	decision_panel.add_theme_stylebox_override("panel", _box(Color("#08150d"), BORDER, 1))
	column.add_child(decision_panel)
	section_targets["dictamen"] = decision_panel
	var decision_margin := _margin(4, 4, 4, 4)
	decision_panel.add_child(decision_margin)
	var decision_row := HBoxContainer.new()
	decision_row.add_theme_constant_override("separation", 4)
	decision_margin.add_child(decision_row)
	decision_row.add_child(_info_button("dictamen"))
	var group := ButtonGroup.new()
	approve_button = Button.new()
	approve_button.text = "APROBADO"
	approve_button.toggle_mode = true
	approve_button.button_group = group
	approve_button.button_pressed = true
	approve_button.toggled.connect(_decision_changed.bind(false))
	decision_row.add_child(approve_button)
	reject_button = Button.new()
	reject_button.text = "RECHAZADO"
	reject_button.toggle_mode = true
	reject_button.button_group = group
	reject_button.toggled.connect(_decision_changed.bind(true))
	decision_row.add_child(reject_button)
	reject_reason = OptionButton.new()
	reject_reason.add_item("Motivo…", 0)
	reject_reason.add_item("Capacidad insuficiente", 1)
	reject_reason.add_item("Falta capa 3", 2)
	reject_reason.add_item("Solicitud inválida", 3)
	reject_reason.disabled = true
	reject_reason.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	decision_row.add_child(reject_reason)
	var submit := Button.new()
	submit.text = "ENTREGAR"
	submit.add_theme_color_override("font_color", PHOSPHOR)
	submit.pressed.connect(_submit)
	decision_row.add_child(submit)

func _build_office_tools() -> void:
	project_window = OfficeWindow.new()
	project_window.setup("CARPETA DEL PROYECTO", Vector2(332, 252))
	project_window.position = Vector2(44, 66)
	project_window.hide()
	add_child(project_window)
	var project_scroll := ScrollContainer.new()
	project_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	project_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	project_window.body.add_child(project_scroll)
	project_content = VBoxContainer.new()
	project_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	project_content.add_theme_constant_override("separation", 5)
	project_scroll.add_child(project_content)

	calculator_window = OfficeWindow.new()
	calculator_window.setup("CALCULADORA DE SUBREDES", Vector2(310, 250))
	calculator_window.position = Vector2(292, 72)
	calculator_window.hide()
	add_child(calculator_window)
	var intro := _office_label("Introduce una necesidad. La calculadora explica el resultado; no resuelve el expediente por ti.", 8)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro.custom_minimum_size = Vector2(260, 30)
	calculator_window.body.add_child(intro)
	var hosts_row := HBoxContainer.new()
	hosts_row.add_child(_office_label("EQUIPOS", 9))
	calculator_hosts = _field("Ej. 60", 86)
	calculator_hosts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hosts_row.add_child(calculator_hosts)
	calculator_window.body.add_child(hosts_row)
	var network_row := HBoxContainer.new()
	network_row.add_child(_office_label("RED BASE", 9))
	calculator_network = _field("Ej. 192.168.1.0", 140)
	calculator_network.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	network_row.add_child(calculator_network)
	calculator_window.body.add_child(network_row)
	calculator_gateway = CheckBox.new()
	calculator_gateway.text = "Reservar 1 IP para gateway"
	calculator_gateway.button_pressed = true
	calculator_gateway.add_theme_color_override("font_color", INK)
	calculator_window.body.add_child(calculator_gateway)
	var calculate := Button.new()
	calculate.text = "CALCULAR Y EXPLICAR"
	calculate.pressed.connect(_calculate_subnet)
	calculator_window.body.add_child(calculate)
	calculator_output = _office_label("RESULTADO: esperando datos.", 8)
	calculator_output.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	calculator_output.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	calculator_output.custom_minimum_size = Vector2(260, 70)
	calculator_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	calculator_window.body.add_child(calculator_output)

func _toggle_project_window() -> void:
	if project_window.visible:
		project_window.hide()
	else:
		project_window.show_animated()
		sound.play_paper()

func _toggle_calculator_window() -> void:
	if calculator_window.visible:
		calculator_window.hide()
	else:
		calculator_window.show_animated()
		sound.play_click()

func _toggle_sound() -> void:
	sound.enabled = not sound.enabled
	sound_button.text = "SFX" if sound.enabled else "MUDO"
	sound_button.tooltip_text = "Activar o silenciar efectos [S]" if not sound.enabled else "Silenciar efectos [S]"
	if sound.enabled:
		sound.play_click()

func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _refresh_project_window() -> void:
	_clear_children(project_content)
	var mission_number := int(ticket.get("mission_number", 0))
	var mission_name := "TUTORIAL" if mission_number == 0 else "MISIÓN %d" % mission_number
	var identity := _office_label("%s · %s" % [mission_name, ticket.get("mission_title", ticket.get("id", ""))], 12)
	identity.add_theme_color_override("font_color", Color("#7f2830"))
	project_content.add_child(identity)
	project_content.add_child(_office_label("CLIENTE: %s" % ticket.get("client", ""), 8))
	project_content.add_child(_office_label("NIVEL: %s" % ticket.get("difficulty", "CASO DE RED"), 8))
	var story := _office_label(str(ticket.get("story", "")), 8)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	project_content.add_child(story)
	project_content.add_child(_office_rule())
	project_content.add_child(_office_label("BLOQUE DISPONIBLE: %s" % ticket.get("block", ""), 10))
	project_content.add_child(_office_label("REQUISITOS", 9))
	for requirement in ticket.get("requirements", []):
		var suffix := "sin gateway" if not requirement.get("gateway_required", true) else "+ gateway"
		if requirement.has("vlan"):
			suffix += "  /  VLAN %d" % int(requirement.vlan)
		project_content.add_child(_office_label("• %s: %d equipos %s" % [requirement.name, int(requirement.hosts), suffix], 8))
	project_content.add_child(_office_rule())
	var rules := _office_label("REGLAS INTERNAS\n• Red y broadcast no se asignan a equipos.\n• El gateway usa la primera IP disponible.\n• Las subredes no pueden solaparse ni salir del bloque.", 8)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	project_content.add_child(rules)

func _calculate_subnet() -> void:
	sound.play_click()
	if not calculator_hosts.text.strip_edges().is_valid_int() or int(calculator_hosts.text) < 1:
		calculator_output.text = "Escribe una cantidad de equipos mayor que cero."
		return
	var hosts := int(calculator_hosts.text)
	var prefix := SubnetSolver.required_prefix(hosts, calculator_gateway.button_pressed)
	if prefix < 0:
		calculator_output.text = "La necesidad es demasiado grande para las reglas de esta oficina."
		return
	var total := IpMath.block_size(prefix)
	var usable := IpMath.usable_hosts(prefix)
	var needed := hosts + (1 if calculator_gateway.button_pressed else 0)
	var explanation := "NECESITAS %d IP usables.\n/%d  ·  máscara %s\n%d direcciones totales, %d usables." % [needed, prefix, IpMath.prefix_to_mask(prefix), total, usable]
	var parsed := IpMath.parse_ipv4(calculator_network.text.strip_edges())
	if parsed.get("ok", false):
		var network := IpMath.network_of(int(parsed.value), prefix)
		explanation += "\n\nEjemplo alineado:\nRed %s/%d\nUsables %s — %s\nBroadcast %s" % [IpMath.ip_to_string(network), prefix, IpMath.ip_to_string(network + 1), IpMath.ip_to_string(IpMath.last_usable(network, prefix)), IpMath.ip_to_string(IpMath.broadcast_of(network, prefix))]
	else:
		explanation += "\n\nAñade una IP base para ver red, rango usable y broadcast."
	calculator_output.text = explanation

func _office_label(text_value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", font_size)
	return label

func _office_rule() -> HSeparator:
	var rule := HSeparator.new()
	rule.add_theme_color_override("separator", Color("#73765f"))
	return rule

func _build_table_header(has_vlan: bool) -> void:
	_clear_children(table_header)
	table_header.add_theme_constant_override("separation", 3)
	table_header.add_child(_header_label("ÁREA", 65))
	var network_box := HBoxContainer.new()
	network_box.custom_minimum_size = Vector2(86, 0)
	network_box.add_child(_header_label("RED", 0, true))
	network_box.add_child(_info_button("direccion_red"))
	table_header.add_child(network_box)
	var prefix_box := HBoxContainer.new()
	prefix_box.custom_minimum_size = Vector2(34, 0)
	prefix_box.add_child(_header_label("/", 0, true))
	var prefix_info := _info_button("prefijo")
	prefix_box.add_child(prefix_info)
	table_header.add_child(prefix_box)
	var gateway_box := HBoxContainer.new()
	gateway_box.custom_minimum_size = Vector2(82, 0)
	gateway_box.add_child(_header_label("GW", 0, true))
	var gateway_info := _info_button("gateway")
	gateway_box.add_child(gateway_info)
	section_targets["gateway"] = gateway_info
	table_header.add_child(gateway_box)
	var broadcast_box := HBoxContainer.new()
	broadcast_box.custom_minimum_size = Vector2(82, 0)
	broadcast_box.add_child(_header_label("BCAST", 0, true))
	var broadcast_info := _info_button("broadcast")
	broadcast_box.add_child(broadcast_info)
	section_targets["broadcast"] = broadcast_info
	table_header.add_child(broadcast_box)
	if has_vlan:
		table_header.add_child(_header_label("V", 30))

func _load_ticket(index: int) -> void:
	GameState.current_ticket = index
	GameState.hints_used = 0
	GameState.attempts = 0
	ticket = tickets[index]
	planned_subnets.clear()
	day_label.text = "DÍA %d" % int(ticket.get("day", 1))
	var mission_number := int(ticket.get("mission_number", index))
	case_label.text = "TUTORIAL" if mission_number == 0 else "MISIÓN %d/4" % mission_number
	score_label.text = "PTS %d" % GameState.score
	ticket_code_label.text = "%s · %s%s" % ["MISIÓN T" if mission_number == 0 else "MISIÓN %d" % mission_number, ticket.id, " · GUIADA" if ticket.get("guided", false) else ""]
	client_label.text = str(ticket.client)
	story_label.text = "“%s”" % str(ticket.story)
	block_label.text = str(ticket.block)
	hint_label.hide()
	hint_button.disabled = false
	hint_button.text = "SOLICITAR PISTA · 0/3"
	approve_button.button_pressed = true
	reject_reason.select(0)
	reject_reason.disabled = true
	_clear_children(requirements_box)
	for requirement in ticket.get("requirements", []):
		var item := HBoxContainer.new()
		var name := _paper_label(str(requirement.name), 8)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.add_child(name)
		var detail := "%d %s" % [int(requirement.hosts), "extremos" if requirement.get("p2p", false) else "equipos"]
		if requirement.has("vlan"):
			detail += " · V%d" % int(requirement.vlan)
		var hosts := _paper_label(detail, 7)
		hosts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		item.add_child(hosts)
		requirements_box.add_child(item)
	ruler.configure_ticket(ticket)
	_build_rows()
	_refresh_project_window()
	_update_ruler()
	SaveSystem.save_game()
	call_deferred("_play_briefing")

func _build_rows() -> void:
	_clear_children(rows_box)
	row_controls.clear()
	var has_vlan: bool = ticket.get("vlan_challenge", false)
	_build_table_header(has_vlan)
	vlan_controls.visible = has_vlan
	trunk_check.button_pressed = false
	l3_check.button_pressed = false
	for requirement in ticket.get("requirements", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		rows_box.add_child(row)
		var area := Label.new()
		area.text = str(requirement.name)
		area.custom_minimum_size = Vector2(65, 22)
		area.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		area.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		area.tooltip_text = "%s · %d %s" % [requirement.name, requirement.hosts, "extremos" if requirement.get("p2p", false) else "equipos"]
		row.add_child(area)
		var network := _field("Red", 86)
		network.text_changed.connect(_on_design_changed)
		row.add_child(network)
		var prefix := _field("?", 34)
		prefix.max_length = 2
		prefix.text_changed.connect(_on_design_changed)
		row.add_child(prefix)
		var gateway: LineEdit = null
		if requirement.get("gateway_required", true):
			gateway = _field("Gateway", 82)
			gateway.text_changed.connect(_on_design_changed)
			row.add_child(gateway)
		else:
			var ends := Label.new()
			ends.text = "2 extremos"
			ends.custom_minimum_size = Vector2(82, 22)
			ends.add_theme_color_override("font_color", MUTED)
			ends.add_theme_font_size_override("font_size", 7)
			ends.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(ends)
		var broadcast := _field("Broadcast", 82)
		broadcast.text_changed.connect(_on_design_changed)
		row.add_child(broadcast)
		var vlan: LineEdit = null
		if has_vlan:
			vlan = _field("V", 30)
			vlan.max_length = 4
			vlan.text_changed.connect(_on_design_changed)
			row.add_child(vlan)
		row_controls[str(requirement.name)] = {"network": network, "prefix": prefix, "gateway": gateway, "broadcast": broadcast, "vlan": vlan}
	_build_token_tray()

func _build_token_tray() -> void:
	_clear_children(token_tray)
	var tray_label := Label.new()
	tray_label.text = "CALCULA / → ARRASTRA"
	tray_label.custom_minimum_size = Vector2(104, 20)
	tray_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tray_label.add_theme_color_override("font_color", MUTED)
	tray_label.add_theme_font_size_override("font_size", 7)
	token_tray.add_child(tray_label)
	var palette := [Color("#72e89b"), Color("#d6ad52"), Color("#77b5a3"), Color("#c9775f"), Color("#9abf64")]
	var index := 0
	for requirement in ticket.get("requirements", []):
		var token := SubnetToken.new()
		token.configure(str(requirement.name), int(requirement.hosts), palette[index % palette.size()], _prefix_for_token.bind(str(requirement.name)))
		token_tray.add_child(token)
		index += 1

func _prefix_for_token(subnet_name: String) -> int:
	var controls: Dictionary = row_controls.get(subnet_name, {})
	if controls.is_empty():
		return -1
	var prefix_field: LineEdit = controls.prefix
	return int(prefix_field.text) if prefix_field.text.is_valid_int() else -1

func _collect_answer() -> Dictionary:
	var subnets: Array[Dictionary] = []
	for requirement in ticket.get("requirements", []):
		var controls: Dictionary = row_controls[str(requirement.name)]
		var gateway: LineEdit = controls.gateway
		var broadcast: LineEdit = controls.broadcast
		var vlan: LineEdit = controls.vlan
		subnets.append({
			"name": requirement.name,
			"network": controls.network.text.strip_edges(),
			"prefix": int(controls.prefix.text) if controls.prefix.text.is_valid_int() else -1,
			"gateway": "" if gateway == null else gateway.text.strip_edges(),
			"broadcast": broadcast.text.strip_edges(),
			"vlan": 0 if vlan == null or not vlan.text.is_valid_int() else int(vlan.text)
		})
	var reasons := ["", "CAPACITY", "NO_L3", "INVALID_REQUEST"]
	return {
		"decision": "reject" if reject_button.button_pressed else "approve",
		"reject_reason": reasons[reject_reason.selected],
		"subnets": subnets,
		"trunk_ready": trunk_check.button_pressed,
		"l3_ready": l3_check.button_pressed
	}

func _on_design_changed(_value: String = "") -> void:
	_update_ruler()

func _update_ruler() -> void:
	if ruler == null or ticket.is_empty():
		return
	var visual_rows: Array = []
	for row in _collect_answer().subnets:
		var parsed := IpMath.parse_ipv4(str(row.get("network", "")))
		var prefix := int(row.get("prefix", -1))
		if parsed.ok and prefix >= NetworkRules.MIN_PREFIX and prefix <= NetworkRules.MAX_HOST_PREFIX:
			visual_rows.append(row)
		elif planned_subnets.has(str(row.get("name", ""))):
			visual_rows.append(planned_subnets[str(row.name)])
	ruler.set_segments(SubnetSolver.ruler_segments(ticket, visual_rows))

func _on_subnet_dropped(subnet_name: String, network: String, prefix: int, _gateway: String) -> void:
	var controls: Dictionary = row_controls.get(subnet_name, {})
	if controls.is_empty():
		return
	planned_subnets[subnet_name] = {
		"name": subnet_name,
		"network": network,
		"prefix": prefix
	}
	var network_field: LineEdit = controls.network
	sound.play_drop()
	_update_ruler()
	var tween := create_tween()
	tween.tween_property(network_field, "modulate", AMBER, 0.08)
	tween.tween_property(network_field, "modulate", Color.WHITE, 0.22)
	network_field.grab_focus()

func _play_briefing() -> void:
	if is_instance_valid(briefing):
		sound.play_paper()
		briefing.play(ticket)

func _briefing_finished() -> void:
	if not GameState.tutorial_complete and GameState.current_ticket == 0:
		_start_tutorial()

func _decision_changed(pressed: bool, is_reject: bool) -> void:
	if not pressed:
		return
	reject_reason.disabled = not is_reject
	design_scroll.modulate = Color(1, 1, 1, 0.32) if is_reject else Color.WHITE
	design_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE if is_reject else Control.MOUSE_FILTER_PASS

func _show_hint() -> void:
	var hints: Array = ticket.get("hints", [])
	if GameState.hints_used >= hints.size():
		return
	GameState.hints_used += 1
	sound.play_paper()
	GameState.score = maxi(0, GameState.score - 5)
	hint_label.text = "PISTA %d · %s" % [GameState.hints_used, hints[GameState.hints_used - 1]]
	hint_label.show()
	hint_button.text = "SOLICITAR PISTA · %d/3" % GameState.hints_used
	hint_button.disabled = GameState.hints_used >= hints.size()
	score_label.text = "PTS %d" % GameState.score
	SaveSystem.save_game()

func _submit() -> void:
	GameState.attempts += 1
	var errors := SubnetValidator.validate(ticket, _collect_answer())
	if errors.is_empty():
		var bonus := maxi(20, 100 - GameState.hints_used * 15 - (GameState.attempts - 1) * 10)
		GameState.score += bonus
		score_label.text = "PTS %d" % GameState.score
		_show_result([], "EXPEDIENTE RESUELTO", "El diseño es consistente. +%d puntos" % bonus, true)
	else:
		GameState.score = maxi(0, GameState.score - mini(errors.size() * 8, 40))
		score_label.text = "PTS %d" % GameState.score
		_show_result(errors, "CITACIONES DEL REVISOR", "Corrige el diseño y vuelve a entregarlo.", false)
	SaveSystem.save_game()

func _build_result_overlay() -> void:
	result_layer = Control.new()
	result_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	result_layer.z_index = 70
	result_layer.hide()
	add_child(result_layer)
	result_dim = ColorRect.new()
	result_dim.color = Color(0.0, 0.02, 0.01, 0.78)
	result_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	result_layer.add_child(result_dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_layer.add_child(center)
	result_panel = PanelContainer.new()
	result_panel.custom_minimum_size = Vector2(416, 236)
	result_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	result_panel.add_theme_stylebox_override("panel", _box(PANEL, AMBER, 2))
	center.add_child(result_panel)
	var margin := _margin(14, 12, 14, 12)
	result_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	margin.add_child(column)
	result_title = Label.new()
	result_title.add_theme_color_override("font_color", AMBER)
	result_title.add_theme_font_size_override("font_size", 15)
	column.add_child(result_title)
	var body_scroll := ScrollContainer.new()
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body_scroll)
	result_body = VBoxContainer.new()
	result_body.add_theme_constant_override("separation", 4)
	result_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_scroll.add_child(result_body)
	result_action = Button.new()
	result_action.custom_minimum_size = Vector2(0, 28)
	result_action.pressed.connect(_result_action_pressed)
	column.add_child(result_action)

func _show_result(errors: Array[Dictionary], title_text: String, summary: String, success: bool) -> void:
	result_success = success
	result_final = false
	result_title.text = title_text
	_clear_children(result_body)
	var summary_label := Label.new()
	summary_label.text = summary
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.add_theme_color_override("font_color", PHOSPHOR if success else TEXT)
	result_body.add_child(summary_label)
	if success:
		sound.play_stamp()
		var stamp := Label.new()
		stamp.text = "[ SUBNET OK ]"
		stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stamp.add_theme_color_override("font_color", PHOSPHOR)
		stamp.add_theme_font_size_override("font_size", 24)
		stamp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		result_body.add_child(stamp)
		stamp.pivot_offset = stamp.size * 0.5
		stamp.scale = Vector2(1.4, 1.4)
		stamp.modulate = Color(1, 1, 1, 0)
		var stamp_tween := create_tween().set_parallel(true)
		stamp_tween.tween_property(stamp, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		stamp_tween.tween_property(stamp, "modulate", Color.WHITE, 0.12)
		result_action.text = "SIGUIENTE MISIÓN" if GameState.current_ticket < tickets.size() - 1 else "VER RESULTADO FINAL"
	else:
		sound.play_error()
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		result_body.add_child(list)
		for error in errors:
			var citation := Button.new()
			citation.text = "%s · %s   [VER AYUDA]" % [error.code, error.message]
			citation.alignment = HORIZONTAL_ALIGNMENT_LEFT
			citation.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			citation.tooltip_text = str(error.message)
			citation.pressed.connect(_show_info.bind(str(error.manual_page)))
			list.add_child(citation)
		result_action.text = "VOLVER A CORREGIR"
	result_layer.show()
	result_panel.pivot_offset = result_panel.size * 0.5
	result_panel.scale = Vector2(0.96, 0.96)
	result_panel.modulate = Color(1, 1, 1, 0)
	var panel_tween := create_tween().set_parallel(true)
	panel_tween.tween_property(result_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	panel_tween.tween_property(result_panel, "modulate", Color.WHITE, 0.12)

func _result_action_pressed() -> void:
	result_layer.hide()
	if result_final:
		return
	if not result_success:
		return
	if GameState.current_ticket < tickets.size() - 1:
		_load_ticket(GameState.current_ticket + 1)
	else:
		_show_result([], "TURNO COMPLETADO", "Ya puedes dimensionar subredes, justificar rechazos, reservar /30 y relacionar VLAN con subnetting.", true)
		result_final = true
		result_action.text = "CERRAR INFORME"

func _start_tutorial() -> void:
	tutorial.start(tutorial_steps, section_targets)

func _tutorial_completed() -> void:
	GameState.tutorial_complete = true
	sound.play_success()
	SaveSystem.save_game()

func _show_info(key: String) -> void:
	sound.play_paper()
	var page: Dictionary = manual_pages.get(key, manual_pages.get("fundamentos", {}))
	info_dialog.show_page(page)

func _section_header(text: String, info_key: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", PHOSPHOR)
	label.add_theme_font_size_override("font_size", 9)
	row.add_child(label)
	row.add_child(_info_button(info_key))
	return row

func _info_button(key: String, paper_style: bool = false) -> Button:
	var button := Button.new()
	button.text = "[i]"
	button.custom_minimum_size = Vector2(24, 18)
	button.tooltip_text = "Ver para qué sirve esta parte"
	button.pressed.connect(_show_info.bind(key))
	if paper_style:
		button.add_theme_color_override("font_color", INK)
		button.add_theme_stylebox_override("normal", _box(PAPER_DARK, Color("#60644f"), 1))
		button.add_theme_stylebox_override("hover", _box(Color("#d2cfae"), INK, 1))
	return button

func _field(placeholder: String, width: float) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.custom_minimum_size = Vector2(width, 22)
	field.add_theme_font_size_override("font_size", 8)
	return field

func _header_label(text: String, width: float, expand: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(width, 16)
	label.add_theme_color_override("font_color", MUTED)
	label.add_theme_font_size_override("font_size", 7)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if expand:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

func _paper_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", font_size)
	return label

func _status_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", AMBER)
	label.add_theme_font_size_override("font_size", 8)
	return label

func _margin(left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)
	return margin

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

func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

