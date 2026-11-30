class_name SubnetToken
extends Button

var subnet_name := ""
var subnet_prefix := 30
var subnet_hosts := 0
var token_color := Color("#72f19b")

func configure(name_value: String, prefix_value: int, hosts_value: int, color_value: Color) -> void:
	subnet_name = name_value
	subnet_prefix = prefix_value
	subnet_hosts = hosts_value
	token_color = color_value
	text = "%s  /%d" % [subnet_name, subnet_prefix]
	tooltip_text = "Arrastra este bloque a la regla. /%d ofrece %d IP usables." % [subnet_prefix, IpMath.usable_hosts(subnet_prefix)]
	custom_minimum_size = Vector2(74, 20)

func _get_drag_data(_at_position: Vector2) -> Variant:
	var preview := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = token_color
	style.border_color = Color("#e2f0d9")
	style.set_border_width_all(1)
	preview.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = "  %s /%d  " % [subnet_name, subnet_prefix]
	label.add_theme_color_override("font_color", Color("#07100a"))
	label.add_theme_font_size_override("font_size", 9)
	preview.add_child(label)
	set_drag_preview(preview)
	return {
		"kind": "subnet_block",
		"name": subnet_name,
		"prefix": subnet_prefix,
		"hosts": subnet_hosts,
		"color": token_color
	}

