extends SceneTree
## 纸人「趴下钻门缝」动作序列截图（做验收/GIF）
##   godot --path . --resolution 1280x720 --script res://tests/capture_crawl.gd -- /abs/prefix

const MainScript = preload("res://src/main.gd")

func _initialize() -> void:
	_run()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix: String = String(args[0]) if args.size() > 0 else "res://screenshots/crawl"
	var main = MainScript.new()
	root.add_child(main)
	for i in 10:
		await process_frame
	# 镜头拉到门缝附近（近景看得清动作）
	main.cam_rig.dist_desired = 8.0
	main.cam_rig.target_desired = Vector3(-0.9, 0.7, -0.5)
	main.cam_rig.pitch_desired = 30.0
	main.set_active(1, true)
	main.chars[1].position = Vector3(-1.35, 0.3, -0.5)
	for i in 60:
		await process_frame
	var t0: float = 0.0
	var idx := 0
	main.try_interact()
	await process_frame
	# 在时间点截图
	var marks := [0.30, 0.55, 0.85, 1.15, 1.45, 1.9, 2.3]
	for m in marks:
		while t0 < m:
			await process_frame
			t0 += 1.0 / 60.0
		root.get_texture().get_image().save_png("%s_%d.png" % [prefix, idx])
		print("SAVE ", idx)
		idx += 1
	quit(0)
