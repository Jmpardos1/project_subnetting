class_name TicketGenerator
extends RefCounted

static func generate(day: int, rng: RandomNumberGenerator) -> Dictionary:
	var block := "10.%d.%d.0/24" % [day, rng.randi_range(10, 220)]
	if rng.randf() < 0.2:
		return {
			"id": "G%d-I-%d" % [day, rng.randi()],
			"day": day,
			"possible": false,
			"reject_reason": "CAPACITY",
			"client": "Solicitud generada",
			"story": "La capacidad solicitada supera el bloque.",
			"block": block,
			"requirements": [{"name": "Red principal", "hosts": rng.randi_range(255, 420)}]
		}

	for attempt in range(40):
		var requirements: Array[Dictionary] = []
		var count := rng.randi_range(2, 4)
		for index in range(count):
			var requirement := {
				"name": "Área %d" % (index + 1),
				"hosts": rng.randi_range(5, 70)
			}
			if day == 3:
				requirement["vlan"] = 10 * (index + 1)
			requirements.append(requirement)
		if day == 2:
			requirements.append({"name": "Enlace R1-R2", "hosts": 2, "gateway_required": false, "exact_prefix": 30, "p2p": true})
		var ticket := {
			"id": "G%d-P-%d" % [day, rng.randi()],
			"day": day,
			"possible": true,
			"client": "Solicitud generada",
			"story": "Diseña una distribución válida.",
			"block": block,
			"requirements": requirements,
			"vlan_challenge": day == 3
		}
		if SubnetSolver.solve(ticket).possible:
			return ticket
	return {
		"id": "G%d-F-%d" % [day, rng.randi()],
		"day": day,
		"possible": true,
		"client": "Solicitud generada",
		"story": "Diseña una distribución válida.",
		"block": block,
		"requirements": [{"name": "Área 1", "hosts": 20}],
		"vlan_challenge": false
	}

