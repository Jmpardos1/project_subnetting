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
	for subnet in solution.get("subnets", []):
		main._on_subnet_dropped(str(subnet.name), str(subnet.network), int(subnet.prefix), str(subnet.gateway))
	main._submit()
	_check(main.result_success, "La mesa no aceptó el diseño construido con las fichas")
	_check(main.result_panel.visible, "La revisión no mostró el resultado")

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
