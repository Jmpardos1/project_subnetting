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
	for path in ["res://data/tickets/day1.json", "res://data/tickets/day2.json", "res://data/tickets/day3.json"]:
		var tickets = _read_json(path)
		if typeof(tickets) != TYPE_ARRAY:
			return "No se pudo leer %s" % path
		for ticket in tickets:
			for field in ["it_contact", "it_role", "briefing"]:
				if str(ticket.get(field, "")).strip_edges().is_empty():
					return "%s no tiene %s" % [ticket.get("id", "sin id"), field]
	return ""

func test_tutorial_cubre_teoria_y_herramientas() -> String:
	var steps = _read_json("res://data/lessons/day1.json")
	if typeof(steps) != TYPE_ARRAY or steps.size() < 10:
		return "El tutorial debe acompañar el primer caso paso a paso"
	var targets := {}
	for step in steps:
		targets[str(step.get("target", ""))] = true
	for expected in ["solicitud", "bloque", "proyecto", "calculadora", "bandeja", "regla", "gateway", "dictamen", "ayuda"]:
		if not targets.has(expected):
			return "El tutorial no explica la sección %s" % expected
	return ""

func _read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	return JSON.parse_string(file.get_as_text())
