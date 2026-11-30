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
	_check(main.briefing.dialogue_pages.size() == 3, "La cinemática no contiene el encargo completo")
	_check(main.project_content.get_child_count() >= 8, "La carpeta no contiene las especificaciones")
	_check(main.token_tray.get_child_count() == 5, "La bandeja no creó una ficha por área")

	main.briefing.hide()
	main._briefing_finished()
	await get_tree().process_frame
	_check(main.tutorial.visible, "El tutorial no comenzó después de la cinemática")
	_check(main.tutorial.steps.size() >= 10, "El tutorial no explica el caso paso a paso")
	main.tutorial.hide()

	main._toggle_project_window()
	_check(main.project_window.visible, "La carpeta del proyecto no se pudo abrir")
	main._toggle_project_window()
	main._toggle_calculator_window()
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

	main.queue_free()
	SaveSystem.clear_save()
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
