extends SceneTree
## 四个机位截图（非无头）：
##   godot --path . --resolution 1280x720 --script res://tests/capture_views.gd -- /abs/prefix
## 输出 <prefix>_0.png / _90.png / _180.png / _-90.png

const MainScript = preload("res://src/main.gd")

func _initialize() -> void:
	_run()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix: String = String(args[0]) if args.size() > 0 else "res://screenshots/view"
	var main = MainScript.new()
	root.add_child(main)
	for i in 10:
		await process_frame
	for yaw_deg in [0.0, 90.0, 180.0, -90.0]:
		main.cam_rig.yaw = yaw_deg
		main.cam_rig.yaw_desired = yaw_deg
		main.cam_rig.apply()
		for j in 6:
			await process_frame
		var img := root.get_texture().get_image()
		var out := "%s_%d.png" % [prefix, int(yaw_deg)]
		img.save_png(out)
		print("SAVE ", out)
	quit(0)
