extends SceneTree
## 输入链路冒烟（无头）：注入 D 键按住 0.5s → 纸人应当向右移动
##   godot --headless --path . --script res://tests/test_input.gd

const MainScript = preload("res://src/main.gd")

func _initialize() -> void:
	_run()

func _key(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)

func _run() -> void:
	await process_frame
	var main = MainScript.new()
	root.add_child(main)
	for i in 6:
		await process_frame
	var x0: float = main.chars[1].position.x
	var yaw0: float = main.chars[1].facing
	_key(KEY_D, true)
	for i in 30:
		await process_frame
	var held: bool = Input.is_key_pressed(KEY_D)
	var x1: float = main.chars[1].position.x
	_key(KEY_D, false)
	for i in 4:
		await process_frame
	var yaw1: float = main.chars[1].facing
	print("is_key_pressed(D) while held = ", held)
	print("paper x: %.2f -> %.2f (dx=%.2f)" % [x0, x1, x1 - x0])
	print("facing: %.2f -> %.2f  (期望 +PI/2=%.2f)" % [yaw0, yaw1, PI * 0.5])
	print("RESULT ", "PASS" if (held and x1 - x0 > 0.3 and absf(yaw1 - PI * 0.5) < 0.2) else "FAIL")
	quit(0)
