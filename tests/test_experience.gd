extends RefCounted

func test_fichas_encajan_en_fronteras_validas() -> String:
	var ruler := AddressRuler.new()
	ruler.size = Vector2(400, 36)
	ruler.configure_ticket({"block": "192.168.50.0/24"})
	var first := ruler._placement_for(Vector2(18, 12), {"name": "Caja", "prefix": 26})
	if IpMath.ip_to_string(first.network) != "192.168.50.0":
		return "La primera ficha no encajó al inicio del /24"
	var second := ruler._placement_for(Vector2(126, 12), {"name": "Caja", "prefix": 26})
	if IpMath.ip_to_string(second.network) != "192.168.50.64":
		return "La ficha /26 no encajó en un múltiplo de 64"
	var end := ruler._placement_for(Vector2(399, 12), {"name": "Caja", "prefix": 26})
	if IpMath.ip_to_string(end.network) != "192.168.50.192":
		return "La ficha final salió del bloque padre"
	ruler.free()
	return ""

func test_todos_los_casos_tienen_cinematica() -> String:
	var expected_mission := 0
	for path in ["res://data/tickets/day1.json", "res://data/tickets/day2.json", "res://data/tickets/day3.json"]:
		var tickets = _read_json(path)
		if typeof(tickets) != TYPE_ARRAY:
			return "No se pudo leer %s" % path
		for ticket in tickets:
			for field in ["it_contact", "it_role", "briefing"]:
				if str(ticket.get(field, "")).strip_edges().is_empty():
					return "%s no tiene %s" % [ticket.get("id", "sin id"), field]
			if int(ticket.get("mission_number", -1)) != expected_mission:
				return "%s no corresponde a la misión %d" % [ticket.id, expected_mission]
			if str(ticket.get("mission_title", "")).strip_edges().is_empty():
				return "%s no tiene título de misión" % ticket.id
			var pages: Array = ticket.get("cinematic_pages", [])
			if pages.size() < 4:
				return "%s necesita al menos cuatro momentos de levantamiento" % ticket.id
			for page in pages:
				for page_field in ["speaker", "role", "stage", "text"]:
					if str(page.get(page_field, "")).strip_edges().is_empty():
						return "%s tiene una página de cinemática sin %s" % [ticket.id, page_field]
			expected_mission += 1
	if expected_mission != 5:
		return "La campaña debe ser tutorial más cuatro misiones"
	return ""

func test_tutorial_cubre_teoria_y_herramientas() -> String:
	var steps = _read_json("res://data/lessons/day1.json")
	if typeof(steps) != TYPE_ARRAY or steps.size() < 10:
		return "El tutorial debe acompañar el primer caso paso a paso"
	var targets := {}
	for step in steps:
		targets[str(step.get("target", ""))] = true
	for expected in ["solicitud", "bloque", "proyecto", "calculadora", "bandeja", "regla", "gateway", "broadcast", "dictamen", "ayuda"]:
		if not targets.has(expected):
			return "El tutorial no explica la sección %s" % expected
	return ""

func test_campana_completa_tiene_respuesta_valida() -> String:
	var case_count := 0
	for path in ["res://data/tickets/day1.json", "res://data/tickets/day2.json", "res://data/tickets/day3.json"]:
		var tickets = _read_json(path)
		for ticket in tickets:
			case_count += 1
			var solution := SubnetSolver.solve(ticket)
			var answer := {"subnets": [], "trunk_ready": true, "l3_ready": true}
			if ticket.get("possible", true):
				if not solution.get("possible", false):
					return "%s está marcado posible pero no tiene solución" % ticket.id
				answer.decision = "approve"
				answer.subnets = solution.subnets
			else:
				answer.decision = "reject"
				answer.reject_reason = ticket.get("reject_reason", "CAPACITY")
			var errors := SubnetValidator.validate(ticket, answer)
			if not errors.is_empty():
				return "%s no puede completarse: %s" % [ticket.id, str(errors)]
	if case_count != 5:
		return "La campaña debe contener exactamente cinco expedientes"
	return ""

func test_sonidos_procedurales_se_generan_sin_assets() -> String:
	var board := SoundBoard.new()
	board._ready()
	board.play_success()
	if board.player.stream == null or not board.player.stream is AudioStreamWAV:
		return "El tablero de sonido no generó AudioStreamWAV"
	if board.player.stream.data.is_empty():
		return "El efecto procedural no contiene muestras"
	board.player.free()
	board.free()
	return ""

func _read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	return JSON.parse_string(file.get_as_text())
