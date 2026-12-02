class_name AddressRuler
extends Control

signal subnet_dropped(subnet_name: String, network: String, prefix: int, gateway: String)

const GRID := Color("#1b3a27")
const BORDER := Color("#5fa474")
const TEXT := Color("#07100a")
const SEGMENT_COLORS := [Color("#72e89b"), Color("#d6ad52"), Color("#77b5a3"), Color("#c9775f"), Color("#9abf64")]

var segments: Array[Dictionary] = []
var parent: Dictionary = {}
var drop_preview: Dictionary = {}

func _ready() -> void:
	custom_minimum_size = Vector2(0, 36)
	# Debe recibir eventos GUI para aceptar las fichas arrastradas.
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_segments(value: Array[Dictionary]) -> void:
	segments = value
	queue_redraw()

func configure_ticket(ticket: Dictionary) -> void:
	parent = IpMath.parse_cidr(str(ticket.get("block", "")))
	drop_preview.clear()
	queue_redraw()

func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY or data.get("kind", "") != "subnet_block" or not parent.get("ok", false):
		return false
	if IpMath.block_size(int(data.get("prefix", -1))) > int(parent.get("size", 0)):
		drop_preview.clear()
		queue_redraw()
		return false
	drop_preview = _placement_for(at_position, data)
	queue_redraw()
	return true

func _drop_data(at_position: Vector2, data: Variant) -> void:
	var placement := _placement_for(at_position, data)
	drop_preview.clear()
	queue_redraw()
	subnet_dropped.emit(str(data.name), IpMath.ip_to_string(placement.network), int(data.prefix), IpMath.ip_to_string(placement.network + 1))

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		drop_preview.clear()
		queue_redraw()

func _placement_for(at_position: Vector2, data: Dictionary) -> Dictionary:
	var prefix := int(data.prefix)
	var child_size := IpMath.block_size(prefix)
	var parent_size := int(parent.get("size", 1))
	var raw_offset := clampi(int((at_position.x / maxf(size.x, 1.0)) * parent_size), 0, maxi(0, parent_size - child_size))
	var snapped_offset := int(floor(float(raw_offset) / float(child_size))) * child_size
	return {
		"network": int(parent.network) + snapped_offset,
		"prefix": prefix,
		"start": float(snapped_offset) / float(parent_size),
		"length": float(child_size) / float(parent_size),
		"name": str(data.name),
		"color": data.get("color", Color("#72f19b"))
	}

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#06100a"), true)
	for index in range(17):
		var x: float = floor(size.x * float(index) / 16.0)
		draw_line(Vector2(x, 0), Vector2(x, size.y), GRID, 1.0)
	for index in range(5):
		var y: float = floor(size.y * float(index) / 4.0)
		draw_line(Vector2(0, y), Vector2(size.x, y), GRID, 1.0)
	for index in range(segments.size()):
		var segment := segments[index]
		var start := clampf(float(segment.start), 0.0, 1.0)
		var length := clampf(float(segment.length), 0.0, 1.0 - start)
		if length <= 0.0:
			continue
		var rect := Rect2(Vector2(start * size.x, 1), Vector2(maxf(2.0, length * size.x), size.y - 2))
		var color: Color = SEGMENT_COLORS[index % SEGMENT_COLORS.size()]
		draw_rect(rect, color, true)
		draw_rect(rect, Color("#07100a"), false, 1.0)
		if rect.size.x > 28:
			var label := "%s /%d" % [str(segment.name), int(segment.prefix)]
			draw_string(ThemeDB.fallback_font, rect.position + Vector2(3, 13), label, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 5, 7, TEXT)
	if not drop_preview.is_empty():
		var ghost := Rect2(Vector2(float(drop_preview.start) * size.x, 1), Vector2(float(drop_preview.length) * size.x, size.y - 2))
		var ghost_color: Color = drop_preview.color
		ghost_color.a = 0.55
		draw_rect(ghost, ghost_color, true)
		draw_rect(ghost, Color("#f0e7a2"), false, 2.0)
		if ghost.size.x > 28:
			draw_string(ThemeDB.fallback_font, ghost.position + Vector2(3, 25), "SOLTAR AQUÍ", HORIZONTAL_ALIGNMENT_LEFT, ghost.size.x - 5, 7, Color("#f0e7a2"))
	elif segments.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(8, size.y / 2 + 3), "ARRASTRA UN BLOQUE DESDE LA BANDEJA", HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 8, BORDER)
	draw_rect(Rect2(Vector2.ZERO, size), BORDER, false, 1.0)

