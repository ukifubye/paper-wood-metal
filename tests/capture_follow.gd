extends SceneTree
## 镜头模式截图：跟随镜头（纸人 / 金属人）+ 全局镜头拉到最近
##   godot --path . --resolution 1280x720 --script res://tests/capture_follow.gd -- /abs/prefix

const MainScript = preload("res://src/main.gd")

func _initialize() -> void:
	_run()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix: String = String(args[0]) if args.size() > 0 else "res://screenshots/cam2"
	var main = MainScript.new()
	root.add_child(main)
	for i in 10:
		await process_frame
	main.cam_rig.toggle_mode()
	for i in 100:
		await process_frame
	root.get_texture().get_image().save_png("%s_follow_paper.png" % prefix)
	print("SAVE follow_paper")
	main.set_active(3)
	for i in 100:
		await process_frame
	root.get_texture().get_image().save_png("%s_follow_metal.png" % prefix)
	print("SAVE follow_metal")
	main.cam_rig.toggle_mode()
	main.cam_rig.dist_desired = 3.0
	for i in 100:
		await process_frame
	root.get_texture().get_image().save_png("%s_global_close.png" % prefix)
	print("SAVE global_close")
	quit(0)
