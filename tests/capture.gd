extends SceneTree
## M0 截图探针（非无头运行）：
##   godot --path . --resolution 1280x720 --script res://tests/capture.gd -- /abs/out.png [slip|win]

const MainScript = preload("res://src/main.gd")

func _initialize() -> void:
	_run()

func _run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	var main = MainScript.new()
	root.add_child(main)
	for i in 12:
		await process_frame
	var args := OS.get_cmdline_user_args()
	var out: String = "res://screenshots/m0.png"
	if args.size() > 0:
		out = String(args[0])
	if args.size() > 1 and String(args[1]) == "slip":
		main.set_active(1)
		main.chars[1].position = Vector3(-1.35, 0.3, 1.05)
		await process_frame
		main.try_interact()
		for i in 120:
			await process_frame
		main.set_active(2)
	elif args.size() > 1 and String(args[1]) == "win":
		main.chars[1].position = Vector3(4.4, 0.0, 1.4)
		main.chars[2].position = Vector3(5.0, 0.0, 1.4)
		main.chars[3].position = Vector3(5.6, 0.0, 1.4)
		for i in 12:
			await process_frame
	for i in 6:
		await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(out)
	print("SAVE ", out, " err=", err, " size=", img.get_size())
	quit(0)
