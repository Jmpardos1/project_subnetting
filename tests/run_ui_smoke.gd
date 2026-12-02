extends Node

var failures: Array[String] = []

func _ready() -> void:
	_run()

func _run() -> void:
	GameState.reset()
	SaveSystem.clear_save()
	var packed: PackedScene = load("res://scenes/main/main.tscn")
	_check(packed != null, "La escena principal no se pudo cargar")
	if packed == null:
		_finish()
		return
	var main = packed.instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame

	_check(main.ticket.get("id", "") == "D1-01", "El tutorial no comenzó en el primer expediente")
	_check(main.briefing.visible, "La cinemática del caso no apareció")
	_check(main.briefing.dialogue_pages.size() >= 4, "La cinemática no contiene un levantamiento completo")
	_check(main.briefing.dialogue_pages[0].has("speaker") and main.briefing.dialogue_pages[0].has("stage"), "La cinemática no identifica interlocutor y etapa")
	_check(main.project_content.get_child_count() >= 8, "La carpeta no contiene las especificaciones")
	_check(main.token_tray.get_child_count() == 5, "La bandeja no creó una ficha por área")
	for child_index in range(1, main.token_tray.get_child_count()):
		_check(not str(main.token_tray.get_child(child_index).text).contains("/"), "Una ficha reveló automáticamente el prefijo")

	main.briefing.hide()
	main._briefing_finished()
	await get_tree().process_frame
	_check(main.tutorial.visible, "El tutorial no comenzó después de la cinemática")
	_check(main.tutorial.steps.size() >= 10, "El tutorial no explica el caso paso a paso")
	for index in range(main.tutorial.steps.size()):
		main.tutorial.step_index = index
		main.tutorial._refresh()
		var tutorial_rect: Rect2 = main.tutorial.card.get_global_rect()
		_check(tutorial_rect.position.x >= 0 and tutorial_rect.position.y >= 0 and tutorial_rect.end.x <= 640 and tutorial_rect.end.y <= 360, "El paso %d del tutorial sale de la pantalla" % (index + 1))
	main.tutorial.hide()

	main._toggle_project_window()
	_check(main.project_window.visible, "La carpeta del proyecto no se pudo abrir")
	_check(main.project_window.get_global_rect().end.x <= 640 and main.project_window.get_global_rect().end.y <= 360, "La carpeta sale del área de juego")
	main._toggle_project_window()
	main._toggle_calculator_window()
	var calculator_rect: Rect2 = main.calculator_window.get_global_rect()
	_check(calculator_rect.end.x <= 640 and calculator_rect.end.y <= 360, "La calculadora sale del área de juego: %s" % calculator_rect)
	_check(main.sound_button.get_global_rect().end.x <= 640, "La barra superior se desborda")
	main.calculator_hosts.text = "60"
	main.calculator_network.text = "192.168.10.0"
	main._calculate_subnet()
	_check(main.calculator_output.text.contains("/26"), "La calculadora no dimensionó 60 equipos como /26")
	_check(main.calculator_output.text.contains("Broadcast 192.168.10.63"), "La calculadora no explicó el broadcast")

	var solution := SubnetSolver.solve(main.ticket)
	_check(solution.get("possible", false), "El primer caso no produjo una solución")
	var first_drop := true
	for subnet in solution.get("subnets", []):
		var controls: Dictionary = main.row_controls[str(subnet.name)]
		controls.prefix.text = str(subnet.prefix)
		main._on_subnet_dropped(str(subnet.name), str(subnet.network), int(subnet.prefix), str(subnet.gateway))
		if first_drop:
			_check(controls.network.text.is_empty(), "Arrastrar una ficha resolvió automáticamente la dirección de red")
			_check(controls.gateway.text.is_empty(), "Arrastrar una ficha resolvió automáticamente el gateway")
			_check(controls.broadcast.text.is_empty(), "Arrastrar una ficha resolvió automáticamente el broadcast")
			_check(main.planned_subnets.has(str(subnet.name)), "La ficha soltada no quedó registrada en el plano")
			_check(not main.ruler.segments.is_empty(), "La ficha soltada desapareció de la regla")
			first_drop = false
		controls.network.text = str(subnet.network)
		if controls.gateway != null:
			controls.gateway.text = str(subnet.gateway)
		controls.broadcast.text = str(subnet.broadcast)
		if controls.vlan != null and subnet.vlan != null:
			controls.vlan.text = str(subnet.vlan)
	main._submit()
	await get_tree().process_frame
	_check(main.result_success, "La mesa no aceptó el diseño construido con las fichas")
	_check(main.result_layer.visible, "La revisión no mostró el resultado")
	var result_rect: Rect2 = main.result_panel.get_global_rect()
	_check(result_rect.position.x >= 0 and result_rect.position.y >= 0 and result_rect.end.x <= 640 and result_rect.end.y <= 360, "El resultado salió del área de juego: %s" % result_rect)
	var result_action_rect: Rect2 = main.result_action.get_global_rect()
	_check(result_action_rect.position.y >= result_rect.position.y and result_action_rect.end.y <= result_rect.end.y, "El botón para continuar quedó fuera del modal")
	main._result_action_pressed()
	await get_tree().process_frame
	_check(GameState.current_ticket == 1, "El resultado no permitió avanzar a la primera misión")
	_check(not main.result_layer.visible, "El resultado permaneció bloqueando la siguiente misión")

	for mission in main.tickets:
		main.briefing.play(mission)
		_check(main.briefing.visible, "%s no abrió su cinemática" % mission.id)
		_check(main.briefing.dialogue_pages.size() >= 4, "%s no tiene levantamiento completo" % mission.id)
		for page_index in range(main.briefing.dialogue_pages.size()):
			main.briefing.page_index = page_index
			main.briefing._show_page()
			_check(not main.briefing.speaker_label.text.is_empty(), "%s tiene una intervención sin personaje" % mission.id)
			_check(main.briefing.step_label.text.contains("ENTREVISTA"), "%s no muestra el avance de entrevista" % mission.id)
	main.briefing.hide()
	main.ticket = main.tickets[4]
	main._build_rows()
	await get_tree().process_frame
	for row in main.rows_box.get_children():
		_check(row.get_global_rect().end.x <= 632, "Una fila de la misión VLAN se desbordó de la mesa")

	main.sound.player.stop()
	main.sound.player.stream = null
	await get_tree().process_frame
	main.free()
	SaveSystem.clear_save()
	await get_tree().process_frame
	await get_tree().process_frame
	_finish()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _finish() -> void:
	if failures.is_empty():
		print("✓ smoke_ui: cinemática, tutorial, oficina, calculadora, drag/drop y entrega")
		get_tree().quit(0)
		return
	for failure in failures:
		print("✗ smoke_ui: %s" % failure)
	get_tree().quit(1)
