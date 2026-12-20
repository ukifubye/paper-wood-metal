extends SceneTree
## 探针：压板开门后，金属人能不能真的从门口走出箱子（斜坡与箱沿之间的 0.23 缺口会不会卡住）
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
	main.latch_open = true      # 关卡规则：门要先拔插销、再被藤撑住才常开
	main._grow_vine()
	main.set_active(3, true)
	main.chars[3].position = Vector3(-4.3, 0.3, -1.95)
	for i in 6:
		await process_frame
	await create_timer(1.3).timeout
	print("gate_open=", main.gate_open, " rotZ=", rad_to_deg(main._hinge.rotation.z))
	main.chars[3].position = Vector3(-1.3, 0.3, -0.5)
	for i in 10:
		await process_frame
	_key(KEY_D, true)
	for i in 150:
		await physics_frame
		if main.chars[3].position.x > 1.0:
			break
	_key(KEY_D, false)
	var p: Vector3 = main.chars[3].position
	print("METAL after walk: x=%.2f y=%.2f z=%.2f -> %s" % [p.x, p.y, p.z, "OUT" if p.x > 0.3 else "STUCK"])
	quit(0)
