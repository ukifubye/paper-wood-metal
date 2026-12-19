extends SceneTree
## 输入链路冒烟（无头）：
##   1) 注入 D 键按住 0.5s → 纸人向右(+X)移动并转身
##   2) 相机 yaw 转 90° 后按住 W → 仍向「屏幕上方」= 世界 -X 移动（相机相对输入）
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
	var ok1: bool = held and (x1 - x0 > 0.3) and absf(yaw1 - PI * 0.5) < 0.2
	print("INPUT   ", "PASS" if ok1 else "FAIL")

	# 2) 相机转 90°（+X 侧机位）后：W = 屏幕上方 = 世界 -X
	main.cam_rig.yaw = 90.0
	main.cam_rig.yaw_desired = 90.0
	main.cam_rig.apply()
	await process_frame
	await process_frame
	var x2: float = main.chars[1].position.x
	var z2: float = main.chars[1].position.z
	var cam_yaw_seen: float = main.chars[1].cam_yaw
	_key(KEY_W, true)
	for i in 30:
		await process_frame
	_key(KEY_W, false)
	var x3: float = main.chars[1].position.x
	var z3: float = main.chars[1].position.z
	print("cam_yaw seen by char = %.2f rad (期望 1.57)" % cam_yaw_seen)
	print("W with cam yaw 90: dx=%.2f dz=%.2f (期望 dx<0, dz≈0)" % [x3 - x2, z3 - z2])
	var ok2: bool = absf(cam_yaw_seen - PI * 0.5) < 0.02 and (x3 - x2 < -0.3) and absf(z3 - z2) < 0.15
	print("CAM-REL ", "PASS" if ok2 else "FAIL")

	# 3) 长按 Q 持续旋转（不是 90° 跳格）：按 20 帧 yaw_desired 应为负且不是 90 的倍数
	main.cam_rig.yaw = 0.0
	main.cam_rig.yaw_desired = 0.0
	main.cam_rig.apply()
	_key(KEY_Q, true)
	for i in 20:
		await process_frame
	_key(KEY_Q, false)
	var qyaw: float = main.cam_rig.yaw_desired
	print("hold Q 20 frames: yaw_desired=%.1f (期望 负值、非 -90 整)" % qyaw)
	var ok3: bool = qyaw < -3.0 and absf(absf(qyaw) - 90.0) > 2.0
	print("Q-CONT  ", "PASS" if ok3 else "FAIL")

	# 4) 长按 E 持续旋转（顺时针 = 与 Q 相反方向）
	main.cam_rig.yaw = 0.0
	main.cam_rig.yaw_desired = 0.0
	main.cam_rig.apply()
	_key(KEY_E, true)
	for i in 20:
		await process_frame
	_key(KEY_E, false)
	var eyaw: float = main.cam_rig.yaw_desired
	print("hold E 20 frames: yaw_desired=%.1f (期望 正值，与 Q 反向)" % eyaw)
	var ok4: bool = eyaw > 3.0
	print("E-CONT  ", "PASS" if ok4 else "FAIL")
	print("RESULT  ", "PASS" if (ok1 and ok2 and ok3 and ok4) else "FAIL")
	quit(0 if (ok1 and ok2 and ok3 and ok4) else 1)
