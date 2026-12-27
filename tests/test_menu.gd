extends SceneTree
## 菜单 / 存档 / 全屏 / 提示面板排版 / 汉字字形 测试（无头）
##   godot --headless --path . --script res://tests/test_menu.gd

const MainScript = preload("res://src/main.gd")
const SwitchBtn = preload("res://src/switch_btn.gd")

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

func _collect_texts(node: Node, out: Array) -> void:
	if node is Label:
		out.append(String((node as Label).text))
	elif node is Button:
		var b := node as Button
		out.append(String(b.text))
		if b.get("label") != null:
			out.append(String(b.get("label")))
	for ch in node.get_children():
		_collect_texts(ch, out)

func _run() -> void:
	await process_frame
	var main = MainScript.new()
	root.add_child(main)
	await _frames(8)

	# ---------- 菜单内容与顺序 ----------
	var panel: Panel = main._pause_panel
	var names: Array = []
	for ch in panel.get_children():
		if ch is Button:
			names.append(String((ch as Button).text))
	print("  菜单按钮: ", names)
	_ok(names == ["继续游戏", "重开本关", "保存游戏", "载入游戏", "设置", "回到标题", "退出游戏"], "菜单按钮与顺序：继续游戏 → 重开本关 → 保存游戏 → 载入游戏 → 设置 → 回到标题 → 退出游戏（%s）" % str(names))
	_ok(names.size() > 0 and names[names.size() - 1] == "退出游戏", "「退出游戏」在菜单最底下")
	# 「设置」子面板：静音 / 全屏显示 / 操作设置 / 返回
	var snames: Array = []
	for ch in main._settings_panel.get_children():
		if ch is SwitchBtn:
			snames.append(String(ch.label))
		elif ch is Button:
			snames.append(String((ch as Button).text))
	print("  设置里的条目: ", snames)
	_ok(snames == ["静音", "全屏显示", "操作设置", "返回"], "「设置」= 静音开关 + 全屏开关 + 操作设置 + 返回（%s）" % str(snames))
	_ok(names.has("设置") and not names.has("静音：关") and not names.has("操作设置"), "静音/全屏/操作设置都不再平铺在菜单里，只剩一个「设置」")
	main.toggle_pause()
	await _frames(2)
	main._open_settings()
	await _frames(2)
	_ok(main.settings_open and main._settings_panel.visible and not main._pause_panel.visible, "点「设置」→ 设置面板打开、菜单面板暂时收起")
	main._close_settings()
	await _frames(2)
	_ok(not main.settings_open and main._pause_panel.visible and not main._settings_panel.visible, "点「返回」→ 回到菜单")
	# Esc 在设置面板里先退设置、再退菜单
	var escs := InputEventKey.new()
	escs.keycode = KEY_ESCAPE
	escs.physical_keycode = KEY_ESCAPE
	escs.pressed = true
	main._open_settings()
	await _frames(1)
	main._unhandled_input(escs)
	await _frames(2)
	_ok(not main.settings_open and main.pause_open and main._pause_panel.visible, "Esc：先关「设置」回到菜单（不直接关菜单）")
	main.toggle_pause()
	await _frames(2)
	_ok(not main.pause_open and not main._settings_panel.visible, "再关菜单 → 设置面板也一起收掉")

	# Esc 打开 / 关闭菜单（键盘玩家）
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames(4)
	_ok(main.pause_open, "桌面按 Esc → 打开菜单")
	main.toggle_pause()
	await _frames(3)
	_ok(not main.pause_open, "再按一次 / 继续游戏 → 关上")

	# ---------- 存档：第一关 ----------
	main.goto_level(1)
	await _frames(8)
	main.latch_open = true
	main.vine_grown = true
	main.gate_open = true
	main.gate_propped = true
	main.chars[1].position = Vector3(-0.3, 0.0, 0.4)
	main.chars[2].position = Vector3(-0.2, 0.0, -0.6)
	main.chars[3].position = Vector3(0.2, 0.0, 0.9)
	main.set_active(3, true)
	var ok1: bool = main.save_game()
	_ok(ok1 and main.has_save(), "保存游戏 → 写出 user://save.json")
	main.goto_level(1)
	await _frames(6)
	_ok(not main.latch_open and not main.gate_open and not main.gate_propped and not main.vine_grown, "重开第一关 → 机关全复原（对照组）")
	var ok2: bool = main.load_game()
	await _frames(6)
	_ok(ok2, "载入游戏 → 返回 true")
	_ok(main.latch_open and main.vine_grown and main.gate_propped and main.gate_open, "第一关：插销/藤/撑门/开门 状态全恢复")
	_ok(main._latch != null and not main._latch.visible and main._latch_fallen != null and main._latch_fallen.visible, "第一关：插销落地（外观）恢复")
	_ok(main._vine_root != null and main._vine_root.visible and is_equal_approx(main._vine_root.scale.x, 1.0), "第一关：藤长好（外观）恢复")
	_ok(main._hinge != null and absf(rad_to_deg(main._hinge.rotation.z) - main.GATE_OPEN_DEG) < 1.0, "第一关：门板翻到 -95°（外观）恢复（%.1f°）" % rad_to_deg(main._hinge.rotation.z))
	_ok(main.chars[1].position.distance_to(Vector3(-0.3, 0.0, 0.4)) < 0.05 and main.chars[3].position.distance_to(Vector3(0.2, 0.0, 0.9)) < 0.05, "第一关：三只的位置恢复")
	_ok(main.active_kind == 3, "当前角色也恢复（金属人）")

	# ---------- 存档：第二关 ----------
	main.goto_level(2)
	await _frames(10)
	main._open_drawer()
	await _frames(30)
	main.battery_in = true
	main._grow_desk_vine()
	main._set_plugged(false)
	await _frames(30)
	main.chars[2].position = Vector3(3.2, 0.0, 0.5)
	main.save_game()
	main.goto_level(2)
	await _frames(10)
	_ok(not main.drawer_open and main.plugged and not main.desk_vine and not main.battery_in, "重开第二关 → 复原（对照组）")
	main.load_game()
	await _frames(10)
	_ok(main.drawer_open and absf(main._drawer.position.z - 0.75) < 0.05, "第二关：抽屉拉开（z=0.75）恢复")
	_ok(main._drawer_tray != null and main._drawer_tray.visible, "第二关：抽屉托盘可见")
	_ok(main.battery_in and main._battery != null and not main._battery.visible, "第二关：电池已装进电池盒")
	_ok(not main.plugged and main._lamp_light != null and main._lamp_light.light_energy < 0.01, "第二关：插头拔掉、台灯灭")
	_ok(main.desk_vine and main._desk_vine != null and main._desk_vine.visible and is_equal_approx(main._desk_vine.scale.x, 1.0), "第二关：藤翻过桌沿（可见、scale=1）")
	_ok(main.chars[2].position.distance_to(Vector3(3.2, 0.0, 0.5)) < 0.05, "第二关：木人位置恢复")

	# 没存档时载入：不崩、给提示
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.SAVE_PATH))
	await _frames(2)
	_ok(not main.has_save(), "删掉存档 → has_save() false")
	_ok(not main.load_game(), "没存档时 load_game() 返回 false（不崩）")

	# ---------- 全屏勾选（无头环境只验不崩 + 是布尔）----------
	main.toggle_pause()
	await _frames(3)
	var fs0: bool = main._pause_fs_btn.on
	_ok(fs0 == main.is_fullscreen(), "打开菜单时「全屏显示」勾选状态与当前一致（%s）" % str(fs0))
	main._menu_fullscreen(true)
	await _frames(2)
	main._menu_fullscreen(false)
	await _frames(2)
	_ok(true, "切换全屏开/关不报错")
	main.toggle_pause()

	# ---------- 提示面板排版：四层全展开不溢出黑框 ----------
	for lv in [1, 2]:
		main.goto_level(lv)
		await _frames(8)
		main.toggle_tips()
		main.tips_unlocked = 4
		main._refresh_tips()
		await _frames(3)
		var text_bottom: float = main._tip_text.position.y + main._tip_text.size.y
		var btn: Button = main._tip_more
		var btn_bottom: float = btn.position.y + btn.size.y
		var psize: Vector2 = main._tip_panel.size
		print("  第%d关 提示：文本高 %.0f / 面板高 %.0f / 按钮底 %.0f" % [lv, main._tip_text.size.y, psize.y, btn_bottom])
		_ok(text_bottom <= psize.y - 40.0, "第%d关：四层全展开 → 文本不溢出黑框（文本底 %.0f ≤ 面板高-40 %.0f）" % [lv, text_bottom, psize.y - 40.0])
		_ok(btn_bottom <= psize.y - 4.0, "第%d关：「再看一条/收起」按钮在框内（底 %.0f ≤ %.0f）" % [lv, btn_bottom, psize.y - 4.0])
		main._close_tips()
		main.goto_level(lv)
		await _frames(6)

	# ---------- 汉字字形：界面上所有字都必须在嵌入字体里（不然就是豆腐块）----------
	main.goto_level(1)
	await _frames(6)
	main.toggle_pause()
	await _frames(3)
	var texts: Array = []
	_collect_texts(main, texts)
	main.toggle_pause()
	main.toggle_tips()
	main.tips_unlocked = 4
	main._refresh_tips()
	await _frames(2)
	_collect_texts(main, texts)
	if main._touch != null:
		main._touch.enable(true)
		await _frames(4)
		_collect_texts(main._touch, texts)
		main._touch.enable(false)
	var bad := {}
	for s in texts:
		for i in s.length():
			var c: int = s.unicode_at(i)
			if c > 0x7F and not main._font.has_char(c):
				bad[s.substr(i, 1)] = true
	print("  待检文本 %d 条；缺字 %d 个 %s" % [texts.size(), bad.size(), str(bad.keys())])
	_ok(bad.size() == 0, "界面上的汉字都在嵌入字体里（无豆腐块）：%s" % str(bad.keys()))

	# ---------- 左上角色栏：当前角色 / 键帽 / 天性 / 提示条 ----------
	main.goto_level(1)
	await _frames(6)
	_ok(main._role_bar != null and main._role_bar.visible, "桌面模式：左上角角色栏显示（触屏模式下隐藏）")
	main.set_active(1, true)
	await _frames(2)
	_ok(main._role_bar.active == 1, "set_active(1) → 角色栏「当前」跟着到纸人卡")
	var got := []
	main._role_bar.picked.connect(func(k): got.append(k))
	main._role_bar.picked.emit(3)
	await _frames(3)
	_ok(got == [3] and main.active_kind == 3 and main._role_bar.active == 3, "点第 3 张卡 = 按 3（切到金属人）")
	main.set_active(2, true)
	await _frames(2)
	_ok(main._role_bar.active == 2 and main.active_kind == 2, "按 2 → 切到木人，角色栏同步")
	main.toggle_pause()
	await _frames(2)
	var rb_bad := {}
	var probe: String = "当前" + main._role_bar.hint
	for k in main._role_bar.NAMES:
		probe += String(main._role_bar.NAMES[k]) + String(main._role_bar.TRAITS[k])
	for i in probe.length():
		var c: int = probe.unicode_at(i)
		if c > 0x7F and not main._font.has_char(c):
			rb_bad[probe.substr(i, 1)] = true
	main.toggle_pause()
	_ok(rb_bad.size() == 0, "角色栏自绘文字（纸人/木人/金属人/当前/天性/提示条）字形都在字体里：%s" % str(rb_bad.keys()))
	main.set_touch_mode(true)
	await _frames(3)
	_ok(not main._role_bar.visible, "触屏模式 → 桌面角色栏隐藏（改用触屏左上角色块）")
	main.set_touch_mode(false)
	await _frames(3)
	_ok(main._role_bar.visible, "回到键鼠模式 → 角色栏又显示")

	# ---------- 提示牌（toast）：够大够醒目、留在画面里直到下一个动作 ----------
	main.goto_level(1)
	await _frames(6)
	main._toast("这是一条比较长的测试提示：看看它会不会超出屏幕、字号够不够大、能不能看清。")
	await _frames(2)
	_ok(main._toast_show and main._toast_lbl.visible and main._toast_bg.visible, "提示牌出现（底牌 + 文字都可见）")
	var tfs: int = main._toast_lbl.get_theme_font_size("font_size")
	_ok(tfs >= 26, "键鼠提示牌字号 ≥ 26（现在 %d）" % tfs)
	for i in 6:
		main._toast_tick(0.5)
	_ok(main._toast_show and main._toast_fade <= 0.0, "没做动作 → 过了 3 秒提示还在（不会被时间赶走）")
	var vpz: Vector2 = main.get_viewport().get_visible_rect().size
	var tr := Rect2(main._toast_bg.position, main._toast_bg.size)
	_ok(tr.position.x >= 0.0 and tr.end.x <= vpz.x and tr.end.y <= vpz.y, "提示牌整块在屏幕内（%s）" % str(tr))
	_ok(main._toast_lbl.size.y <= main._toast_bg.size.y + 2.0, "文字高度不超出底牌（文字 %.0f ≤ 牌 %.0f）" % [main._toast_lbl.size.y, main._toast_bg.size.y])
	var wv := InputEventKey.new()
	wv.keycode = KEY_W
	wv.pressed = true
	main._input(wv)
	_ok(main._toast_fade > 0.0, "按一下 W（下一个动作）→ 提示开始淡出")
	for i in 4:
		main._toast_tick(0.15)
	_ok(not main._toast_show and not main._toast_lbl.visible and not main._toast_bg.visible, "淡出完 → 提示牌收起")
	main._toast("再测一条")
	await _frames(2)
	main._toast_tick(0.4)
	main.InputState.poke()
	main._toast_tick(0.05)
	_ok(main._toast_fade > 0.0, "触屏点了按钮（互动/跳/切人）→ 也算下一个动作，提示开始淡出")
	for i in 4:
		main._toast_tick(0.15)
	main._toast("第三条")
	await _frames(2)
	main._toast_tick(0.4)
	main._toast_prev_move = true
	main._toast_tick(0.1)
	_ok(main._toast_fade <= 0.0, "一直按住摇杆/方向不放 → 不算新动作，提示不走")
	# 相机操作（Q/E/Z/X/C/V）不算「下一个动作」：转镜头时提示不该消失
	main._toast("第四条")
	await _frames(2)
	main._toast_tick(0.4)
	var qv := InputEventKey.new()
	qv.keycode = KEY_E
	qv.pressed = true
	main._input(qv)
	_ok(main._toast_fade <= 0.0, "按 E（转镜头）不算下一个动作 → 提示继续留着")
	for i in 120:
		main._toast_tick(0.5)
	_ok(main._toast_show and main._toast_fade <= 0.0, "不做动作 → 干等 60 秒提示也还在（没有时间上限）")
	var wv2 := InputEventKey.new()
	wv2.keycode = KEY_W
	wv2.pressed = true
	main._input(wv2)
	_ok(main._toast_fade > 0.0, "之后一有动作就淡出")
	for i in 4:
		main._toast_tick(0.15)
	_ok(not main._toast_show, "淡出完收起")
	main._toast_tick(0.4)

	# ---------- 菜单 / 设置：触屏字号放大 ----------
	main.set_touch_mode(true)
	await _frames(4)
	var p2: Panel = main._pause_panel
	var fbtn = main._pause_fs_btn
	var tfsz: int = int(fbtn.fsize)
	_ok(tfsz >= 34, "触屏「设置」：全屏显示开关字号 ≥ 34（现在 %d；按 844 宽的手机折算约 %d px）" % [tfsz, int(round(float(tfsz) * 844.0 / 1280.0))])
	_ok(int(main._pause_mute_btn.fsize) >= 34, "触屏「设置」：静音开关字号也 ≥ 34（%d）" % int(main._pause_mute_btn.fsize))
	_ok(p2.size.y <= 720.0 and main._settings_panel.size.y <= 720.0, "触屏菜单 / 设置面板都不超出 720 高（菜单 %.0f / 设置 %.0f）" % [p2.size.y, main._settings_panel.size.y])
	_ok(fbtn.position.x >= 0.0 and fbtn.position.x + fbtn.size.x <= main._settings_panel.size.x, "全屏显示那一行在设置面板宽度内")
	var has_keys_btn := false
	for ch in main._settings_panel.get_children():
		if ch is Button and not (ch is SwitchBtn) and String((ch as Button).text) == "操作设置":
			has_keys_btn = true
	_ok(not has_keys_btn, "触屏「设置」里没有「操作设置」（触屏没有键盘）")
	main._toast("触屏字号")
	await _frames(2)
	_ok(main._toast_lbl.get_theme_font_size("font_size") == 30, "触屏提示牌字号 30（%d）" % main._toast_lbl.get_theme_font_size("font_size"))
	main.set_touch_mode(false)
	await _frames(4)
	_ok(int(main._pause_fs_btn.fsize) >= 22, "键鼠菜单：「全屏显示」字号 ≥ 22（%d）" % int(main._pause_fs_btn.fsize))
	# 触屏开关的轨道/滑块尺寸（手机缩放后也要看清）
	main.set_touch_mode(true)
	await _frames(4)
	_ok(main._pause_fs_btn.track_w >= 90.0 and main._pause_fs_btn.track_h >= 48.0, "触屏开关：轨道 %.0f×%.0f、滑块直径 %.0f（画布像素，手机上×0.66 后仍有 %.0f×%.0f）" % [main._pause_fs_btn.track_w, main._pause_fs_btn.track_h, main._pause_fs_btn.track_h - 10.0, main._pause_fs_btn.track_w * 0.66, main._pause_fs_btn.track_h * 0.66])
	_ok(main._pause_fs_btn.size.x >= main._pause_fs_btn.track_w + 40.0, "开关占满整行宽度（轨道和文字不重叠）")
	# 点一下开关 → 状态翻转并回调
	var sw_before: bool = main._pause_fs_btn.on
	main._pause_fs_btn._pressed()
	await _frames(2)
	_ok(main._pause_fs_btn.on != sw_before, "点开关 → 开/关翻转")
	main._pause_fs_btn.set_on_no_signal(sw_before)
	main.set_touch_mode(false)
	await _frames(4)

	print("Total: %d, Failures: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
