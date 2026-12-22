extends SceneTree
## 第三关（男孩的房间：鱼缸 · 窗）逻辑测试（无头）
##   godot --headless --path . --script res://tests/test_l3.gd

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

func _wait_idle(main, max_frames: int = 900) -> void:
	var n := 0
	while main.busy and n < max_frames:
		await process_frame
		n += 1

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _phys(n: int) -> void:
	for i in n:
		await physics_frame

func _key(code: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)

func _max_y_during_jump(c) -> float:
	_key(KEY_SPACE, true)
	var best: float = c.position.y
	for i in 26:
		await physics_frame
		best = maxf(best, c.position.y)
	_key(KEY_SPACE, false)
	await _phys(4)
	return best

func _run() -> void:
	await process_frame
	var main = MainScript.new()
	root.add_child(main)
	await _frames(3)

	# ---------- 0 进入第三关 ----------
	main.goto_level(3)
	await _frames(4)
	_ok(main.level == 3, "进入第三关（屋里）")
	_ok(main.chars.size() == 3 and main.active_kind == 1, "三只都在、当前纸人")
	_ok(main.pump_on and main.board_dock == "mid" and main.screen_state == "on" and not main.window_open, "初始：水泵在转 / 板在缸中 / 纱窗吸着 / 窗关着")
	for nm in ["Floor3", "Chair3Seat", "CabDockA3", "CabDockB3", "WindowSill3", "WinSash3A", "Screen3", "FloatBoard3", "Pump3", "Awning3", "TankSurface3", "Door3", "StepStool3", "BookStack3"]:
		if main._lvl.get_node_or_null(nm) == null:
			_ok(false, "缺节点 %s" % nm)
	_ok(main._lvl.get_node_or_null("CabDockA3") != null and main._lvl.get_node_or_null("FloatBoard3") != null and main._lvl.get_node_or_null("Screen3") != null, "鱼缸柜 / 泡沫板 / 纱窗 已建好")
	_ok(main._lvl.get_node_or_null("Awning3") != null and main._lvl.get_node_or_null("TankLight3") != null and main._lvl.get_node_or_null("MoonLight3") != null, "雨棚 / 鱼缸灯 / 月光 已建好")
	_ok(absf(main.chars[1].position.y + 1.0) < 0.06 and main.chars[1].position.z > 7.0, "三只出生在椅子上 (y=%.2f)" % main.chars[1].position.y)
	_ok(main._sun.light_energy < 0.3 and main._env.ambient_light_energy < 0.25, "夜里：主光与环境都压暗了 (sun=%.2f amb=%.2f)" % [main._sun.light_energy, main._env.ambient_light_energy])
	_ok(main._l3_room_light != null and main._l3_room_light.light_energy > 1.5, "鱼缸灯亮着（屋里唯一亮源，energy=%.1f）" % main._l3_room_light.light_energy)
	_ok(main._l3_moon_light.light_energy < 1.0, "窗外月光被纱窗滤着（%.2f，塌了会变亮）" % main._l3_moon_light.light_energy)
	_ok(main.cam_rig.pitch_desired > 34.0 and main.cam_rig.pitch_desired < 46.0 and main.cam_rig.dist_desired > 24.0, "第三关默认机位 (pitch=%.0f dist=%.1f)" % [main.cam_rig.pitch_desired, main.cam_rig.dist_desired])
	_ok(main._tip_layers()[0].find("雨棚") >= 0 and main._tip_layers()[1].find("鱼缸") >= 0, "提示第 1/2 层说到雨棚与鱼缸")
	_ok(main._tip_layers()[2].find("磁") >= 0, "提示第 3 层说金属人会被磁铁吸住")

	# ---------- 1 台阶高度（每级都跳得上去：≤ 0.9）----------
	var g1: float = MainScript.L3_STOOL_POS.y - MainScript.L3_FLOOR_Y
	var g2: float = MainScript.L3_STOOL_POS.y - MainScript.L3_BOOKS_POS.y
	var g3: float = MainScript.L3_BOOKS_POS.y - MainScript.L3_CAB_TOP
	var g4: float = MainScript.L3_CAB_TOP - MainScript.L3_SILL_Y
	_ok(g1 <= 0.9 and g2 <= 0.9 and g3 <= 0.9, "上柜三级台阶：地板→凳 %.2f / 凳→书 %.2f / 书→柜 %.2f（都 ≤0.9）" % [g1, g2, g3])
	_ok(absf(g4) <= 0.9, "B 码头→窗台 %.2f（跳得上去）" % absf(g4))
	_ok(MainScript.L3_CAB_TOP > MainScript.L3_WATER_Y, "水面比台面低 %.2f" % (MainScript.L3_CAB_TOP - MainScript.L3_WATER_Y))

	# ---------- 2 试门 ----------
	var paper = main.chars[1]
	var wood = main.chars[2]
	var metal = main.chars[3]
	main.set_active(1, true)
	paper.position = Vector3(-9.0, MainScript.L3_FLOOR_Y + 0.05, 3.2)
	await _phys(6)
	_ok(main._l3_action_key(paper) == "door", "站在房门旁 → 互动键是「推门」（%s）" % main._l3_action_key(paper))
	main.try_interact()
	await _frames(2)
	_ok(main.last_toast.find("把手太高") >= 0 and not main.busy, "试门 → 提示把手太高、门底塞死「%s」" % main.last_toast)

	# ---------- 3 纸人一沾水就湿 → 回码头 ----------
	paper.position = Vector3(9.8, -1.25, 2.9)
	await _frames(6)
	await _wait_idle(main)
	_ok(paper.position.y > -1.0 and main._in_zone_xy(paper.position, MainScript.L3_A_DOCK, 1.6), "纸人落水 → 被送回池边码头 (y=%.2f z=%.2f)" % [paper.position.y, paper.position.z])
	_ok(main.last_toast.find("沾水") >= 0, "反馈：纸人一沾水就软了「%s」" % main.last_toast)

	# ---------- 4 木人浮 / 金属人沉 ----------
	main.set_active(2, true)
	wood.position = Vector3(9.7, -1.35, 2.6)
	await _frames(45)
	_ok(wood.in_water and absf(wood.position.y - (MainScript.L3_WATER_Y - 0.42)) < 0.08, "木人下水 → 浮在水面 (y=%.2f，水面 %.2f)" % [wood.position.y, MainScript.L3_WATER_Y])
	_ok(wood.position.y > -1.6, "木人没有沉底")
	main.set_active(3, true)
	metal.position = Vector3(9.9, -1.35, 2.6)
	await _frames(50)
	_ok(metal.in_water and metal.position.y < -1.6, "金属人下水 → 沉到底 (y=%.2f)" % metal.position.y)

	# ---------- 5 泵开着：木人推不动板、够不着泵开关 ----------
	main.set_active(2, true)
	wood.position = Vector3(9.8, MainScript.L3_WATER_Y - 0.42, 3.0)
	await _frames(6)
	_ok(main._l3_action_key(wood) != "pump", "木人浮在水面够不着缸底的泵（当前互动=%s）" % main._l3_action_key(wood))
	main.try_interact()
	await _frames(3)
	_ok(main.pump_on and main.board_dock == "mid" and main.last_toast.find("水流") >= 0, "泵还在转 → 板推不动「%s」" % main.last_toast)

	# ---------- 6 金属人在缸底关泵 ----------
	main.set_active(3, true)
	metal.position = Vector3(10.15, -1.68, 2.05)
	await _frames(8)
	_ok(main._l3_action_key(metal) == "pump", "金属人在缸底滤筒旁 → 互动是「按水泵开关」（%s）" % main._l3_action_key(metal))
	_ok(main.context_action() == "按水泵开关", "触屏互动按钮文案「%s」" % main.context_action())
	main.try_interact()
	await _frames(3)
	_ok(not main.pump_on, "按 F → 水泵关了")
	_ok(main._bubbles != null and not main._bubbles.emitting, "气泡停了")
	await _wait_idle(main)

	# ---------- 7 木人把板推到自己这头的码头 ----------
	main.set_active(2, true)
	wood.position = Vector3(9.8, MainScript.L3_WATER_Y - 0.42, 3.0)
	await _frames(6)
	_ok(main._l3_action_key(wood) == "board", "木人在水里靠着板 → 互动是「推板」（%s）" % main._l3_action_key(wood))
	main.try_interact()
	await _frames(4)
	_ok(main.busy, "推板动作开始")
	await _wait_idle(main)
	_ok(main.board_dock == "A" and absf(main._board.position.z - MainScript.L3_BOARD_Z_A) < 0.05, "板靠到 A 码头 (dock=%s z=%.2f)" % [main.board_dock, main._board.position.z])

	# ---------- 8 纸人踩上板（不湿）、纸人推不动板 ----------
	main.set_active(1, true)
	paper.position = Vector3(9.8, MainScript.L3_WATER_Y + 0.01, MainScript.L3_BOARD_Z_A)
	await _frames(12)
	_ok(main._paper_on_board(), "纸人站在泡沫板上（_paper_on_board=true）")
	_ok(paper.position.y > MainScript.L3_WATER_Y - 0.3 and paper.position.z > 1.7, "纸人没被水打湿、还站在板边 (y=%.2f)" % paper.position.y)
	_ok(main.last_toast.find("沾水") < 0, "纸人踩板没有触发「沾水」")
	main.try_interact()
	await _frames(3)
	_ok(main.last_toast.find("推不动") >= 0 and main.board_dock == "A", "纸人按 F：推不动「%s」" % main.last_toast)
	# 木人站上去会沉（只提示，不阻断）
	_ok(not main.pump_on, "（前置）泵仍关着")

	# ---------- 9 木人摆渡纸人过缸 ----------
	main.set_active(2, true)
	wood.position = Vector3(9.8, MainScript.L3_WATER_Y - 0.42, 2.6)
	await _frames(6)
	_ok(main._l3_action_key(wood) == "board", "木人在水里靠着板（板上有纸人）→ 互动仍是「推板」（%s）" % main._l3_action_key(wood))
	_ok(main.context_action() == "推板过缸", "触屏互动按钮文案「%s」" % main.context_action())
	var pz0: float = paper.position.z
	main.try_interact()
	await _frames(4)
	_ok(main.busy and paper.frozen, "摆渡开始：纸人被一起带着走")
	await _wait_idle(main)
	_ok(main.board_dock == "B" and absf(main._board.position.z - MainScript.L3_BOARD_Z_B) < 0.06, "板到 B 码头 (z=%.2f)" % main._board.position.z)
	_ok(absf(paper.position.z - (pz0 + (MainScript.L3_BOARD_Z_B - MainScript.L3_BOARD_Z_A))) < 0.12, "纸人跟着板到了对岸 (z=%.2f)" % paper.position.z)
	_ok(not paper.frozen and paper.position.y > MainScript.L3_WATER_Y - 0.3, "摆渡结束纸人还站在板上（没落水）")

	# ---------- 10 三只从缸里出来（跳）----------
	paper.position = MainScript.L3_B_DOCK
	await _frames(4)
	_ok(paper.position.y > -1.0, "纸人踩上 B 码头")
	wood.position = Vector3(9.8, MainScript.L3_WATER_Y - 0.42, 4.3)
	await _frames(8)
	main.set_active(2, true)
	var wy: float = await _max_y_during_jump(wood)
	_ok(wy > -1.05, "木人从水面跳得出缸 (最高 y=%.2f)" % wy)
	metal.position = Vector3(9.8, -1.25, 4.5)
	await _frames(10)
	main.set_active(3, true)
	var my: float = await _max_y_during_jump(metal)
	_ok(my > -0.95, "金属人从缸内台阶跳得出缸 (最高 y=%.2f)" % my)

	# ---------- 11 金属人被磁吸纱窗吸住 ----------
	metal.position = Vector3(10.75, MainScript.L3_SILL_Y, 4.9)
	await _frames(6)
	await _wait_idle(main)
	_ok(main.screen_state == "attached", "金属人走上窗台靠近纱窗 → 被吸住 (screen_state=%s)" % main.screen_state)
	_ok(Vector2(metal.position.x, metal.position.z).distance_to(Vector2(MainScript.L3_METAL_STUCK.x, MainScript.L3_METAL_STUCK.z)) < 0.2, "金属人贴在纱窗上 (%.2f,%.2f)" % [metal.position.x, metal.position.z])
	_ok(main.last_toast.find("吸住") >= 0, "反馈：「%s」" % main.last_toast)
	_ok(metal.frozen, "被吸住时动不了")

	# ---------- 12 纸人拉不动 / 木人拉下来 ----------
	main.set_active(1, true)
	paper.position = Vector3(10.4, MainScript.L3_SILL_Y, 4.9)
	await _frames(8)
	_ok(main._l3_action_key(paper) == "screen_pull", "纸人在旁边 → 互动是「拉金属人一把」（%s）" % main._l3_action_key(paper))
	main.try_interact()
	await _frames(3)
	_ok(main.last_toast.find("力气太小") >= 0 and main.screen_state == "attached" and not main.busy, "纸人按 F：力气太小「%s」" % main.last_toast)
	main.set_active(2, true)
	wood.position = Vector3(10.35, MainScript.L3_SILL_Y, 4.9)
	await _frames(8)
	_ok(main._l3_action_key(wood) == "screen_pull", "木人在旁边 → 互动是「拉金属人一把」（%s）" % main._l3_action_key(wood))
	var moon0: float = main._l3_moon_light.light_energy
	main.try_interact()
	await _frames(4)
	_ok(main.busy, "拉的动作开始")
	await _wait_idle(main)
	_ok(main.screen_state == "fallen", "纱窗整片塌了 (screen_state=%s)" % main.screen_state)
	_ok(main._screen.rotation_degrees.z > 60.0, "纱窗倒下来 (rotZ=%.0f°)" % main._screen.rotation_degrees.z)
	_ok(not metal.frozen and metal.position.y > -0.4, "金属人脱身、落在窗台上 (y=%.2f)" % metal.position.y)
	_ok(main._l3_moon_light.light_energy > moon0 + 1.0, "月光变亮 (%.2f → %.2f)" % [moon0, main._l3_moon_light.light_energy])

	# ---------- 13 推窗：只有金属人推得动 ----------
	main.set_active(1, true)
	paper.position = Vector3(10.6, MainScript.L3_SILL_Y, 4.9)
	await _frames(6)
	_ok(main._l3_action_key(paper) == "window", "纱窗塌了之后 → 互动是「推窗」（%s）" % main._l3_action_key(paper))
	main.try_interact()
	await _frames(3)
	_ok(main.last_toast.find("窗轨") >= 0 and not main.window_open, "纸人推不动：「%s」" % main.last_toast)
	main.set_active(3, true)
	metal.position = Vector3(10.74, MainScript.L3_SILL_Y, 4.9)
	await _frames(6)
	_ok(main.context_action() == "推窗", "金属人的互动按钮是「%s」" % main.context_action())
	main.try_interact()
	await _frames(4)
	_ok(main.busy, "推窗开始")
	await _wait_idle(main)
	_ok(main.window_open and absf(main._win_sash.position.z - MainScript.L3_WIN_SASH_OPEN_Z) < 0.05, "窗扇滑开了 (z=%.2f)" % main._win_sash.position.z)

	# ---------- 14 三只翻出去落到雨棚 → 过关 ----------
	for k in [1, 2, 3]:
		main.chars[k].position = Vector3(12.7, MainScript.L3_AWNING_Y, 5.05)
		main.chars[k].velocity = Vector3.ZERO
	await _frames(6)
	_ok(main.won, "三只都落在雨棚的橙垫上 → 通关")
	_ok(main._win_title.text == "逃出房间！", "通关标题「%s」" % main._win_title.text)
	_ok(main._win_sub.text.find("待续") >= 0, "通关副标题「%s」" % main._win_sub.text)

	# ---------- 15 掉出雨棚 → 回椅子（兜底）----------
	main.won = false
	main.chars[1].position = Vector3(12.7, -4.2, 5.05)
	await _frames(4)
	_ok(main.chars[1].position.z > 6.0 and main.chars[1].position.y > -1.2, "掉出场景 → 回到椅子上 (%.1f, %.1f)" % [main.chars[1].position.z, main.chars[1].position.y])

	# ---------- 16 重开本关 / 存档读档 ----------
	main.goto_level(3)
	await _frames(4)
	_ok(main.pump_on and main.board_dock == "mid" and main.screen_state == "on" and not main.window_open and not main.won, "重进第三关：状态全复位")
	main.pump_on = false
	main.board_dock = "B"
	if main._board != null:
		main._board.position.z = MainScript.L3_BOARD_Z_B
	main.screen_state = "fallen"
	main.window_open = true
	if main._win_sash != null:
		main._win_sash.position.z = MainScript.L3_WIN_SASH_OPEN_Z
	_ok(main.save_game(), "存档写到 user://save.json")
	main.goto_level(1)
	await _frames(3)
	_ok(main.load_game(), "读档回来")
	await _frames(3)
	_ok(main.level == 3 and not main.pump_on and main.board_dock == "B" and main.screen_state == "fallen" and main.window_open, "读档后：关着泵 / 板在 B / 纱窗塌了 / 窗开着")
	_ok(main._win_sash != null and main._win_sash.position.z > MainScript.L3_WIN_SASH_Z + 0.5, "读档后窗扇也在开的位置 (z=%.2f)" % main._win_sash.position.z)
	_ok(main._l3_moon_light != null and main._l3_moon_light.light_energy > 1.5, "读档后月光是亮的")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.SAVE_PATH))

	# ---------- 17 字形 ----------
	var probe: String = String(main._win_title.text) + String(main._win_sub.text)
	for s in main._tip_layers():
		probe += String(s)
	probe += "逃出房间鱼缸窗台纱窗磁条泡沫板摆渡码头水泵滤筒沾水软了窗轨涩推得动塞死把手拧不动"
	var bad := {}
	for i in probe.length():
		var ch: int = probe.unicode_at(i)
		if ch > 0x7F and ch != 0x3000 and not main._font.has_char(ch):
			bad[probe.substr(i, 1)] = true
	_ok(bad.size() == 0, "第三关文案的字形都在字体里：%s" % str(bad.keys()))
	print("Total: %d, Failures: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
