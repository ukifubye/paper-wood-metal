extends SceneTree
## 程序化动效预览帧（非无头）：
##   godot --path . --resolution 640x640 --script res://tests/capture_anim.gd -- /abs/outdir
## 输出 outdir/k{1,2,3}_{00..19}.png —— 三只各自的「走路」一个循环（不含输入，直接调 _animate）

const MainScript = preload("res://src/main.gd")

func _initialize() -> void:
	_run()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var outdir: String = String(args[0]) if args.size() > 0 else "res://screenshots/anim"
	var main = MainScript.new()
	root.add_child(main)
	for i in 10:
		await process_frame
	var cam: Camera3D = main.get_node("CamRig/Cam")
	for k in [1, 2, 3]:
		main.set_active(k)
		var ch = main.chars[k]
		ch.reset_anim()
		ch.position = Vector3(3.0, 0.0, 4.0)
		ch.velocity = Vector3.ZERO
		var h: float = float(main.CHAR_DEFS[k]["height"])
		cam.look_at_from_position(ch.position + Vector3(0.0, h * 0.80, 2.2), ch.position + Vector3(0.0, h * 0.5, 0.0), Vector3.UP)
		# 先让物理跑几帧落地（is_on_floor 才是 true）
		for i in 12:
			await process_frame
		print("k", k, " on_floor=", ch.is_on_floor())
		ch.set_physics_process(false)
		ch.reset_anim()
		for i in 20:
			ch._animate(0.06, Vector3(0, 0, 1))
			await process_frame
			await process_frame
			if i == 0 or i == 5:
				print("  frame", i, " pitch=%.3f roll=%.3f bob=%.3f" % [ch.model.rotation.x, ch.model.rotation.z, ch.model.position.y])
			var img := root.get_texture().get_image()
			img.save_png("%s/k%d_%02d.png" % [outdir, k, i])
		print("captured k", k)
	quit(0)
