extends SceneTree
## 标题页（landing）+ 选择关卡进度 测试
##   godot --headless --path . --script res://tests/test_title.gd
## 平时 headless 跑测试不显示标题页（_ready 里 DisplayServer != "headless" 才 _show_title），
## 这里手动调 _show_title() 来测。

const MainScript = preload("res://src/main.gd")
const SwitchBtn2 = preload("res://src/switch_btn.gd")

var checks := 0
var failures := 0
var main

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

func _phys(n: int) -> void:
	for i in n:
		await physics_frame

func _key(kc: int, pressed: bool = true) -> void:
	var e := InputEventKey.new()
	e.keycode = kc
	e.pressed = pressed
	Input.parse_input_event(e)

func _clear_progress() -> void:
	var p: String = ProjectSettings.globalize_path(MainScript.PROGRESS_PATH)
	if FileAccess.file_exists(MainScript.PROGRESS_PATH):
		DirAccess.remove_absolute(p)

func _run() -> void:
	await process_frame
	_clear_progress()
	main = MainScript.new()
	root.add_child(main)
	await _frames(10)

	# ---------- 1 headless 默认不进标题页（老测试都假设 _ready 后就在第一关）----------
	_ok(not main.title_open, "headless 跑测试时不显示标题页（直接在第一关）")
	_ok(main._hud_layer != null and main._hud_layer.visible, "HUD 默认可见")
	_ok(main._title_layer != null and not main._title_layer.visible, "标题层默认隐藏")
	_ok(main.unlocked_level == 1, "第一次玩：只解锁到第 1 关（unlocked=%d）" % main.unlocked_level)

	# ---------- 2 显示标题页：HUD 全藏、镜头锁定、角色都不受控 ----------
	main._show_title()
	await _frames(8)
	_ok(main.title_open and main._title_layer.visible, "标题页打开")
	_ok(not main._hud_layer.visible, "标题页：HUD 层隐藏")
	_ok(main._touch != null and not main._touch.visible, "标题页：触屏 HUD 隐藏")
	_ok(not main._win_layer.visible and not main._pause_layer.visible, "标题页：过关层 / 菜单层隐藏")
	_ok(main.cam_rig.locked, "标题页：镜头输入锁住（自己摇）")
	var any_active := false
	for k in main.chars:
		if main.chars[k].active:
			any_active = true
	_ok(not any_active, "标题页：三只都不受控")

	# 标题文案
	_ok(String(main._title_big.text) == "玩具人出逃记", "大标题：%s" % main._title_big.text)
	_ok(String(main._title_en.text) == "TOYS RUN", "英文名：%s" % main._title_en.text)
	_ok(String(main._title_btn_start.text) == "开始游戏" and String(main._title_btn_levels.text) == "选择关卡", "两个按钮：开始游戏 / 选择关卡")
	_ok(main._title_btn_start.visible and main._title_btn_levels.visible, "两个按钮可见")
	_ok(main._title_big.get_theme_font_size("font_size") >= 60, "大标题字号够大（%d）" % main._title_big.get_theme_font_size("font_size"))
	# ---- 手绘化主标题：6 个逐字 Label（猫啃波波黑）+ Baloo 2 ExtraBold 英文字体 ----
	_ok(main._title_chars.size() == 6 and String(main._title_chars[0].text) == "玩" and String(main._title_chars[5].text) == "记", "主标题拆成 6 个逐字 Label（手绘化排版）")
	_ok(not main._title_big.visible, "单条 _title_big 只当模板、不显示")
	var any_rot := false
	for tl in main._title_chars:
		if absf(float((tl as Label).rotation_degrees)) > 1.0:
			any_rot = true
	_ok(any_rot, "每个字都有旋转（手绘感）")
	_ok(main._font_title != main._font and main._font_title.has_char("玩".unicode_at(0)), "主标题用专用字体 Title.ttf（含「玩」）")
	_ok(main._font_title_en != main._font and main._font_title_en.has_char(84), "英文副标题用 Baloo 2 ExtraBold（TitleLatin.ttf）")
	var t0: Label = main._title_chars[0]
	var t1: Label = main._title_chars[1]
	_ok(t1.position.x - t0.position.x < t0.size.x, "逐字字距收紧（%.1f < %.1f）" % [t1.position.x - t0.position.x, t0.size.x])
	# 标题字体 6 个字都在（不会豆腐块）
	var bad_t := {}
	for i in main.TITLE_CN.length():
		var ch: int = main.TITLE_CN.unicode_at(i)
		if not main._font_title.has_char(ch):
			bad_t[main.TITLE_CN.substr(i, 1)] = true
	_ok(bad_t.size() == 0, "主标题 6 个字都在 Title.ttf 里：%s" % str(bad_t.keys()))

	# 镜头在标题页自己摇
	var y0: float = float(main.cam_rig.yaw_desired)
	await _frames(30)
	var y1: float = float(main.cam_rig.yaw_desired)
	_ok(absf(wrapf(y1 - y0, -180.0, 180.0)) > 0.3, "标题页镜头自己在摇（yaw %.2f → %.2f）" % [y0, y1])

	# Esc / 游戏键在标题页无效
	_key(KEY_ESCAPE)
	await _frames(4)
	_ok(not main.pause_open, "标题页按 Esc 不弹菜单")
	_key(KEY_1)
	_key(KEY_F)
	await _frames(4)
	_ok(main.level == 1 and main.title_open, "标题页游戏键无效（还在第 1 关的标题页）")

	# ---------- 3 标题页 → 开始游戏（空格）= 进第 1 关 ----------
	_key(KEY_SPACE)
	await _frames(6)
	_ok(not main.title_open and not main._title_layer.visible, "按空格 = 开始游戏 → 标题页关掉")
	_ok(main.level == 1 and main._lvl != null, "开始游戏 → 进第 1 关")
	_ok(main._hud_layer.visible and main._touch.visible, "进关后 HUD / 触屏 HUD 回来")
	_ok(not main.cam_rig.locked, "进关后镜头解锁")
	_ok(main.chars[main.active_kind].active, "进关后当前角色受控")

	# ---------- 4 选择关卡：没通关时只能选第 1 关 ----------
	main._show_title()
	await _frames(6)
	main._open_level_select()
	await _frames(4)
	_ok(main.title_ls_open and main._title_ls_panel.visible, "点「选择关卡」→ 面板打开")
	var b0: Button = main._title_ls_btns[0]
	var b1: Button = main._title_ls_btns[1]
	var b2: Button = main._title_ls_btns[2]
	_ok(not b0.disabled, "第 1 关可选")
	_ok(b1.disabled and b2.disabled, "第 2 / 3 关还没解锁 → 不可选")
	_ok(String(b1.text).find("未解锁") >= 0 and String(b2.text).find("未解锁") >= 0, "锁住的关卡写着「未解锁」：%s / %s" % [b1.text, b2.text])
	_ok(String(b0.text) == "第一关 · 玩具箱" and String(b1.text).find("第二关 · 书桌") >= 0 and String(b2.text).find("第三关 · 房间") >= 0, "三关名字：%s · %s · %s" % [b0.text, b1.text, b2.text])
	main._title_pick_level(3)
	await _frames(6)
	_ok(main.title_open and main.level == 1, "点未解锁的第 3 关没反应（还在标题页第 1 关场景）")
	# 点锁住的按钮本身也进不去
	b2.emit_signal("pressed")
	await _frames(4)
	_ok(main.title_open, "锁住的按钮发 pressed 也进不去")
	# Esc 收起选择关卡
	_key(KEY_ESCAPE)
	await _frames(4)
	_ok(not main.title_ls_open and not main._title_ls_panel.visible and main.title_open, "Esc → 收起选择关卡面板，还在标题页")
	# 第 1 关能选
	main._title_pick_level(1)
	await _frames(8)
	_ok(not main.title_open and main.level == 1, "选第 1 关 → 进第 1 关")

	# ---------- 5 通关第 1 关 → 解锁第 2 关（写进 progress.json）----------
	main.goto_level(1)
	await _frames(6)
	main.won = false
	for k in [1, 2, 3]:
		main.chars[k].position = Vector3((MainScript.EXIT_MIN.x + MainScript.EXIT_MAX.x) * 0.5, main.chars[k].position.y, (MainScript.EXIT_MIN.y + MainScript.EXIT_MAX.y) * 0.5)
	main._check_win()
	await _frames(6)
	_ok(main.won, "第 1 关三只都到出口 → 过关")
	_ok(main.unlocked_level == 2, "通关第 1 关 → 解锁到第 2 关（unlocked=%d）" % main.unlocked_level)
	_ok(FileAccess.file_exists(MainScript.PROGRESS_PATH), "进度写进了 progress.json")
	var f := FileAccess.open(MainScript.PROGRESS_PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	_ok(typeof(d) == TYPE_DICTIONARY and int(d.get("unlocked", 0)) == 2, "progress.json 里 unlocked=2")

	# ---------- 6 下次进游戏：「开始游戏」直接从第 2 关开始 ----------
	main.goto_level(1)
	await _frames(4)
	main.unlocked_level = 1
	main._load_progress()
	await _frames(2)
	_ok(main.unlocked_level == 2, "重新读进度 → 还是第 2 关解锁")
	main._show_title()
	await _frames(6)
	main._open_level_select()
	await _frames(4)
	_ok(not b0.disabled and not b1.disabled and b2.disabled, "选择关卡：1、2 可选，3 还锁着")
	main._close_level_select()
	main._title_start()
	await _frames(8)
	_ok(not main.title_open and main.level == 2 and main._lvl != null, "「开始游戏」→ 直接从第 2 关开始（level=%d）" % main.level)
	# 选择关卡里直接点第 1 关也能回去
	main._show_title()
	await _frames(6)
	main._open_level_select()
	await _frames(2)
	main._title_pick_level(1)
	await _frames(8)
	_ok(not main.title_open and main.level == 1, "已解锁时可以回头选第 1 关")

	# ---------- 7 通关第 2 关 → 解锁第 3 关；第 3 关通关后停在 3 ----------
	main.unlocked_level = 2
	main.goto_level(2)
	await _frames(6)
	main.won = false
	for k in [1, 2, 3]:
		main.chars[k].position = Vector3((MainScript.L2_EXIT_MIN.x + MainScript.L2_EXIT_MAX.x) * 0.5, -1.0, (MainScript.L2_EXIT_MIN.y + MainScript.L2_EXIT_MAX.y) * 0.5)
	main._check_win()
	await _frames(6)
	_ok(main.won and main.unlocked_level == 3, "通关第 2 关 → 解锁第 3 关（unlocked=%d）" % main.unlocked_level)
	main._mark_cleared(3)
	_ok(main.unlocked_level == 3, "通关第 3 关后解锁进度停在 3")

	# ---------- 8 菜单 →「回到标题」----------
	main.goto_level(1)
	await _frames(6)
	main.toggle_pause()
	await _frames(4)
	var pnames: Array = []
	for ch in main._pause_panel.get_children():
		if ch is Button and not (ch is SwitchBtn2):
			pnames.append(String((ch as Button).text))
	_ok(pnames.has("回到标题") and pnames[pnames.size() - 1] == "退出游戏", "菜单里有「回到标题」，且「退出游戏」仍在最底（%s）" % str(pnames))
	main._menu_go_title()
	await _frames(6)
	_ok(main.title_open and main.level == 1 and not main.pause_open, "菜单「回到标题」→ 回到标题页（场景回第 1 关）")
	_ok(not main._pause_layer.visible and main._title_layer.visible, "回到标题后：菜单层藏起来、标题层亮出来")
	# 从标题页再进去 → 这次 unlocked=3 → 直接第 3 关
	main._title_start()
	await _frames(8)
	_ok(not main.title_open and main.level == 3, "解锁到 3 之后「开始游戏」→ 直接进第 3 关（level=%d）" % main.level)

	# ---------- 9 标题页字形 ----------
	var probe: String = String(main._title_big.text) + String(main._title_en.text) + String(main._title_btn_start.text) + String(main._title_btn_levels.text) + String(main._title_hint.text) + String(main._title_ver.text) + String(main._title_ls_head.text) + String(main._title_ls_note.text) + String(main._title_ls_back.text) + "未解锁"
	for s in main.TITLE_LEVELS:
		probe += String(s)
	var bad := {}
	for i in probe.length():
		var ch: int = probe.unicode_at(i)
		if ch > 0x7F and ch != 0x3000 and not main._font.has_char(ch):
			bad[probe.substr(i, 1)] = true
	_ok(bad.size() == 0, "标题页文案的字形都在字体里：%s" % str(bad.keys()))

	# ---------- 10 清掉进度文件 ----------
	_clear_progress()
	main.unlocked_level = 3
	main._load_progress()
	_ok(main.unlocked_level == 1, "删掉 progress.json → 回到只解锁第 1 关")

	print("Total: %d, Failures: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
