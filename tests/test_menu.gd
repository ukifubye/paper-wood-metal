extends SceneTree
## 菜单 / 存档 / 全屏 / 提示面板排版 / 汉字字形 测试（无头）
##   godot --headless --path . --script res://tests/test_menu.gd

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

	# ---------- 菜单内容 ----------
	var panel: Panel = main._pause_panel
	var names: Array = []
	for ch in panel.get_children():
		if ch is Button:
			names.append(String((ch as Button).text))
	print("  菜单按钮: ", names)
	_ok(names.has("继续游戏") and names.has("保存游戏") and names.has("载入游戏") and names.has("重开本关") and names.has("退出游戏") and names.has("静音：关"), "菜单里有：继续/保存/载入/重开本关/退出/静音")
	_ok(panel.get_node_or_null("") == null and main._pause_fs_btn != null and (main._pause_fs_btn as CheckButton).text == "全屏显示", "设置里有「全屏显示」勾选项（CheckButton）")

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
	var fs0: bool = main._pause_fs_btn.button_pressed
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

	print("Total: %d, Failures: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
