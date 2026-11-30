class_name IpMath
extends RefCounted

const MAX_IP := 4294967295

static func parse_ipv4(text: String) -> Dictionary:
	if text != text.strip_edges() or text.is_empty():
		return {"ok": false, "error": "Formato IPv4 inválido"}
	var parts := text.split(".", false)
	if parts.size() != 4:
		return {"ok": false, "error": "Una IPv4 necesita cuatro octetos"}
	var value: int = 0
	for part in parts:
		if part.is_empty() or (part.length() > 1 and part.begins_with("0")):
			return {"ok": false, "error": "Octeto inválido"}
		for index in range(part.length()):
			var code := part.unicode_at(index)
			if code < 48 or code > 57:
				return {"ok": false, "error": "Solo se permiten dígitos"}
		var octet := int(part)
		if octet < 0 or octet > 255:
			return {"ok": false, "error": "Cada octeto debe estar entre 0 y 255"}
		value = value * 256 + octet
	return {"ok": true, "value": value}

static func ip_to_string(value: int) -> String:
	if value < 0 or value > MAX_IP:
		return ""
	return "%d.%d.%d.%d" % [
		(value >> 24) & 255,
		(value >> 16) & 255,
		(value >> 8) & 255,
		value & 255
	]

static func block_size(prefix: int) -> int:
	if prefix < 0 or prefix > 32:
		return 0
	return 1 << (32 - prefix)

static func network_of(ip: int, prefix: int) -> int:
	var size := block_size(prefix)
	if size <= 0 or ip < 0 or ip > MAX_IP:
		return -1
	return int(floor(float(ip) / float(size))) * size

static func broadcast_of(network: int, prefix: int) -> int:
	var size := block_size(prefix)
	return -1 if size <= 0 else network + size - 1

static func usable_hosts(prefix: int) -> int:
	if prefix > NetworkRules.MAX_HOST_PREFIX:
		return 0
	var size := block_size(prefix)
	return max(0, size - 2)

static func first_usable(network: int) -> int:
	return network + 1

static func last_usable(network: int, prefix: int) -> int:
	return broadcast_of(network, prefix) - 1

static func is_aligned(network: int, prefix: int) -> bool:
	return network_of(network, prefix) == network

static func overlaps(a_network: int, a_prefix: int, b_network: int, b_prefix: int) -> bool:
	return a_network <= broadcast_of(b_network, b_prefix) and b_network <= broadcast_of(a_network, a_prefix)

static func contains(parent_network: int, parent_prefix: int, child_network: int, child_prefix: int) -> bool:
	return child_network >= parent_network and broadcast_of(child_network, child_prefix) <= broadcast_of(parent_network, parent_prefix)

static func parse_cidr(text: String) -> Dictionary:
	var parts := text.split("/", false)
	if parts.size() != 2 or not parts[1].is_valid_int():
		return {"ok": false, "error": "CIDR inválido"}
	var parsed := parse_ipv4(parts[0])
	var prefix := int(parts[1])
	if not parsed.ok or prefix < 0 or prefix > 32:
		return {"ok": false, "error": "CIDR inválido"}
	var network := network_of(parsed.value, prefix)
	return {
		"ok": true,
		"ip": parsed.value,
		"prefix": prefix,
		"network": network,
		"broadcast": broadcast_of(network, prefix),
		"size": block_size(prefix)
	}

static func prefix_to_mask(prefix: int) -> String:
	if prefix < 0 or prefix > 32:
		return ""
	var mask: int = 0 if prefix == 0 else ((1 << 32) - 1) ^ ((1 << (32 - prefix)) - 1)
	return ip_to_string(mask)

