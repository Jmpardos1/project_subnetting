class_name SubnetToken
extends Button

var subnet_name := ""
var subnet_hosts := 0
var token_color := Color("#72f19b")
var prefix_provider: Callable

func configure(name_value: String, hosts_value: int, color_value: Color, provider: Callable) -> void:
	subnet_name = name_value
	subnet_hosts = hosts_value
	token_color = color_value
	prefix_provider = provider
	text = "%s · %d h" % [subnet_name, subnet_hosts]
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tooltip_text = "Primero calcula y escribe el prefijo de esta subred; después arrastra la ficha."
	custom_minimum_size = Vector2(74, 20)

func _get_drag_data(_at_position: Vector2) -> Variant:
	var subnet_prefix := -1
	if prefix_provider.is_valid():
		subnet_prefix = int(prefix_provider.call())
	if subnet_prefix < NetworkRules.MIN_PREFIX or subnet_prefix > NetworkRules.MAX_HOST_PREFIX:
		tooltip_text = "Falta un prefijo válido. Calcúlalo desde %d hosts y escríbelo en la tabla." % subnet_hosts
		return null
	var preview := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = token_color
	style.border_color = Color("#e2f0d9")
	style.set_border_width_all(1)
	preview.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = "  %s · /%d  " % [subnet_name, subnet_prefix]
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

