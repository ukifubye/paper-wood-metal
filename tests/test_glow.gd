extends SceneTree
## 「靠近可互动物体 → 轮廓高亮 + 互动键发光」测试（无头）
##   godot --headless --path . --script res://tests/test_glow.gd
## 覆盖：interact_key 与 context_action 一致 / 三关每个 key 的描边目标 /
##       靠近亮、离开灭、忙时灭 / 键帽条互动键发光 / 触屏互动按钮发光脉动

const MainScript = preload("res://src/main.gd")

var checks := 0
var failures := 0

func _ok(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS  " + msg)
	else:
		failures += 1
		print("FAIL  " + msg)

func _initialize() -> void:
	_run()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _wait_idle(main, max_frames: int = 900) -> void:
	var n := 0
	while main.busy and n < max_frames:
		await process_frame
		n += 1

func _overlay_count(arr: Array) -> int:
	var c := 0
	for mi in arr:
		if is_instance_valid(mi) and (mi as MeshInstance3D).material_overlay != null:
			c += 1
	return c

func _run() -> void:
	await process_frame
	var main = MainScript.new()
	root.add_child(main)
	await _frames(3)

	# ================= 第一关 =================
	main.goto_level(1)
	await _frames(4)
	_ok(main.interact_key() == "" and main.context_action() == "", "第一关开局：没有可互动的（key='' / context=''）")
	_ok(main._hl_key == "" and main._hl_meshes.is_empty() and main._hl_mat == null, "开局：没有轮廓高亮")
	_ok(main._key_hints.hot_on == false, "键帽条：开场互动键没点亮")
	_ok(main._key_hints.tokens.size() > 0, "键帽条 tokens 非空")
	var hot_tok := 0
	for tk in main._key_hints.tokens:
		if String(tk.get("hot_id", "")) == "interact":
			hot_tok += 1
	_ok(hot_tok == 1, "键帽条里有且只有一块键帽标记为互动键（hot_id=interact）")
	_ok(main._hl_targets("crawl")[0] == main._hinge, "第一关 crawl → 描边目标是门板（GateHinge）")
	_ok(main._hl_targets("latch")[0] == main._latch, "第一关 latch → 描边目标是插销")
	_ok(main._hl_targets("vine")[0] != null, "第一关 vine → 描边目标是土堆（Soil）")

	# 纸人走到门缝前
	var paper = main.chars[1]
	paper.position = Vector3(-1.35, 0.32, -0.5)
	await _frames(4)
	_ok(main.interact_key() == "crawl" and main.context_action() == "钻门缝", "纸人站到门缝前：key=crawl / context=钻门缝（%s）" % main.context_action())
	_ok(main._hl_key == "crawl" and main._hl_mat != null, "轮廓高亮跟上：_hl_key=crawl、材质已建")
	_ok(main._hl_meshes.size() > 0 and _overlay_count(main._hl_meshes) == main._hl_meshes.size(), "门板下的实体网格都挂上了轮廓材质（%d 个）" % main._hl_meshes.size())
	var all_same := true
	for mi in main._hl_meshes:
		if (mi as MeshInstance3D).material_overlay != main._hl_mat:
			all_same = false
	_ok(all_same, "每个网格用的都是同一个高亮材质")
	_ok(main._key_hints.hot_on == true, "键帽条：互动键点亮（hot_on）")
	_ok(main._hl_grow("crawl") > 0.0 and main._hl_grow("take") > 0.0 and main._hl_grow("window") > 0.0, "轮廓外扩量都是正数")

	# 离开 → 灭
	paper.position = Vector3(-3.0, 0.32, 0.0)
	await _frames(4)
	_ok(main.interact_key() == "" and main._hl_key == "" and main._hl_meshes.is_empty(), "离开门缝 → 高亮摘掉")
	_ok(_overlay_count(main._hl_meshes) == 0, "摘掉后没有残留 material_overlay")
	_ok(main._key_hints.hot_on == false, "键帽条：互动键熄灭")

	# 换人 / 换目标：纸人箱外插销（先让 gate 打开太麻烦，直接手动放到箱外）
	paper.position = Vector3(-0.46, 0.32, -0.80)
	await _frames(4)
	_ok(main.interact_key() == "latch" and main._hl_key == "latch", "箱外插销旁：key=latch（%s）" % main.interact_key())
	_ok(main._hl_meshes.size() > 0 and main._hl_meshes[0] == main._latch.get_child(0), "插销的网格被描边")
	# 忙的时候（动作中）不亮
	main.try_interact()
	await _frames(2)
	_ok(main.busy and main.interact_key() == "" and main.context_action() == "", "动作进行中（busy）：不算可互动")
	_ok(main._hl_key == "" and main._hl_meshes.is_empty(), "动作进行中：高亮灭")
	await _wait_idle(main)
	await _frames(3)

	# ================= 第二关 =================
	main.goto_level(2)
	await _frames(4)
	_ok(main._hl_key == "" and main._hl_meshes.is_empty(), "切关后高亮清零")
	_ok(main._hl_targets("drawer")[0] == main._drawer, "第二关 drawer → 抽屉")
	_ok(main._hl_targets("take")[0] == main._battery, "第二关 take → 电池")
	_ok(main._hl_targets("plug")[0] == main._plug, "第二关 plug → 插头")
	_ok(main._hl_targets("vine")[0] == main._desk_vine, "第二关 vine → 桌上的藤")
	_ok(main._hl_targets("gap").size() == 2 and main._hl_targets("gap")[0] != null, "第二关 gap → 断口两头")
	_ok(main._hl_targets("pot").size() >= 1 and main._hl_targets("pot")[0] != null, "第二关 pot → 盆栽")
	# 纸人放到抽屉前（桌面 −0.45 左右）
	paper = main.chars[1]
	paper.position = Vector3(-3.6, 0.03, 0.9)
	await _frames(4)
	_ok(main.interact_key() != "" and main._hl_key == main.interact_key(), "第二关：靠近某个机关 → 高亮跟着 key（key=%s）" % main.interact_key())
	_ok(main._hl_meshes.size() > 0, "第二关：有网格被描边（%d 个）" % main._hl_meshes.size())
	# 金属人站到断口
	main.set_active(3, true)
	main.chars[3].position = Vector3(-0.67, 0.03, -1.04)
	await _frames(4)
	_ok(main.interact_key() == "gap" and main._hl_key == "gap", "金属人站在断口：key=gap（%s）" % main.interact_key())

	# ================= 第三关 =================
	main.goto_level(3)
	await _frames(4)
	_ok(main._hl_targets("door")[0] != null and main._hl_targets("door")[0] == main._lvl.get_node_or_null("Door3"), "第三关 door → 房门")
	_ok(main._hl_targets("pump")[0] == main._pump, "第三关 pump → 水泵滤筒")
	_ok(main._hl_targets("board")[0] == main._board, "第三关 board → 泡沫板")
	_ok(main._hl_targets("screen_pull")[0] == main._screen, "第三关 screen_pull → 纱窗")
	_ok(main._hl_targets("window")[0] == main._win_sash, "第三关 window → 可滑开的窗扇")
	# 金属人缸底滤筒旁 → pump
	main.set_active(3, true)
	main.chars[3].position = Vector3(main.L3_PUMP_POS.x, -1.70, main.L3_PUMP_POS.z + 0.30)
	await _frames(14)
	_ok(main.interact_key() == "pump" and main._hl_key == "pump" and main._hl_meshes.size() > 0, "金属人在缸底滤筒旁 → 高亮滤筒（key=%s，%d 网格）" % [main.interact_key(), main._hl_meshes.size()])
	# 木人水里靠板 → board
	main.set_active(2, true)
	main.chars[2].position = Vector3(9.7, -1.47, 3.9)
	await _frames(40)
	_ok(main.interact_key() == "board" and main._hl_key == "board" and main._hl_meshes.size() > 0, "木人在水里靠着板 → 高亮泡沫板（key=%s，%d 网格）" % [main.interact_key(), main._hl_meshes.size()])
	# 窗开着之后没有 window 互动 → 灭
	main.window_open = true
	main.screen_state = "fallen"
	main.chars[2].position = Vector3(10.6, -0.2, 4.9)
	await _frames(6)
	_ok(main.interact_key() == "" and main._hl_key == "", "窗已经开了 → 不再高亮")
	main.window_open = false

	# 通关 / 暂停时不亮
	main.won = true
	await _frames(3)
	_ok(main._hl_key == "" and main._key_hints.hot_on == false, "通关后：高亮与键帽发光都关掉")
	main.won = false
	await _frames(3)

	# ================= 触屏：互动按钮发光 =================
	main._touch.enable(true)
	await _frames(4)
	_ok(main.touch_mode and main._touch != null and main._touch.visible, "切到触屏模式")
	var th = main._touch
	_ok(th._st_act_glow != null and th._st_act_glow.shadow_size > 0, "触屏：互动按钮有发光样式（shadow_size=%d）" % th._st_act_glow.shadow_size)
	# 触屏模式里 3D 轮廓让位给按钮发光
	_ok(main._hl_key == "", "触屏模式：3D 轮廓关闭（改由互动按钮发光提示）")
	# 没得互动 → 灰
	main.set_active(1, true)
	main.chars[1].position = Vector3(12.9, -0.55, 5.2)
	await _frames(6)
	_ok(main.context_action() == "" and th._act_btn.disabled and th._act_btn.get_theme_stylebox("normal") == th._st_off, "触屏：没有互动 → 按钮灰（disabled、灰样式）")
	# 金属人在缸底滤筒旁 → 按钮亮起 + 发光样式
	main.set_active(3, true)
	main.chars[3].position = Vector3(main.L3_PUMP_POS.x, -1.70, main.L3_PUMP_POS.z + 0.30)
	await _frames(14)
	_ok(main.context_action() == "按水泵开关" and not th._act_btn.disabled, "触屏：靠近滤筒 → 按钮可用（%s）" % main.context_action())
	_ok(th._act_btn.get_theme_stylebox("normal") == th._st_act_glow, "触屏：可用时用发光样式（_st_act_glow）")
	_ok(th._act_btn.text == "互动", "触屏：按钮文字仍是「互动」（不剧透动作）")
	# 脉动：shadow_size 会随时间变
	var ss := []
	for i in 12:
		await _frames(3)
		ss.append(th._st_act_glow.shadow_size)
	var mn: int = ss.min()
	var mx: int = ss.max()
	_ok(mx > mn, "触屏：发光在呼吸（shadow_size %d..%d）" % [mn, mx])
	_ok(th._st_act_glow.shadow_color.a > 0.2, "触屏：光晕有透明度")
	# 离开 → 回到灰
	main.chars[3].position = Vector3(12.9, -0.55, 5.2)
	await _frames(6)
	_ok(th._act_btn.disabled and th._act_btn.get_theme_stylebox("normal") == th._st_off, "触屏：离开滤筒 → 按钮回灰")
	main._touch.enable(false)
	await _frames(4)

	# ================= 文案与 key 一致 =================
	main.goto_level(1)
	await _frames(4)
	_ok(main.interact_key() == "" and main.context_action() == "", "第一关重置后仍无互动")
	_ok(main._hl_targets("") == [] and main._hl_targets("nope") == [], "未知 key 不返回目标")
	print("Total: %d, Failures: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
