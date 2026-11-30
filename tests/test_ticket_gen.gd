extends RefCounted

func test_quinientos_tickets_por_dia() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 240126
	for day in [1, 2, 3]:
		for _index in range(500):
			var ticket := TicketGenerator.generate(day, rng)
			var solution := SubnetSolver.solve(ticket)
			if ticket.possible:
				if not solution.possible:
					return "Ticket posible sin solución en día %d" % day
				var answer := {
					"decision": "approve",
					"subnets": solution.subnets,
					"trunk_ready": true,
					"l3_ready": true
				}
				var errors := SubnetValidator.validate(ticket, answer)
				if not errors.is_empty():
					return "Solución generada rechazada en día %d: %s" % [day, str(errors)]
			elif solution.possible:
				return "Ticket imposible resultó factible en día %d" % day
	return ""

