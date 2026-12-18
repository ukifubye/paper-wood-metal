extends SceneTree
## 相机状态截图（非无头）：俯仰低/高、拉近、平移
##   godot --path . --resolution 1280x720 --script res://tests/capture_cam_states.gd -- /abs/prefix

const MainScript = preload("res://src/main.gd")

func _initialize() -> void:
	_run()

func _shot(main, prefix: String, tag: String) -> void:
	for j in 8:
		await process_frame
	var img := root.get_texture().get_image()
	var out := "%s_%s.png" % [prefix, tag]
	img.save_png(out)
	print("SAVE ", out)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix: String = String(args[0]) if args.size() > 0 else "res://screenshots/cam"
	var main = MainScript.new()
	root.add_child(main)
	for i in 10:
		await process_frame
	var rig = main.cam_rig
	# 1) 低俯仰（接近平视）
	rig.pitch_desired = 22.0
	await _shot(main, prefix, "pitch22")
	# 2) 高俯仰（接近正俯视）
	rig.pitch_desired = 75.0
	await _shot(main, prefix, "pitch75")
	# 3) 拉近
	rig.pitch_desired = 38.0
	rig.dist_desired = 9.0
	await _shot(main, prefix, "zoom_in")
	# 4) 平移看出口
	rig.dist_desired = 16.5
	rig.target_desired = Vector3(3.6, 0.9, 1.4)
	await _shot(main, prefix, "pan_exit")
	quit(0)
