extends RefCounted

func test_parseo_estricto() -> String:
	var valid := {
		"0.0.0.0": 0,
		"192.168.1.1": 3232235777,
		"255.255.255.255": 4294967295
	}
	for text in valid:
		var result := IpMath.parse_ipv4(text)
		if not result.ok or result.value != valid[text]:
			return "No parseó %s" % text
	for text in ["256.1.1.1", "1.2.3", "a.b.c.d", "01.2.3.4", "1.2.3.4 "]:
		if IpMath.parse_ipv4(text).ok:
			return "Aceptó entrada inválida: %s" % text
	return ""

func test_ida_y_vuelta() -> String:
	for value in [0, 1, 16777215, 3232235777, 4294967295]:
		var text := IpMath.ip_to_string(value)
		var parsed := IpMath.parse_ipv4(text)
		if not parsed.ok or parsed.value != value:
			return "Falló ida y vuelta para %d" % value
	return ""

func test_red_broadcast_y_usables() -> String:
	var ip: int = IpMath.parse_ipv4("192.168.10.77").value
	var expected := {
		24: ["192.168.10.0", "192.168.10.255", 254],
		25: ["192.168.10.0", "192.168.10.127", 126],
		26: ["192.168.10.64", "192.168.10.127", 62],
		27: ["192.168.10.64", "192.168.10.95", 30],
		28: ["192.168.10.64", "192.168.10.79", 14],
		29: ["192.168.10.72", "192.168.10.79", 6],
		30: ["192.168.10.76", "192.168.10.79", 2]
	}
	for prefix in expected:
		var network := IpMath.network_of(ip, prefix)
		if IpMath.ip_to_string(network) != expected[prefix][0]:
			return "Red incorrecta para /%d" % prefix
		if IpMath.ip_to_string(IpMath.broadcast_of(network, prefix)) != expected[prefix][1]:
			return "Broadcast incorrecto para /%d" % prefix
		if IpMath.usable_hosts(prefix) != expected[prefix][2]:
			return "Usables incorrectos para /%d" % prefix
	return ""

func test_alineacion_y_solapamiento() -> String:
	var base: int = IpMath.parse_ipv4("10.0.0.0").value
	if not IpMath.is_aligned(base + 64, 26) or IpMath.is_aligned(base + 32, 26):
		return "Alineación incorrecta"
	if not IpMath.overlaps(base, 26, base + 32, 27):
		return "No detectó contención"
	if IpMath.overlaps(base, 26, base + 64, 26):
		return "Marcó bloques adyacentes como solapados"
	return ""

func test_mascara() -> String:
	if IpMath.prefix_to_mask(24) != "255.255.255.0" or IpMath.prefix_to_mask(30) != "255.255.255.252":
		return "Máscara incorrecta"
	return ""

