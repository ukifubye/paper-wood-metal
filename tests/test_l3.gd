extends SceneTree
## 第三关（男孩的房间：鱼缸 · 窗）逻辑测试（无头）
##   godot --headless --path . --script res://tests/test_l3.gd

const MainScript = preload("res://src/main.gd")
const InputState = preload("res://src/input_state.gd")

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

## 让某只朝 dir 方向跳一下、记录「第一次落地时比起跳高多少」
func _hop(main, kind: int, from: Vector3, dir: Vector2, pre_frames: int = 3) -> float:
	main.set_active(kind, true)
	var c = main.chars[kind]
	c.frozen = false
	c.position = from
	c.velocity = Vector3.ZERO
	await _phys(10)
	var y0: float = c.position.y
	InputState.move = dir
	await _phys(pre_frames)
	_key(KEY_SPACE, true)
	await _phys(2)
	_key(KEY_SPACE, false)
	var air := false
	for i in 120:
		await physics_frame
		if not c.is_on_floor() and not c.in_water:
			air = true
		elif air:
			break
	InputState.move = Vector2.ZERO
	await _phys(8)
	return c.position.y - y0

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
	_ok(main.pump_on and main.board_dock == "B" and main.screen_state == "on" and not main.window_open, "初始：水泵在转 / 板漂在 B 那头 / 纱窗吸着 / 窗关着")
	for nm in ["Floor3", "Chair3Seat", "CabDockA3", "CabDockB3", "WindowSill3", "WinSash3A", "Screen3", "FloatBoard3", "Pump3", "Awning3", "TankSurface3", "Door3", "StepStool3", "BookStack3", "PushBlock30", "PushBlock31", "PushBlock32", "SillBox3", "TankStep3A", "TankStep3B", "CabBackFill3"]:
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

	# ---------- 1 台阶高度：每级 0.30（窗台那半级 0.35），金属人也得跳得上去 ----------
	var h0: float = float(MainScript.L3_BLOCK_H[0])
	var h1: float = float(MainScript.L3_BLOCK_H[1]) - float(MainScript.L3_BLOCK_H[0])
	var h2: float = float(MainScript.L3_BLOCK_H[2]) - float(MainScript.L3_BLOCK_H[1])
	var hr: float = MainScript.L3_BOOKS_POS.y - (MainScript.L3_FLOOR_Y + float(MainScript.L3_BLOCK_H[2]))
	var hs: float = MainScript.L3_STOOL_POS.y - MainScript.L3_BOOKS_POS.y
	var hc: float = MainScript.L3_CAB_TOP - MainScript.L3_STOOL_POS.y
	var hb: float = MainScript.L3_SILLBOX_TOP - MainScript.L3_CAB_TOP
	var hl: float = MainScript.L3_SILL_Y - MainScript.L3_SILLBOX_TOP
	_ok(h0 <= 0.301 and h1 <= 0.301 and h2 <= 0.301, "三级积木台阶：地→低 %.2f / 低→中 %.2f / 中→高 %.2f（都 ≤0.30）" % [h0, h1, h2])
	_ok(hr <= 0.301 and hs <= 0.301 and hc <= 0.301, "积木→绘本 %.2f / 绘本→矮脚凳 %.2f / 矮脚凳→柜台面 %.2f（都 ≤0.30）" % [hr, hs, hc])
	_ok(hb <= 0.351 and hl <= 0.351, "柜台面→窗台小箱子 %.2f / 小箱子→窗台 %.2f（都 ≤0.35）" % [hb, hl])
	_ok(MainScript.L3_CAB_TOP > MainScript.L3_WATER_Y, "水面比台面低 %.2f" % (MainScript.L3_CAB_TOP - MainScript.L3_WATER_Y))
	# 鱼缸够长（跳不过去）、板够小、金属人在缸里有道可走
	var tank_len: float = MainScript.L3_TANK_Z1 - MainScript.L3_TANK_Z0
	_ok(tank_len >= 5.0, "鱼缸总长 %.1f（A 码头边到 B 码头边 %.1f，跳不过去）" % [tank_len, tank_len + 1.2])
	_ok(MainScript.L3_BOARD_HX * 2.0 <= 0.6 and MainScript.L3_BOARD_HZ * 2.0 <= 0.6, "泡沫板 %.2f × %.2f（小板）" % [MainScript.L3_BOARD_HX * 2.0, MainScript.L3_BOARD_HZ * 2.0])
	var lane: float = MainScript.L3_TANK_X1 - (MainScript.L3_BOARD_X + MainScript.L3_BOARD_HX)
	_ok(lane >= 0.89, "板右边给金属人留的泳道 %.2f 宽（≥ 他身宽 0.68 + 余量）" % lane)
	_ok(MainScript.L3_WIN_Z1 - MainScript.L3_WIN_Z0 >= 1.9, "窗洞 %.2f 宽（滑开后还留 ≈%.2f 的开口）" % [MainScript.L3_WIN_Z1 - MainScript.L3_WIN_Z0, MainScript.L3_WIN_Z1 - MainScript.L3_WIN_Z0 - 0.9])
	# 金属人实测：原地跳最高点要 > 最小方块（0.30）
	main.set_active(3, true)
	main.chars[3].position = Vector3(4.0, MainScript.L3_FLOOR_Y + 0.02, 6.0)
	await _phys(8)
	var apex_m: float = await _max_y_during_jump(main.chars[3]) - (MainScript.L3_FLOOR_Y + 0.02)
	_ok(apex_m > float(MainScript.L3_BLOCK_H[0]) + 0.04, "金属人跳跃高度 %.2f > 最小方块 %.2f（留了余量）" % [apex_m, float(MainScript.L3_BLOCK_H[0])])
	_ok(main.chars[3].jump_speed > 3.2 and main.chars[3].jump_speed < main.chars[2].jump_speed, "金属人 jump=%.1f：比原来高（3.2+），仍比木人低（%.1f）" % [main.chars[3].jump_speed, main.chars[2].jump_speed])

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

	# ---------- 2b 可推积木 → 台阶 → 金属人也能上柜台面 ----------
	_ok(main._l3_blocks.size() == 3, "地上有三块可推积木（低/中/高）")
	_ok(not main._l3_stairs_built(), "开局：积木还散在地上 → 台阶没搭好（stairs_built=false）")
	var blk0: Node3D = main._l3_blocks[0]["node"]
	var blk2: Node3D = main._l3_blocks[2]["node"]
	_ok(absf(blk0.position.y - (MainScript.L3_FLOOR_Y + 0.15)) < 0.01 and absf(blk2.position.y - (MainScript.L3_FLOOR_Y + 0.45)) < 0.01, "三块积木高度 0.30 / 0.60 / 0.90（低块中心 %.2f、高块中心 %.2f）" % [blk0.position.y, blk2.position.y])
	var bp: Vector3 = blk0.position
	main.set_active(1, true)
	paper.position = Vector3(bp.x - 0.31 - 0.26 - 0.04, MainScript.L3_FLOOR_Y + 0.02, bp.z)
	paper.velocity = Vector3.ZERO
	await _phys(6)
	InputState.move = Vector2(1, 0)
	await _phys(28)
	InputState.move = Vector2.ZERO
	await _phys(4)
	_ok(blk0.position.distance_to(bp) < 0.01 and main.last_toast == "积木纹丝不动", "纸人推积木：只提示「%s」（不点名金属人）" % main.last_toast)
	main._l3_push_hint_cd = 0.0
	main.set_active(2, true)
	wood.position = Vector3(bp.x - 0.31 - 0.30 - 0.04, MainScript.L3_FLOOR_Y + 0.02, bp.z)
	wood.velocity = Vector3.ZERO
	await _phys(6)
	InputState.move = Vector2(1, 0)
	await _phys(28)
	InputState.move = Vector2.ZERO
	await _phys(4)
	_ok(blk0.position.distance_to(bp) < 0.01 and main.last_toast == "积木纹丝不动", "木人推积木：同样只提示「%s」" % main.last_toast)
	main.set_active(3, true)
	metal.position = Vector3(bp.x - 0.31 - 0.34 - 0.04, MainScript.L3_FLOOR_Y + 0.02, bp.z)
	metal.velocity = Vector3.ZERO
	await _phys(6)
	InputState.move = Vector2(1, 0)
	await _phys(40)
	InputState.move = Vector2.ZERO
	await _phys(4)
	_ok(blk0.position.x > bp.x + 0.4, "金属人推积木：推得动（x %.2f → %.2f）" % [bp.x, blk0.position.x])
	blk0.position = Vector3(8.55, blk0.position.y, MainScript.L3_STAIR_Z)
	metal.position = Vector3(8.55 - 0.31 - 0.34 - 0.02, MainScript.L3_FLOOR_Y + 0.02, MainScript.L3_STAIR_Z)
	metal.velocity = Vector3.ZERO
	await _phys(6)
	InputState.move = Vector2(1, 0)
	await _phys(30)
	InputState.move = Vector2.ZERO
	await _phys(4)
	_ok(blk0.position.x <= 8.97 - 0.31 + 0.02, "积木推到柜子跟前就停住（x=%.2f）" % blk0.position.x)
	for i in 3:
		main._l3_blocks[i]["node"].position = MainScript.L3_BLOCK_SPOT[i]
	await _frames(4)
	_ok(main._l3_stairs_built(), "三块积木排到柜前（由低到高）→ stairs_built=true")
	var zz: float = MainScript.L3_STAIR_Z
	var step_ok := true
	var step_msg := ""
	# 起点要留出余量：金属人半径 0.34 > 半块宽 0.31，站在一块的顶面时中心不能贴着下一级的立面
	for st in [[Vector3(5.62, -2.70, zz), "地→低"], [Vector3(6.15, -2.40, zz), "低→中"], [Vector3(6.80, -2.10, zz), "中→高"], [Vector3(7.42, -1.80, zz), "高→绘本"], [Vector3(8.00, -1.50, zz), "绘本→凳"], [Vector3(8.60, -1.20, zz), "凳→柜"]]:
		var dy: float = await _hop(main, 3, st[0], Vector2(1, 0))
		if dy < 0.25:
			step_ok = false
		step_msg += "%s +%.2f " % [st[1], dy]
	_ok(step_ok, "金属人一路跳上柜台面：%s" % step_msg)
	var dyp: float = await _hop(main, 1, Vector3(5.62, -2.70, zz), Vector2(1, 0))
	_ok(dyp >= 0.25, "纸人也跳得上台阶 (+%.2f)" % dyp)

	# ---------- 2c 不能从薄边沿 / 横跳绕过鱼缸 ----------
	main.goto_level(3)
	await _frames(6)
	paper = main.chars[1]
	wood = main.chars[2]
	metal = main.chars[3]
	main.set_active(1, true)
	paper.position = MainScript.L3_A_DOCK
	await _frames(14)
	_ok(main._paper_dry_pos.distance_to(MainScript.L3_A_DOCK) < 0.25, "纸人站在 A 码头 → 记下起跳点 (%.2f, %.2f)" % [main._paper_dry_pos.x, main._paper_dry_pos.z])
	paper.position = Vector3(9.8, -1.25, 4.0)
	await _frames(24)
	_ok(main._in_zone_xy(paper.position, MainScript.L3_A_DOCK, 1.2), "纸人跳进对岸水面 → 弹回 A 码头起跳点，而不是 B 码头 (z=%.2f)" % paper.position.z)
	_ok(main.last_toast.find("沾水") >= 0, "反馈：「%s」" % main.last_toast)
	await _frames(130)          # 等「刚湿过」的 2 秒冷却过去
	paper.position = Vector3(9.05, -0.90, 2.0)
	await _frames(4)
	_ok(main._l3_ledge_dir(paper.position) > 0.0, "缸前那条薄沿被认成窄边沿（会打滑）")
	await _frames(130)
	_ok(main._in_zone_xy(paper.position, MainScript.L3_A_DOCK, 1.2), "站在薄沿上打滑掉进水里 → 回到 A 码头 (%.2f, %.2f)" % [paper.position.x, paper.position.z])
	_ok(main.last_toast.find("边沿") >= 0 or main.last_toast.find("沾水") >= 0, "反馈提到边沿/沾水「%s」" % main.last_toast)
	_ok(main._l3_ledge_dir(Vector3(10.9, -0.90, 2.5)) < 0.0, "缸后靠墙那条窄台也算窄边沿")
	_ok(main._l3_ledge_dir(MainScript.L3_A_DOCK) == 0.0 and main._l3_ledge_dir(MainScript.L3_B_DOCK) == 0.0, "A / B 码头是稳当台面（不算窄边沿）")
	main.goto_level(3)
	await _frames(6)
	paper = main.chars[1]
	wood = main.chars[2]
	metal = main.chars[3]

	# ---------- 3 纸人一沾水就湿 → 回起跳点 ----------
	main.set_active(1, true)
	paper.position = MainScript.L3_A_DOCK
	await _frames(14)
	paper.position = Vector3(9.8, -1.30, 2.9)
	await _frames(8)
	await _wait_idle(main)
	_ok(paper.position.y > -1.0 and main._in_zone_xy(paper.position, MainScript.L3_A_DOCK, 1.2), "纸人落水 → 被送回起跳的 A 码头 (y=%.2f z=%.2f)" % [paper.position.y, paper.position.z])
	_ok(main.last_toast.find("沾水") >= 0, "反馈：纸人一沾水就软了「%s」" % main.last_toast)

	# ---------- 4 木人浮 / 金属人沉 ----------
	main.set_active(2, true)
	wood.position = Vector3(9.7, -1.35, 2.6)
	await _frames(45)
	_ok(wood.in_water and absf(wood.position.y - (MainScript.L3_WATER_Y - 0.42)) < 0.08, "木人下水 → 浮在水面 (y=%.2f，水面 %.2f)" % [wood.position.y, MainScript.L3_WATER_Y])
	_ok(wood.position.y > -1.6, "木人没有沉底")
	main.set_active(3, true)
	metal.position = Vector3(9.9, -1.35, 2.6)
	await _frames(60)
	_ok(metal.position.y < -1.6 and metal.is_on_floor(), "金属人下水 → 沉到缸底站住 (y=%.2f)" % metal.position.y)

	# ---------- 5 泵开着：木人推不动板、够不着泵开关 ----------
	main.set_active(2, true)
	wood.position = Vector3(9.7, MainScript.L3_WATER_Y - 0.42, 3.9)      # 浮到 B 那头、靠着板
	await _frames(10)
	_ok(main._l3_action_key(wood) != "pump", "木人浮在水面够不着缸底的泵（当前互动=%s）" % main._l3_action_key(wood))
	_ok(main._l3_action_key(wood) == "board", "木人在水里靠着板 → 互动是「板」（%s）" % main._l3_action_key(wood))
	main.try_interact()
	await _frames(3)
	_ok(main.pump_on and main.board_dock == "B" and main.last_toast.find("水流") >= 0, "泵还在转 → 板推不动「%s」" % main.last_toast)

	# ---------- 6 金属人在缸底关泵 ----------
	main.set_active(3, true)
	metal.position = Vector3(MainScript.L3_PUMP_POS.x, -1.74, MainScript.L3_PUMP_POS.z + 0.25)
	await _frames(20)
	_ok(main._l3_action_key(metal) == "pump", "金属人在缸底滤筒旁 → 互动是「按水泵开关」（%s）" % main._l3_action_key(metal))
	_ok(main.context_action() == "按水泵开关", "触屏互动按钮文案「%s」" % main.context_action())
	main.try_interact()
	await _frames(3)
	_ok(not main.pump_on, "按 F → 水泵关了")
	_ok(main._bubbles != null and not main._bubbles.emitting, "气泡停了")
	await _wait_idle(main)

	# ---------- 7 木人把板推到自己这头的码头 ----------
	main.set_active(2, true)
	wood.position = Vector3(9.7, MainScript.L3_WATER_Y - 0.42, 3.9)
	await _frames(10)
	_ok(main.context_action() == "推板", "木人靠着板 → 互动按钮「%s」" % main.context_action())
	main.try_interact()
	await _frames(4)
	_ok(main.busy, "推板动作开始")
	await _wait_idle(main)
	_ok(main.board_dock == "A" and absf(main._board.position.z - MainScript.L3_BOARD_Z_A) < 0.05, "板滑到 A 码头 (dock=%s z=%.2f)" % [main.board_dock, main._board.position.z])
	_ok(main.last_toast.find("A 码头") >= 0, "反馈「%s」" % main.last_toast)
	# 再来一次 → 板能推回 B（不会卡死）
	main._l3_action_key(wood)
	wood.position = Vector3(9.7, MainScript.L3_WATER_Y - 0.42, 0.3)
	await _frames(10)
	main.try_interact()
	await _frames(4)
	await _wait_idle(main)
	_ok(main.board_dock == "B" and absf(main._board.position.z - MainScript.L3_BOARD_Z_B) < 0.05, "再推一次 → 板又滑回 B（推得回来，不会卡死）")
	wood.position = Vector3(9.7, MainScript.L3_WATER_Y - 0.42, 3.9)
	await _frames(8)
	main.try_interact()
	await _frames(4)
	await _wait_idle(main)
	_ok(main.board_dock == "A", "再推 → 又回到 A 码头（摆回 A 码头继续测）")

	# ---------- 8 纸人从 A 码头走上板（不湿）、纸人推不动板 ----------
	main.set_active(1, true)
	paper.position = Vector3(MainScript.L3_BOARD_X, -0.9, -0.85)
	paper.velocity = Vector3.ZERO
	await _frames(10)
	InputState.move = Vector2(0, 1)
	await _phys(10)
	InputState.move = Vector2.ZERO
	await _phys(10)
	_ok(main._paper_on_board() and paper.position.y < -0.99 and main.last_toast.find("沾水") < 0, "纸人从 A 码头走上板（没落水）(y=%.2f z=%.2f)" % [paper.position.y, paper.position.z])
	paper.position = Vector3(MainScript.L3_BOARD_X, MainScript.L3_WATER_Y + 0.01, MainScript.L3_BOARD_Z_A)
	await _frames(16)
	_ok(main._paper_on_board(), "纸人站在泡沫板上（_paper_on_board=true）")
	_ok(paper.position.y > MainScript.L3_WATER_Y - 0.3 and absf(paper.position.z - MainScript.L3_BOARD_Z_A) < 0.5, "纸人没被水打湿、还站在板上 (y=%.2f z=%.2f)" % [paper.position.y, paper.position.z])
	_ok(main.last_toast.find("沾水") < 0, "纸人踩板没有触发「沾水」")
	main.try_interact()
	await _frames(3)
	_ok(main.last_toast.find("推不动") >= 0 and main.board_dock == "A", "纸人按 F：推不动「%s」" % main.last_toast)
	# 木人站上去会沉（只提示，不阻断）
	_ok(not main.pump_on, "（前置）泵仍关着")

	# ---------- 9 木人摆渡纸人过缸 ----------
	main.set_active(2, true)
	wood.position = Vector3(9.7, MainScript.L3_WATER_Y - 0.42, 0.35)
	await _frames(10)
	_ok(main._l3_action_key(wood) == "board", "木人在水里靠着板（板上有纸人）→ 互动仍是「板」（%s）" % main._l3_action_key(wood))
	_ok(main.context_action() == "推板过缸", "触屏互动按钮文案「%s」" % main.context_action())
	var pz0: float = paper.position.z
	main.try_interact()
	await _frames(4)
	_ok(main.busy and paper.frozen, "摆渡开始：纸人被一起带着走")
	await _wait_idle(main)
	_ok(main.board_dock == "B" and absf(main._board.position.z - MainScript.L3_BOARD_Z_B) < 0.06, "板到 B 码头 (z=%.2f)" % main._board.position.z)
	_ok(absf(paper.position.z - (pz0 + (MainScript.L3_BOARD_Z_B - MainScript.L3_BOARD_Z_A))) < 0.12, "纸人跟着板到了对岸 (z=%.2f)" % paper.position.z)
	_ok(not paper.frozen and paper.position.y > MainScript.L3_WATER_Y - 0.3, "摆渡结束纸人还站在板上（没落水）")
	# 纸人真的从板上走到 B 码头（不湿）
	main.set_active(1, true)
	InputState.move = Vector2(0, 1)
	await _phys(2)
	_key(KEY_SPACE, true)
	await _phys(2)
	_key(KEY_SPACE, false)
	await _phys(10)
	InputState.move = Vector2.ZERO
	await _phys(40)
	_ok(paper.position.z > 4.6 and paper.position.z < 5.6 and paper.position.y > -1.0 and main.last_toast.find("沾水") < 0, "纸人从板上（跳一小下）走上 B 码头（不湿）(y=%.2f z=%.2f)" % [paper.position.y, paper.position.z])

	# ---------- 10 三只从缸里出来（跳）----------
	paper.position = MainScript.L3_B_DOCK
	await _frames(4)
	_ok(paper.position.y > -1.0, "纸人踩上 B 码头")
	# 木人（浮在水面）也能从缸里出来：借着泳道那两级台阶跳上 B 码头
	var wy1: float = await _hop(main, 2, Vector3(10.1, MainScript.L3_WATER_Y - 0.42, 3.55), Vector2(0, 1))
	var wy2: float = await _hop(main, 2, Vector3(10.1, -1.15, 4.42), Vector2(0, 1))
	_ok(wy1 >= 0.2 and wy2 >= 0.15 and wood.position.y > -1.0 and wood.position.z > 4.55, "木人踩着两级台阶从水面爬上 B 码头（+%.2f / +%.2f，落在 y=%.2f z=%.2f）" % [wy1, wy2, wood.position.y, wood.position.z])
	# 金属人：从缸底踩着两级台阶爬出缸（干净状态重来一遍，免得受前面摆位影响）
	main.goto_level(3)
	await _frames(6)
	metal = main.chars[3]
	var ty1: float = await _hop(main, 3, Vector3(10.1, -1.75, 3.55), Vector2(0, 1))
	var ty2: float = await _hop(main, 3, Vector3(10.1, -1.45, 4.12), Vector2(0, 1))
	var ty3: float = await _hop(main, 3, Vector3(10.1, -1.15, 4.42), Vector2(0, 1))
	_ok(ty1 >= 0.2 and ty2 >= 0.25 and ty3 >= 0.2, "金属人踩着缸里两级台阶爬出缸（+%.2f / +%.2f / +%.2f）" % [ty1, ty2, ty3])
	_ok(metal.position.y > -1.0 and metal.position.z > 4.5, "金属人最后站在 B 码头上 (y=%.2f z=%.2f)" % [metal.position.y, metal.position.z])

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
	paper.position = Vector3(10.68, MainScript.L3_SILL_Y, 4.9)
	await _frames(8)
	_ok(main._l3_action_key(paper) == "screen_pull", "纸人在旁边 → 互动是「拉金属人一把」（%s）" % main._l3_action_key(paper))
	main.try_interact()
	await _frames(3)
	_ok(main.last_toast.find("力气太小") >= 0 and main.screen_state == "attached" and not main.busy, "纸人按 F：力气太小「%s」" % main.last_toast)
	main.set_active(2, true)
	wood.position = Vector3(10.68, MainScript.L3_SILL_Y, 4.9)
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
	paper.position = Vector3(10.68, MainScript.L3_SILL_Y, 4.9)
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

	# 金属人真的能穿过窗洞落到雨棚；也能从缸底沿泳道一路走到台阶前
	metal.position = Vector3(10.70, MainScript.L3_SILL_Y, 4.60)
	metal.velocity = Vector3.ZERO
	await _frames(8)
	InputState.move = Vector2(1, 0)
	await _phys(90)
	InputState.move = Vector2.ZERO
	await _phys(8)
	_ok(metal.position.x > 11.6 and metal.position.y > -1.0, "金属人从窗台钻过窗洞、落到雨棚上 (x=%.2f y=%.2f z=%.2f)" % [metal.position.x, metal.position.y, metal.position.z])
	main.goto_level(3)
	await _frames(6)
	metal = main.chars[3]
	main.set_active(3, true)
	metal.position = Vector3(10.1, -1.74, 0.4)
	metal.velocity = Vector3.ZERO
	await _phys(14)
	InputState.move = Vector2(0, 1)
	await _phys(150)
	InputState.move = Vector2.ZERO
	await _phys(8)
	_ok(metal.position.z > 3.4 and metal.position.y < -1.3, "金属人在缸底沿泳道一路走到出水台阶前，没被板挡住 (x=%.2f z=%.2f)" % [metal.position.x, metal.position.z])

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
	_ok(main.pump_on and main.board_dock == "B" and absf(main._board.position.z - MainScript.L3_BOARD_Z_B) < 0.05 and main.screen_state == "on" and not main.window_open and not main.won, "重进第三关：状态全复位（泵在转 / 板回 B / 纱窗吸着 / 窗关着）")
	main.pump_on = false
	main.board_dock = "A"
	if main._board != null:
		main._board.position.z = MainScript.L3_BOARD_Z_A
	main.screen_state = "fallen"
	main.window_open = true
	if main._win_sash != null:
		main._win_sash.position.z = MainScript.L3_WIN_SASH_OPEN_Z
	main._l3_blocks[0]["node"].position = Vector3(7.0, MainScript.L3_BLOCK_SPOT[0].y, 2.4)
	_ok(main.save_game(), "存档写到 user://save.json")
	main.goto_level(1)
	await _frames(3)
	_ok(main.load_game(), "读档回来")
	await _frames(3)
	_ok(main.level == 3 and not main.pump_on and main.board_dock == "A" and absf(main._board.position.z - MainScript.L3_BOARD_Z_A) < 0.05 and main.screen_state == "fallen" and main.window_open, "读档后：关着泵 / 板在 A / 纱窗塌了 / 窗开着")
	_ok(main._win_sash != null and main._win_sash.position.z > MainScript.L3_WIN_SASH_Z + 0.5, "读档后窗扇也在开的位置 (z=%.2f)" % main._win_sash.position.z)
	_ok(main._l3_moon_light != null and main._l3_moon_light.light_energy > 1.5, "读档后月光是亮的")
	_ok(main._l3_blocks.size() == 3 and absf(main._l3_blocks[0]["node"].position.x - 7.0) < 0.05 and absf(main._l3_blocks[0]["node"].position.z - 2.4) < 0.05, "读档后积木也回到存档时的位置 (x=%.2f z=%.2f)" % [main._l3_blocks[0]["node"].position.x, main._l3_blocks[0]["node"].position.z])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.SAVE_PATH))

	# ---------- 17 字形 ----------
	var probe: String = String(main._win_title.text) + String(main._win_sub.text)
	for s in main._tip_layers():
		probe += String(s)
	probe += "逃出房间鱼缸窗台纱窗磁条泡沫板摆渡码头水泵滤筒沾水软了窗轨涩推得动塞死把手拧不动积木纹丝不动得靠金属人边沿太窄站不稳会滑下去回到刚才站稳地方两级台阶小箱子矮脚凳绘本摞"
	var bad := {}
	for i in probe.length():
		var ch: int = probe.unicode_at(i)
		if ch > 0x7F and ch != 0x3000 and not main._font.has_char(ch):
			bad[probe.substr(i, 1)] = true
	_ok(bad.size() == 0, "第三关文案的字形都在字体里：%s" % str(bad.keys()))
	print("Total: %d, Failures: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
