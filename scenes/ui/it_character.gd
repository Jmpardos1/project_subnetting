class_name ItCharacter
extends Control

var accent := Color("#72f19b")
var skin := Color("#b88465")
var hair := Color("#18251d")
var badge_text := "TI"

func configure(seed_text: String) -> void:
	var palette := [Color("#72f19b"), Color("#d6a84b"), Color("#77b5a3"), Color("#c9775f")]
	var seed_value := absi(seed_text.hash())
	accent = palette[seed_value % palette.size()]
	skin = [Color("#b88465"), Color("#d0a47f"), Color("#805744"), Color("#c28b6c")][seed_value % 4]
	hair = [Color("#18251d"), Color("#34251d"), Color("#253248")][seed_value % 3]
	queue_redraw()

func _ready() -> void:
	custom_minimum_size = Vector2(150, 210)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	# Terminal frame.
	draw_rect(Rect2(4, 4, size.x - 8, size.y - 8), Color("#07140c"), true)
	draw_rect(Rect2(4, 4, size.x - 8, size.y - 8), accent, false, 2)
	# Torso and jacket.
	draw_colored_polygon(PackedVector2Array([Vector2(27, 205), Vector2(38, 137), Vector2(70, 124), Vector2(112, 137), Vector2(127, 205)]), Color("#213a2b"))
	draw_colored_polygon(PackedVector2Array([Vector2(42, 140), Vector2(72, 168), Vector2(105, 140), Vector2(91, 205), Vector2(57, 205)]), Color("#d1d5c1"))
	# Neck and face.
	draw_rect(Rect2(66, 112, 22, 27), skin, true)
	draw_rect(Rect2(46, 39, 63, 82), skin, true)
	draw_rect(Rect2(41, 65, 8, 26), skin.darkened(0.12), true)
	draw_rect(Rect2(108, 65, 8, 26), skin.darkened(0.12), true)
	# Hair and features.
	draw_colored_polygon(PackedVector2Array([Vector2(44, 69), Vector2(47, 36), Vector2(61, 25), Vector2(102, 31), Vector2(111, 58), Vector2(99, 49), Vector2(88, 53), Vector2(77, 43), Vector2(65, 54), Vector2(52, 50)]), hair)
	draw_rect(Rect2(60, 73, 8, 4), Color("#121a15"), true)
	draw_rect(Rect2(89, 73, 8, 4), Color("#121a15"), true)
	draw_line(Vector2(73, 96), Vector2(86, 96), Color("#754739"), 2)
	# Glasses and IT badge.
	draw_rect(Rect2(54, 67, 22, 15), accent, false, 2)
	draw_rect(Rect2(83, 67, 22, 15), accent, false, 2)
	draw_line(Vector2(76, 73), Vector2(83, 73), accent, 2)
	draw_rect(Rect2(93, 161, 24, 28), Color("#0a1810"), true)
	draw_rect(Rect2(93, 161, 24, 28), accent, false, 1)
	draw_string(ThemeDB.fallback_font, Vector2(99, 179), badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, accent)
	# Scanlines.
	for y in range(8, int(size.y - 8), 5):
		draw_line(Vector2(5, y), Vector2(size.x - 5, y), Color(0, 0, 0, 0.10), 1)

