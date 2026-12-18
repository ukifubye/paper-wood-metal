extends SceneTree
## 排查环境后处理哪一项把画面弄过曝：逐项关掉截图对比
const MainScript = preload("res://src/main.gd")

func _initialize() -> void:
	_run()

func _cap(tag: String) -> void:
	for i in 5:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png("/tmp/env_%s.png" % tag)
	print("SAVE ", tag)

func _run() -> void:
	var main = MainScript.new()
	root.add_child(main)
	for i in 6:
		await process_frame
	var we: WorldEnvironment = null
	for ch in main.get_children():
		if ch is WorldEnvironment:
			we = ch
	var e: Environment = we.environment
	await _cap("0_current")
	e.glow_enabled = false
	await _cap("1_noglow")
	e.adjustment_enabled = false
	await _cap("2_noadj")
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	await _cap("3_linear")
	e.glow_enabled = true
	await _cap("4_glow_on_linear")
	quit(0)
