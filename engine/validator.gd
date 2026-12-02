class_name SubnetValidator
extends RefCounted

static func validate(ticket: Dictionary, answer: Dictionary) -> Array[Dictionary]:
	var decision: String = answer.get("decision", "approve")
	if decision == "reject":
		if ticket.get("possible", true):
			return [NetworkCitation.make("WRONG_REJECT", "El expediente sí tiene una solución válida. Dimensiona cada área antes de rechazarlo.", "dimensionamiento")]
		if answer.get("reject_reason", "") != ticket.get("reject_reason", ""):
			return [NetworkCitation.make("WRONG_REJECT_REASON", "El rechazo es correcto, pero el motivo elegido no corresponde al problema real.", "dimensionamiento")]
		return []
	if not ticket.get("possible", true):
		return [NetworkCitation.make("WRONG_APPROVE", "La solicitud no cabe en el bloque disponible. Un diseño aprobado debe ser realizable.", "dimensionamiento")]

	var errors: Array[Dictionary] = []
	var parent := IpMath.parse_cidr(str(ticket.get("block", "")))
	var rows: Array = answer.get("subnets", [])
	var valid_rows: Array[Dictionary] = []
	for requirement in ticket.get("requirements", []):
		var row := _find_row(rows, str(requirement.name))
		if row.is_empty():
			errors.append(NetworkCitation.make("MISSING_SUBNET", "Falta una subred para %s." % requirement.name, "fundamentos", requirement.name))
			continue
		var parsed := IpMath.parse_ipv4(str(row.get("network", "")))
		var prefix := int(row.get("prefix", -1))
		if not parsed.ok or prefix < NetworkRules.MIN_PREFIX or prefix > NetworkRules.MAX_HOST_PREFIX:
			errors.append(NetworkCitation.make("BAD_FORMAT", "%s: escribe una IPv4 válida y un prefijo entre /8 y /30." % requirement.name, "fundamentos", requirement.name))
			continue
		var network: int = parsed.value
		var broadcast := IpMath.broadcast_of(network, prefix)
		if not IpMath.is_aligned(network, prefix):
			errors.append(NetworkCitation.make("MISALIGNED", "%s/%d no está alineada: un /%d empieza cada %d direcciones." % [IpMath.ip_to_string(network), prefix, prefix, IpMath.block_size(prefix)], "dimensionamiento", requirement.name))
		if not IpMath.contains(parent.network, parent.prefix, network, prefix):
			errors.append(NetworkCitation.make("OUT_OF_BLOCK", "%s sale del bloque %s." % [requirement.name, ticket.block], "fundamentos", requirement.name))
		var gateway_required: bool = requirement.get("gateway_required", true)
		var needed := int(requirement.get("hosts", 0)) + (1 if gateway_required else 0)
		if IpMath.usable_hosts(prefix) < needed:
			errors.append(NetworkCitation.make("NOT_ENOUGH_HOSTS", "%s necesita %d IP usables, pero /%d solo ofrece %d." % [requirement.name, needed, prefix, IpMath.usable_hosts(prefix)], "dimensionamiento", requirement.name))
		if requirement.has("exact_prefix") and prefix != int(requirement.exact_prefix):
			var code := "WASTEFUL_P2P" if requirement.get("p2p", false) else "WRONG_PREFIX"
			errors.append(NetworkCitation.make(code, "%s debe usar /%d según la regla de diseño del expediente." % [requirement.name, requirement.exact_prefix], "punto_a_punto" if requirement.get("p2p", false) else "dimensionamiento", requirement.name))
		_validate_broadcast(requirement, row, broadcast, errors)
		if gateway_required:
			_validate_gateway(requirement, row, network, broadcast, errors)
		if requirement.has("vlan"):
			var vlan := int(row.get("vlan", 0))
			if vlan < 2 or vlan > 4094:
				errors.append(NetworkCitation.make("VLAN_INVALID_ID", "%s: usa un ID de VLAN entre 2 y 4094; la VLAN 1 no se asigna a usuarios." % requirement.name, "vlans", requirement.name))
			elif vlan != int(requirement.vlan):
				errors.append(NetworkCitation.make("PORT_WRONG_VLAN", "%s debe conservar la VLAN %d indicada en el plano." % [requirement.name, requirement.vlan], "vlans", requirement.name))
		valid_rows.append({"name": requirement.name, "network": network, "prefix": prefix})

	for first_index in range(valid_rows.size()):
		for second_index in range(first_index + 1, valid_rows.size()):
			var first := valid_rows[first_index]
			var second := valid_rows[second_index]
			if IpMath.overlaps(first.network, first.prefix, second.network, second.prefix):
				errors.append(NetworkCitation.make("OVERLAP", "%s y %s ocupan direcciones que se solapan." % [first.name, second.name], "dimensionamiento"))

	if ticket.get("vlan_challenge", false):
		if not answer.get("trunk_ready", false):
			errors.append(NetworkCitation.make("TRUNK_MISSING_VLAN", "El trunk debe transportar todas las VLAN que cruzan entre switches.", "vlans"))
		if not answer.get("l3_ready", false):
			errors.append(NetworkCitation.make("NO_L3_FOR_INTERVLAN", "Para comunicar VLAN distintas hace falta un router o switch de capa 3.", "vlans"))
	return errors

static func _find_row(rows: Array, name: String) -> Dictionary:
	for row in rows:
		if str(row.get("name", "")) == name:
			return row
	return {}

static func _validate_gateway(requirement: Dictionary, row: Dictionary, network: int, broadcast: int, errors: Array[Dictionary]) -> void:
	var parsed := IpMath.parse_ipv4(str(row.get("gateway", "")))
	if not parsed.ok:
		errors.append(NetworkCitation.make("BAD_FORMAT", "%s: el gateway no tiene un formato IPv4 válido." % requirement.name, "gateway", requirement.name))
		return
	var gateway: int = parsed.value
	if gateway == network or gateway == broadcast:
		errors.append(NetworkCitation.make("GW_IS_NET_OR_BCAST", "%s está reservada como dirección de %s." % [IpMath.ip_to_string(gateway), "red" if gateway == network else "broadcast"], "gateway", requirement.name))
	elif gateway < network or gateway > broadcast:
		errors.append(NetworkCitation.make("GW_OUTSIDE_SUBNET", "El gateway de %s no pertenece a su propia subred." % requirement.name, "gateway", requirement.name))
	elif NetworkRules.GATEWAY_FIRST_USABLE and gateway != network + 1:
		errors.append(NetworkCitation.make("GW_NOT_FIRST", "La convención de la empresa exige %s como primera IP usable." % IpMath.ip_to_string(network + 1), "gateway", requirement.name))

static func _validate_broadcast(requirement: Dictionary, row: Dictionary, expected: int, errors: Array[Dictionary]) -> void:
	var parsed := IpMath.parse_ipv4(str(row.get("broadcast", "")))
	if not parsed.ok:
		errors.append(NetworkCitation.make("BAD_BROADCAST_FORMAT", "%s: calcula y escribe una dirección de broadcast IPv4 válida." % requirement.name, "broadcast", requirement.name))
		return
	if int(parsed.value) != expected:
		errors.append(NetworkCitation.make("WRONG_BROADCAST", "%s: el broadcast no coincide con la última dirección de la subred /%d." % [requirement.name, int(row.get("prefix", -1))], "broadcast", requirement.name))

