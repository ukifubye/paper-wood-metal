extends SceneTree
## 第一关「一扇门 · 三把锁」状态截图（验收用）
##   godot --path . --resolution 1280x720 --script res://tests/capture_r1.gd -- /abs/prefix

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

func _cam(target: Vector3, yaw: float, pitch: float, dist: float, frames: int = 70) -> void:
	main.cam_rig.target_desired = target
	main.cam_rig.yaw_desired = yaw
	main.cam_rig.pitch_desired = pitch
	main.cam_rig.dist_desired = dist
	for i in frames:
		await process_frame

func _run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	var args := OS.get_cmdline_user_args()
	var prefix: String = String(args[0]) if args.size() > 0 else "res://screenshots/r1"
	main = MainScript.new()
	root.add_child(main)
	for i in 20:
		await process_frame

	# 0 初始全景
	await _shot("%s_0_start.png" % prefix)

	# 1 箱外看门板外侧的插销
	await _cam(Vector3(-0.55, 0.55, -0.6), 90.0, 26.0, 5.2)
	await _shot("%s_1_latch.png" % prefix)

	# 2 插销拔了、金属人踩板 → 门翻下（还没长藤）
	main.latch_open = true
	main._latch.visible = false
	main._latch_fallen.visible = true
	main.set_active(3, true)
	main.chars[3].position = Vector3(-4.3, 0.3, -1.95)
	await create_timer(1.2).timeout
	await _cam(Vector3(-2.2, 0.8, -0.6), 0.0, 40.0, 11.0)
	await _shot("%s_2_gate_open.png" % prefix)

	# 3 金属人松脚 → 门弹回（toast 在屏幕上）
	main.chars[3].position = Vector3(-3.2, 0.3, -1.0)
	await create_timer(0.6).timeout
	await _shot("%s_3_gate_back.png" % prefix)

	# 4 木人长藤（门关着时）→ 近景看藤缠门轴
	main.set_active(2, true)
	main.chars[2].position = Vector3(-1.62, 0.3, -1.72)
	await process_frame
	main.try_interact()
	await create_timer(1.0).timeout
	await _cam(Vector3(-1.15, 0.75, -1.05), 20.0, 28.0, 4.4)
	await _shot("%s_4_vine.png" % prefix)

	# 5 金属人再踩板 → 门翻下、被藤扣住
	main.set_active(3, true)
	main.chars[3].position = Vector3(-4.3, 0.3, -1.95)
	await create_timer(1.2).timeout
	await _cam(Vector3(-0.75, 0.55, -0.85), 65.0, 34.0, 5.6)
	await _shot("%s_5_propped.png" % prefix)

	# 6 提示面板（H 打开 → 再看一条）
	main.toggle_tips()
	main.toggle_tips()
	await process_frame
	await _shot("%s_6_tips.png" % prefix)

	quit(0)
