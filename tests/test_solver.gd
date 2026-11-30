extends RefCounted

func test_prefijo_minimo_cuenta_gateway() -> String:
	if SubnetSolver.required_prefix(60) != 26:
		return "60 equipos + gateway deben requerir /26"
	if SubnetSolver.required_prefix(62) != 25:
		return "62 equipos + gateway deben requerir /25"
	if SubnetSolver.required_prefix(2, false) != 30:
		return "Dos extremos deben caber en /30"
	return ""

func test_limite_exacto() -> String:
	var exact := {
		"block": "192.168.1.0/24",
		"requirements": [
			{"name": "A", "hosts": 60, "exact_prefix": 26},
			{"name": "B", "hosts": 60, "exact_prefix": 26},
			{"name": "C", "hosts": 60, "exact_prefix": 26},
			{"name": "D", "hosts": 60, "exact_prefix": 26}
		]
	}
	if not SubnetSolver.solve(exact).possible:
		return "La suma exacta debe ser factible"
	exact.requirements.append({"name": "E", "hosts": 2, "gateway_required": false, "exact_prefix": 30})
	if SubnetSolver.solve(exact).possible:
		return "Una red adicional no debe caber"
	return ""

func test_solucion_valida_para_validador() -> String:
	var ticket := {
		"possible": true,
		"block": "10.0.0.0/24",
		"requirements": [
			{"name": "Grande", "hosts": 100},
			{"name": "Mediana", "hosts": 50},
			{"name": "Pequeña", "hosts": 10}
		]
	}
	var solution := SubnetSolver.solve(ticket)
	if not solution.possible:
		return "El solver declaró imposible un caso válido"
	var errors := SubnetValidator.validate(ticket, {"decision": "approve", "subnets": solution.subnets})
	if not errors.is_empty():
		return "El validador rechazó la solución del solver: %s" % str(errors)
	return ""

