extends SceneTree
## 第二关（书桌：电与风）逻辑测试（无头）
##   godot --headless --path . --script res://tests/test_l2.gd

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

func _key(code: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)

func _run() -> void:
	await process_frame
	var main = MainScript.new()
	root.add_child(main)
	await process_frame
	await process_frame

	# 0 进入第二关
	main.goto_level(2)
	await process_frame
	await process_frame
	_ok(main.level == 2, "进入第二关（书桌）")
	_ok(main.chars.size() == 3 and main.active_kind == 1, "三只都在、当前纸人")
	_ok(main.plugged and not main.drawer_open and not main.battery_in and not main.circuit_on and not main.fan_on, "初始：插着电 / 抽屉关 / 无电池 / 无风")
	_ok(main._lvl.get_node_or_null("DeskTop") != null and main._lvl.get_node_or_null("ChairSeat") != null, "书桌 + 椅子已建好")
	_ok(main._lamp_light != null and main._lamp_light.light_energy > 1.0, "台灯亮着（插着电）")
	_ok(main._arc != null and main._arc.visible, "电线破皮处有电弧")
	_ok(main.chars[1].position.y > 1.4, "三只出生在书桌上方那层搁板上（＝第一关的位置）(y=%.2f)" % main.chars[1].position.y)
	_ok(main._lvl.get_node_or_null("DeskPot") != null and not main.desk_vine, "桌上有盆栽，藤还没长")
	_ok(main.cam_rig.pitch_desired > 30.0 and main.cam_rig.pitch_desired < 50.0 and main.cam_rig.dist_desired > 18.0, "第二关默认机位已设置 (pitch=%.0f dist=%.1f)" % [main.cam_rig.pitch_desired, main.cam_rig.dist_desired])
	_ok(main._lvl.get_node_or_null("BgBoxBody") != null and main._lvl.get_node_or_null("ShelfBoard") != null and main._lvl.get_node_or_null("BgMat") != null, "背景：书桌上方的搁板 + 第一关的玩具箱（第一关就在这层搁板上）")
	_ok(main._tip_layers()[0].find("椅子") >= 0, "第二关提示第 1 层说椅子「%s」" % main._tip_layers()[0])

	var paper = main.chars[1]
	var wood = main.chars[2]
	var metal = main.chars[3]
	var L2_POT_X: float = MainScript.L2_POT_POS.x
	var L2_POT_Z: float = MainScript.L2_POT_POS.z

	# 1 抽屉缝：木人撞抽屉（错误反馈）
	main.set_active(2, true)
	wood.position = Vector3(-3.6, 0.0, 1.1)
	await process_frame
	main.try_interact()
	await process_frame
	_ok(main.busy and not main.drawer_open, "木人在抽屉缝前按 F → 撞抽屉")
	_ok(main.last_toast.find("太厚") >= 0, "反馈：钻不进抽屉缝「%s」" % main.last_toast)
	await _wait_idle(main)

	# 2 纸人钻抽屉 → 抽屉被顶开、电池现身
	main.set_active(1, true)
	paper.position = Vector3(-3.6, 0.0, 1.1)
	await process_frame
	main.try_interact()
	_ok(main.busy, "纸人在抽屉缝前按 F → 钻抽屉")
	await create_timer(0.55).timeout
	_ok(paper.scripted_pose and paper.model.rotation.x > deg_to_rad(55.0), "钻抽屉时纸人趴下 (rotX=%.0f)" % rad_to_deg(paper.model.rotation.x))
	await _wait_idle(main)
	_ok(main.drawer_open and main._drawer.position.z > 0.6, "抽屉被顶开 (Δz=%.2f)" % main._drawer.position.z)
	_ok(main._battery.visible and main._drawer_tray.visible, "抽屉托盘 + 电池现身")
	_ok(not paper.scripted_pose and absf(paper.model.rotation.x) < 0.01, "纸人爬出来站好")

	# 3 取电池 → 断口打火
	main.set_active(3, true)
	metal.position = Vector3(-3.6, 0.0, 1.2)
	await process_frame
	main.try_interact()
	await _wait_idle(main)
	_ok(main.battery_in, "电池装进电池盒")
	_ok(main._gap_spark.visible, "断口开始打火")

	# 4 断口：纸人弹开 / 木人没用 / 金属人接上 → 风扇转、起风
	main.set_active(1, true)
	paper.position = Vector3(-0.67, 0.0, -0.4)
	await process_frame
	main.try_interact()
	_ok(main.busy and not main.circuit_on, "纸人碰断口 → 被弹开（不导电）")
	_ok(main.last_toast.find("弹开") >= 0, "反馈：纸人一碰电就弹开「%s」" % main.last_toast)
	await _wait_idle(main)
	main.set_active(2, true)
	wood.position = Vector3(-0.67, 0.0, -0.4)
	await process_frame
	main.try_interact()
	_ok(not main.circuit_on, "木人碰断口 → 电过不去（电路不通）")
	_ok(main.last_toast.find("电过不去") >= 0, "反馈：木人电过不去「%s」" % main.last_toast)
	main.set_active(3, true)
	metal.position = Vector3(-0.67, 0.0, -0.8)
	await process_frame
	main.try_interact()
	await process_frame
	_ok(main.circuit_on and main.fan_on, "金属人搭断口 → 电路通、风扇转")
	_ok(metal.frozen, "金属人接通后定住（要再按 F 松开）")
	_ok(main._fan_dust.emitting and main._wind_beam.visible, "风的可视化出现")
	# 纸人在风区
	paper.position = Vector3(0.6, 0.0, 0.5)
	await process_frame
	await process_frame
	_ok(paper.in_wind, "纸人站进风里 → in_wind")
	_ok(not wood.in_wind, "木人不吃风")
	# 重角色进风 → 反馈
	wood.position = Vector3(0.6, 0.0, 0.5)
	await process_frame
	await process_frame
	_ok(main.last_toast.find("太重") >= 0, "反馈：木人被风吹不动「%s」" % main.last_toast)
	wood.position = Vector3(-3.0, 0.0, -0.2)
	# 金属人松开 → 风停
	main.set_active(3, true)
	main.try_interact()
	await process_frame
	await process_frame
	_ok(not main.fan_on and not main.circuit_on, "金属人再按 F → 松开手、风停")
	_ok(not paper.in_wind, "风停 → 纸人不在风里")
	main.try_interact()
	await process_frame
	await process_frame
	_ok(main.fan_on, "再按 F → 重新接通（起风）")

	# 5 纸人乘风滑翔 → 飘到椅子上
	main.set_active(1, true)
	paper.position = Vector3(0.6, 0.0, 0.5)
	paper.velocity = Vector3.ZERO
	paper.in_wind = true
	await process_frame
	_key(KEY_SPACE, true)
	var diag_max_y := -9.0
	var landed := false
	for i in 360:
		await physics_frame
		diag_max_y = maxf(diag_max_y, paper.position.y)
		if paper.position.y < -0.9 and paper.position.z > 6.8:
			landed = true
			break
	_key(KEY_SPACE, false)
	await process_frame
	_ok(landed, "纸人乘风滑翔，飘到椅面 (x=%.2f y=%.2f z=%.2f)" % [paper.position.x, paper.position.y, paper.position.z])
	_ok(diag_max_y > 0.4, "风把纸人托起来了 (最高 y=%.2f)" % diag_max_y)
	_ok(paper.position.z > 6.9 and paper.position.z < 9.9 and paper.position.x > -0.4 and paper.position.x < 2.2, "落点在椅子坐垫范围内")

	# 5.5 没风的对比：踩着 S 助跑 + 跳 + 滑翔也够不着（椅子够远）→ 掉下去回起点
	main.set_active(3, true)
	metal.position = Vector3(-0.67, 0.0, -0.8)
	await process_frame
	main.try_interact()      # 松开金属人 → 风停
	await process_frame
	await process_frame
	_ok(not main.fan_on, "风停了")
	main.set_active(1, true)
	paper.position = Vector3(0.6, 0.0, 0.9)
	paper.velocity = Vector3.ZERO
	await process_frame
	await process_frame
	_ok(not paper.in_wind, "没风时 in_wind 为假")
	_key(KEY_S, true)        # 往椅子方向助跑
	_key(KEY_SPACE, true)
	for i in 40:
		await physics_frame
	_key(KEY_SPACE, false)
	_key(KEY_S, false)
	await create_timer(1.6).timeout
	_ok(paper.position.y > -0.6 and paper.position.z < 6.9, "没风时纸人助跑滑翔也够不着 → 掉下去回桌上 (y=%.2f z=%.2f)" % [paper.position.y, paper.position.z])
	# 重新接通风扇
	main.set_active(3, true)
	metal.position = Vector3(-0.67, 0.0, -0.8)
	await process_frame
	main.try_interact()
	await process_frame
	await process_frame
	_ok(main.fan_on, "再次接通风扇")

	# 6 带电电线 + 插头：只有木人能碰
	main.set_active(3, true)
	metal.position = Vector3(5.3, 0.0, 1.05)
	await process_frame
	await process_frame
	main.try_interact()
	await process_frame
	_ok(main.busy and main.plugged, "金属人碰插头 → 被电到僵住（仍是通电）")
	_ok(main.last_toast.find("僵住") >= 0, "反馈：电全跑到金属人身上「%s」" % main.last_toast)
	await _wait_idle(main)
	main.set_active(2, true)
	wood.position = Vector3(5.3, 0.0, 1.05)
	await process_frame
	main.try_interact()
	await process_frame
	_ok(not main.plugged, "木人绝缘 → 拔掉插头")
	_ok(main._lamp_light.light_energy == 0.0 and not main._arc.visible, "断电：台灯灭、电弧消失")
	_ok(not main.busy, "拔插头不卡演出")
	# 带电电线：纸人/金属人踩上去会触电
	main._set_plugged(true)      # 先插回去测一下触电
	await process_frame
	main.set_active(3, true)
	metal.position = Vector3(3.6, 0.0, 0.2)
	await process_frame
	await process_frame
	_ok(main.busy and main.last_toast.find("电顺着电线") >= 0, "金属人踩到带电电线 → 触电「%s」" % main.last_toast)
	await _wait_idle(main)
	main._set_plugged(false)     # 再断电
	await process_frame

	# 6.5 盆栽：只有木人能长藤
	main.set_active(1, true)
	paper.position = Vector3(L2_POT_X, 0.0, L2_POT_Z)
	await process_frame
	main.try_interact()
	_ok(not main.desk_vine and main.last_toast == "土没反应", "纸人碰盆栽 → 只提示「%s」（不点名木人）" % main.last_toast)
	main.set_active(2, true)
	wood.position = Vector3(L2_POT_X, 0.0, L2_POT_Z)
	await process_frame
	main.try_interact()
	await process_frame
	_ok(main.desk_vine and main._desk_vine.visible, "木人在盆栽长藤 → 藤翻过桌沿垂到椅面")
	# 纸人抓不住藤
	main.set_active(1, true)
	paper.position = Vector3(L2_POT_X, 0.0, 1.42)
	await process_frame
	main.try_interact()
	_ok(not main.busy, "纸人抓不住藤（她得乘风滑翔）「%s」" % main.last_toast)
	# 7 顺藤下滑：木人（绝缘）与断电后的金属人
	main.set_active(2, true)
	wood.position = Vector3(L2_POT_X, 0.0, 1.42)
	await process_frame
	main.try_interact()
	_ok(main.busy, "木人抓住藤往下滑")
	var swing_max := 0.0
	for i in 45:
		await process_frame
		swing_max = maxf(swing_max, absf(wood.model.rotation.z))
	_ok(wood.scripted_pose and swing_max > 0.14, "滑藤时木人吊着晃（最大摆角 %.0f°）" % rad_to_deg(swing_max))
	await _wait_idle(main)
	_ok(not wood.scripted_pose and absf(wood.model.rotation.z) < 0.01, "落地后姿势复原")
	_ok(wood.position.y < -0.8 and wood.position.z > 6.5, "木人顺藤滑到椅面 (y=%.2f z=%.2f)" % [wood.position.y, wood.position.z])
	main.set_active(3, true)
	metal.position = Vector3(L2_POT_X, 0.0, 1.42)
	await process_frame
	main.try_interact()
	await _wait_idle(main)
	_ok(metal.position.y < -0.8 and metal.position.z > 6.5, "金属人（断电后）顺藤滑到椅面 (y=%.2f z=%.2f)" % [metal.position.y, metal.position.z])
	paper.position = Vector3(0.6, -1.0, 8.4)     # 纸人也在椅子上（上面无风那步把她拽回了桌面）
	await process_frame
	await process_frame
	await process_frame
	_ok(main.won, "三只都在椅子上 → 通关")
	_ok(main._win_title.text.find("书桌") >= 0, "通关标题：逃出书桌「%s」" % main._win_title.text)

	# 8 重置（第二关）
	main.reset_room()
	await process_frame
	await process_frame
	_ok(not main.won and main.plugged and not main.drawer_open and not main.battery_in and not main.fan_on, "R 重置第二关：状态全复原")
	_ok(main.level == 2 and main.active_kind == 1, "R 重置后还在第二关、当前纸人")
	_ok(main.chars[1].position.y > -0.1, "纸人回到桌面出生点")

	# 9 回到第一关也能用（关卡切换对称）
	main.goto_level(1)
	await process_frame
	await process_frame
	_ok(main.level == 1 and main.chars[1].position.y > 0.2, "切回第一关：纸人回到玩具箱里")
	_ok(main._lvl.get_node_or_null("BoxFloor") != null and main._lvl.get_node_or_null("ChairSeat") == null, "第一关场景重建（没有第二关的东西）")

	# 10 第一关通关后按空格 → 进入第二关（关卡流转）
	main.goto_level(1)
	await process_frame
	await process_frame
	main.chars[1].position = Vector3(4.4, 0.0, 1.4)
	main.chars[2].position = Vector3(5.0, 0.0, 1.4)
	main.chars[3].position = Vector3(5.6, 0.0, 1.4)
	await process_frame
	await process_frame
	_ok(main.won and main.level == 1, "第一关通关")
	_ok(main._win_sub.text.find("空格") >= 0, "通关提示：按空格去下一站「%s」" % main._win_sub.text)
	var ev_sp := InputEventKey.new()
	ev_sp.keycode = KEY_SPACE
	ev_sp.pressed = true
	main._unhandled_input(ev_sp)
	await process_frame
	await process_frame
	_ok(main.level == 2 and not main.won, "按空格 → 进入第二关")

	print("-----")
	print("Total: %d, Failures: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
