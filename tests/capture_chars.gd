extends SceneTree
## 主角近景截图（非无头）：
##   godot --path . --resolution 900x900 --script res://tests/capture_chars.gd -- /abs/prefix
## 输出 <prefix>_1.png / _2.png / _3.png

const MainScript = preload("res://src/main.gd")

func _initialize() -> void:
	_run()

func _run() -> void:
	var main = MainScript.new()
	root.add_child(main)
	for i in 10:
		await process_frame
	var args := OS.get_cmdline_user_args()
	var prefix: String = String(args[0]) if args.size() > 0 else "res://screenshots/char"
	var cam: Camera3D = main.get_node("CamRig/Cam")
	for k in [1, 2, 3]:
		var ch = main.chars[k]
		var cpos: Vector3 = ch.position
		var h: float = float(main.CHAR_DEFS[k]["height"])
		# 从 +Z 侧（镜头同侧）看角色正面
		cam.look_at_from_position(cpos + Vector3(0.0, h * 0.75, 2.0), cpos + Vector3(0.0, h * 0.5, 0.0), Vector3.UP)
		for i in 10:
			await process_frame
		var img := root.get_texture().get_image()
		var out := "%s_%d.png" % [prefix, k]
		img.save_png(out)
		print("SAVE ", out, " ", img.get_size())
	quit(0)
