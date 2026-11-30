class_name AddressRuler
extends Control

const GRID := Color("#1b3a27")
const BORDER := Color("#5fa474")
const TEXT := Color("#07100a")
const SEGMENT_COLORS := [Color("#72e89b"), Color("#d6ad52"), Color("#77b5a3"), Color("#c9775f"), Color("#9abf64")]

var segments: Array[Dictionary] = []

func _ready() -> void:
	custom_minimum_size = Vector2(0, 36)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_segments(value: Array[Dictionary]) -> void:
	segments = value
	queue_redraw()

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
	draw_rect(Rect2(Vector2.ZERO, size), BORDER, false, 1.0)

