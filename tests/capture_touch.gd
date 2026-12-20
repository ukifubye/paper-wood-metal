extends SceneTree
## 触屏 UI 截图：godot --path . --resolution 1000x460 --script res://tests/capture_touch.gd -- <outdir>
## 出：touch_1_chars.png（左上角色块）touch_2_act.png（互动键亮）touch_3_portrait.png（竖屏遮罩）

const MainScript = preload("res://src/main.gd")
const InputState = preload("res://src/input_state.gd")

var outdir := "res://screenshots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		outdir = args[0]
	_run()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _save(tag: String) -> void:
	var img: Image = root.get_texture().get_image()
	var p: String = outdir.path_join(tag)
	print("SAVE ", p, " err=", img.save_png(p))

func _run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	var main = MainScript.new()
	root.add_child(main)
	await _frames(10)
	main._touch.enable(true)
	await _frames(6)
	# 1) 第一关开局：左上三角色块 + 右下两键（互动键灰）
	await _frames(20)
	_save("touch_1_start.png")
	# 2) 摇杆推一下 + 互动键亮：纸人走到门缝前 →「互动 钻门缝」
	main._touch._on_stick(Vector2(0.9, -0.4))
	await _frames(10)
	main._touch._on_stick(Vector2.ZERO)
	main.chars[1].position = Vector3(main.GAP_ANCHOR.x - 0.25, 0.30, main.GAP_ANCHOR.y)
	main.chars[1].velocity = Vector3.ZERO
	await _frames(8)
	_save("touch_2_act.png")
	# 3) 第二关：木人在盆栽旁 →「互动 让藤长出来」
	main.goto_level(2)
	await _frames(12)
	main._touch._on_chip(2)
	await _frames(4)
	main.chars[2].position = Vector3(main.L2_POT_POS.x - 0.35, 0.0, main.L2_POT_POS.z)
	main.chars[2].velocity = Vector3.ZERO
	await _frames(8)
	_save("touch_3_desk_act.png")
	# 4) 竖屏遮罩
	DisplayServer.window_set_size(Vector2i(460, 900))
	await _frames(20)
	_save("touch_4_portrait.png")
	quit(0)
