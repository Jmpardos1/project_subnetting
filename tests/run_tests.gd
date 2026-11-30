extends SceneTree

const TEST_FILES := [
	"res://tests/test_ip_math.gd",
	"res://tests/test_solver.gd",
	"res://tests/test_validator.gd",
	"res://tests/test_ticket_gen.gd",
	"res://tests/test_experience.gd"
]

func _initialize() -> void:
	var failures := 0
	var total := 0
	for path in TEST_FILES:
		var script = load(path)
		if script == null:
			failures += 1
			print("✗ No se pudo cargar %s" % path)
			continue
		var suite = script.new()
		for method in suite.get_method_list():
			var name: String = method.name
			if not name.begins_with("test_"):
				continue
			total += 1
			var message = suite.call(name)
			if str(message).is_empty():
				print("✓ %s.%s" % [path.get_file(), name])
			else:
				failures += 1
				print("✗ %s.%s: %s" % [path.get_file(), name, message])
	print("\n%d pruebas, %d fallos" % [total, failures])
	quit(1 if failures > 0 else 0)

