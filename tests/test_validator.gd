extends RefCounted

func test_caso_correcto() -> String:
	var ticket := _ticket()
	var answer := {
		"decision": "approve",
		"subnets": [{"name": "LAN", "network": "192.168.0.0", "prefix": 26, "gateway": "192.168.0.1", "broadcast": "192.168.0.63"}]
	}
	return "" if SubnetValidator.validate(ticket, answer).is_empty() else "Rechazó un caso correcto"

func test_errores_de_direccionamiento() -> String:
	var ticket := _ticket()
	var cases := [
		["BAD_FORMAT", {"name": "LAN", "network": "999.0.0.0", "prefix": 26, "gateway": "192.168.0.1", "broadcast": "192.168.0.63"}],
		["MISALIGNED", {"name": "LAN", "network": "192.168.0.32", "prefix": 26, "gateway": "192.168.0.33", "broadcast": "192.168.0.63"}],
		["OUT_OF_BLOCK", {"name": "LAN", "network": "192.168.1.0", "prefix": 26, "gateway": "192.168.1.1", "broadcast": "192.168.1.63"}],
		["NOT_ENOUGH_HOSTS", {"name": "LAN", "network": "192.168.0.0", "prefix": 27, "gateway": "192.168.0.1", "broadcast": "192.168.0.31"}],
		["GW_IS_NET_OR_BCAST", {"name": "LAN", "network": "192.168.0.0", "prefix": 26, "gateway": "192.168.0.63", "broadcast": "192.168.0.63"}],
		["GW_OUTSIDE_SUBNET", {"name": "LAN", "network": "192.168.0.0", "prefix": 26, "gateway": "192.168.0.100", "broadcast": "192.168.0.63"}],
		["GW_NOT_FIRST", {"name": "LAN", "network": "192.168.0.0", "prefix": 26, "gateway": "192.168.0.2", "broadcast": "192.168.0.63"}]
	]
	for item in cases:
		var errors := SubnetValidator.validate(ticket, {"decision": "approve", "subnets": [item[1]]})
		if not _has_code(errors, item[0]):
			return "No produjo %s" % item[0]
	return ""

func test_solapamiento() -> String:
	var ticket := {
		"possible": true,
		"block": "10.0.0.0/24",
		"requirements": [{"name": "A", "hosts": 10}, {"name": "B", "hosts": 10}]
	}
	var rows := [
		{"name": "A", "network": "10.0.0.0", "prefix": 26, "gateway": "10.0.0.1", "broadcast": "10.0.0.63"},
		{"name": "B", "network": "10.0.0.0", "prefix": 27, "gateway": "10.0.0.1", "broadcast": "10.0.0.31"}
	]
	return "" if _has_code(SubnetValidator.validate(ticket, {"decision": "approve", "subnets": rows}), "OVERLAP") else "No detectó solapamiento"

func test_decisiones() -> String:
	var possible := _ticket()
	if not _has_code(SubnetValidator.validate(possible, {"decision": "reject", "reject_reason": "CAPACITY"}), "WRONG_REJECT"):
		return "No detectó rechazo incorrecto"
	var impossible := {"possible": false, "reject_reason": "CAPACITY", "block": "10.0.0.0/24", "requirements": []}
	if not _has_code(SubnetValidator.validate(impossible, {"decision": "approve"}), "WRONG_APPROVE"):
		return "No detectó aprobación imposible"
	if not _has_code(SubnetValidator.validate(impossible, {"decision": "reject", "reject_reason": "NO_L3"}), "WRONG_REJECT_REASON"):
		return "No detectó motivo de rechazo incorrecto"
	if not SubnetValidator.validate(impossible, {"decision": "reject", "reject_reason": "CAPACITY"}).is_empty():
		return "Rechazó una decisión correcta"
	return ""

func test_vlan_y_capa_tres() -> String:
	var ticket := {
		"possible": true,
		"block": "172.16.0.0/24",
		"vlan_challenge": true,
		"requirements": [{"name": "Ventas", "hosts": 10, "vlan": 10}]
	}
	var row := {"name": "Ventas", "network": "172.16.0.0", "prefix": 28, "gateway": "172.16.0.1", "broadcast": "172.16.0.15", "vlan": 1}
	var errors := SubnetValidator.validate(ticket, {"decision": "approve", "subnets": [row], "trunk_ready": false, "l3_ready": false})
	for code in ["VLAN_INVALID_ID", "TRUNK_MISSING_VLAN", "NO_L3_FOR_INTERVLAN"]:
		if not _has_code(errors, code):
			return "No produjo %s" % code
	return ""

func test_broadcast_debe_calcularse() -> String:
	var ticket := _ticket()
	var base := {"name": "LAN", "network": "192.168.0.0", "prefix": 26, "gateway": "192.168.0.1"}
	var missing := SubnetValidator.validate(ticket, {"decision": "approve", "subnets": [base]})
	if not _has_code(missing, "BAD_BROADCAST_FORMAT"):
		return "Aceptó una respuesta sin broadcast"
	base.broadcast = "192.168.0.62"
	var wrong := SubnetValidator.validate(ticket, {"decision": "approve", "subnets": [base]})
	if not _has_code(wrong, "WRONG_BROADCAST"):
		return "Aceptó un broadcast que no es la última IP"
	return ""

func _ticket() -> Dictionary:
	return {"possible": true, "block": "192.168.0.0/24", "requirements": [{"name": "LAN", "hosts": 60}]}

func _has_code(errors: Array, code: String) -> bool:
	for error in errors:
		if error.code == code:
			return true
	return false

