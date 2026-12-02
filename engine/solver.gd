class_name SubnetSolver
extends RefCounted

static func required_prefix(hosts: int, gateway_counts: bool = NetworkRules.GATEWAY_COUNTS_AS_HOST) -> int:
	var needed := hosts + (1 if gateway_counts else 0)
	for prefix in range(NetworkRules.MAX_HOST_PREFIX, NetworkRules.MIN_PREFIX - 1, -1):
		if IpMath.usable_hosts(prefix) >= needed:
			return prefix
	return -1

static func solve(ticket: Dictionary) -> Dictionary:
	var parent := IpMath.parse_cidr(str(ticket.get("block", "")))
	if not parent.ok:
		return {"possible": false, "reason": "BAD_BLOCK", "subnets": []}
	var planned: Array[Dictionary] = []
	var requirements: Array = ticket.get("requirements", [])
	for index in range(requirements.size()):
		var requirement: Dictionary = requirements[index]
		var gateway_counts: bool = requirement.get("gateway_required", true)
		var prefix: int = requirement.get("exact_prefix", required_prefix(int(requirement.get("hosts", 0)), gateway_counts))
		if prefix < NetworkRules.MIN_PREFIX or prefix > NetworkRules.MAX_HOST_PREFIX:
			return {"possible": false, "reason": "CAPACITY", "subnets": []}
		planned.append({
			"requirement": requirement,
			"prefix": prefix,
			"size": IpMath.block_size(prefix),
			"order": index
		})
	planned.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.size > b.size)
	var total := 0
	for item in planned:
		total += int(item.size)
	if total > int(parent.size):
		return {"possible": false, "reason": "CAPACITY", "subnets": []}
	var cursor: int = parent.network
	var result: Array[Dictionary] = []
	for item in planned:
		var requirement: Dictionary = item.requirement
		result.append({
			"name": requirement.name,
			"network": IpMath.ip_to_string(cursor),
			"prefix": item.prefix,
			"gateway": "" if not requirement.get("gateway_required", true) else IpMath.ip_to_string(cursor + 1),
			"broadcast": IpMath.ip_to_string(IpMath.broadcast_of(cursor, item.prefix)),
			"vlan": requirement.get("vlan", null),
			"order": item.order
		})
		cursor += int(item.size)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order < b.order)
	for row in result:
		row.erase("order")
	return {"possible": true, "reason": "", "subnets": result}

static func ruler_segments(ticket: Dictionary, subnets: Array) -> Array[Dictionary]:
	var parent := IpMath.parse_cidr(str(ticket.get("block", "")))
	var segments: Array[Dictionary] = []
	if not parent.ok:
		return segments
	for row in subnets:
		var parsed := IpMath.parse_ipv4(str(row.get("network", "")))
		var prefix := int(row.get("prefix", -1))
		if not parsed.ok or prefix < NetworkRules.MIN_PREFIX or prefix > NetworkRules.MAX_HOST_PREFIX:
			continue
		segments.append({
			"name": row.get("name", "Red"),
			"prefix": prefix,
			"start": float(parsed.value - parent.network) / float(parent.size),
			"length": float(IpMath.block_size(prefix)) / float(parent.size)
		})
	return segments

