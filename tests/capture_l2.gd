extends SceneTree
## 第二关（书桌）状态截图
##   godot --path . --resolution 1280x720 --script res://tests/capture_l2.gd -- /abs/prefix

const MainScript = preload("res://src/main.gd")

var main

func _initialize() -> void:
	_run()

func _shot(path: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	var err: int = img.save_png(path)
	print("SAVE ", path, " err=", err)

func _cam(target: Vector3, yaw: float, pitch: float, dist: float, frames: int = 60) -> void:
	main.cam_rig.target_desired = target
	main.cam_rig.yaw_desired = yaw
	main.cam_rig.pitch_desired = pitch
	main.cam_rig.dist_desired = dist
	for i in frames:
		await process_frame

func _wait_idle() -> void:
	var n := 0
	while main.busy and n < 600:
		await process_frame
		n += 1

func _key(code: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)

func _run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	var args := OS.get_cmdline_user_args()
	var prefix: String = String(args[0]) if args.size() > 0 else "res://screenshots/l2"
	main = MainScript.new()
	root.add_child(main)
	for i in 20:
		await process_frame
	main.goto_level(2)
	for i in 30:
		await process_frame

	# 0 开局全景
	await _shot("%s_0_start.png" % prefix)

	# 1 抽屉被纸人顶开（近景看抽屉托盘 + 电池）
	main.set_active(1, true)
	main.chars[1].position = Vector3(-3.6, 0.0, 1.1)
	await process_frame
	main.try_interact()
	await _wait_idle()
	for i in 20:
		await process_frame
	await _cam(Vector3(-3.5, -0.55, 1.9), 18.0, 30.0, 5.0)
	await _shot("%s_1_drawer.png" % prefix)

	# 2 取电池 + 金属人搭断口 → 风扇转（风的可视化）
	main.cam_rig.reset_view()
	main.set_active(3, true)
	main.chars[3].position = Vector3(-3.6, 0.0, 1.2)
	await process_frame
	main.try_interact()
	await _wait_idle()
	main.chars[3].position = Vector3(-0.67, 0.0, -0.8)
	await process_frame
	main.try_interact()
	for i in 40:
		await process_frame
	await _cam(Vector3(0.2, 0.4, 0.6), 0.0, 36.0, 11.0)
	await _shot("%s_2_fan.png" % prefix)

	# 3 纸人乘风滑翔（空中一帧）
	main.set_active(1, true)
	main.chars[1].position = Vector3(0.6, 0.0, 0.5)
	main.chars[1].velocity = Vector3.ZERO
	await process_frame
	await _cam(Vector3(0.6, 0.2, 2.4), 30.0, 30.0, 12.0)
	_key(KEY_SPACE, true)
	for i in 70:
		await process_frame
	_key(KEY_SPACE, false)
	await _shot("%s_3_glide.png" % prefix)
	for i in 90:
		await process_frame

	# 4 木人拔插头（断电：台灯灭、电弧灭）
	main.set_active(2, true)
	main.chars[2].position = Vector3(5.3, 0.0, 1.05)
	await process_frame
	main.try_interact()
	for i in 20:
		await process_frame
	await _cam(Vector3(4.4, 0.3, 1.2), 0.0, 34.0, 9.0)
	await _shot("%s_4_unplugged.png" % prefix)

	# 5 木人在盆栽长藤 → 顺藤滑下（滑到一半抓动作）→ 落到椅面
	main.set_active(2, true)
	main.chars[2].position = Vector3(4.05, 0.0, 1.1)
	await process_frame
	main.try_interact()
	for i in 45:
		await process_frame
	main.chars[2].position = Vector3(4.05, 0.0, 1.42)
	await process_frame
	main.try_interact()
	for i in 34:
		await process_frame
	await _cam(Vector3(2.6, -0.5, 3.2), 20.0, 28.0, 12.0)
	await _shot("%s_5a_vineslide.png" % prefix)
	await _wait_idle()
	await _cam(Vector3(1.2, -0.7, 7.6), 16.0, 32.0, 12.0)
	await _shot("%s_5_chair.png" % prefix)

	# 6 提示面板（第二关 4 层看两条）
	main.toggle_tips()
	main.toggle_tips()
	await process_frame
	await _shot("%s_6_tips.png" % prefix)

	quit(0)
