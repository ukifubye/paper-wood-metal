extends SceneTree
## M0 逻辑冒烟测试（无头）：
##   godot --headless --path . --script res://tests/test_m0.gd

const MainScript = preload("res://src/main.gd")
const CameraRig = preload("res://src/camera_rig.gd")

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

func _wait_cam(main, want: float, max_frames: int = 240) -> void:
	var n := 0
	while absf(wrapf(main.cam_rig.yaw - want, -180.0, 180.0)) > 0.5 and n < max_frames:
		await process_frame
		n += 1

func _run() -> void:
	await process_frame
	var main = MainScript.new()
	root.add_child(main)
	await process_frame
	await process_frame

	# 1. 初始状态
	_ok(main.active_kind == 1, "初始激活纸人")
	_ok(main.chars.size() == 3, "三只角色已生成")
	_ok(main.chars[1].active and not main.chars[2].active and not main.chars[3].active, "只有纸人 active")

	# 1.5 M1：三只都挂上了 Tripo GLB 模型（不是胶囊灰盒）
	for k in [1, 2, 3]:
		_ok(main.chars[k].get_node_or_null("Model") != null, "角色 %d 已挂载 GLB 模型" % k)

	# 1.6 M1：程序化动效（朝向跟随 / 走路摆动 / 复位）
	var p_anim = main.chars[1]
	p_anim._update_facing(Vector3(1, 0, 0), 1.0)
	_ok(absf(p_anim.model.rotation.y - PI * 0.5) < 0.05, "模型朝向跟随移动方向 (yaw=%.2f)" % p_anim.model.rotation.y)
	p_anim.reset_anim()
	p_anim._animate(0.16, Vector3(0, 0, 1))
	_ok(absf(p_anim.model.rotation.x) > 0.01 or absf(p_anim.model.rotation.z) > 0.01 or p_anim.model.position.y > 0.001,
		"走路时模型有程序化动效 (pitch=%.2f roll=%.2f bob=%.3f)" % [p_anim.model.rotation.x, p_anim.model.rotation.z, p_anim.model.position.y])
	p_anim.reset_anim()
	_ok(p_anim.model.position == Vector3.ZERO and p_anim.facing == 0.0, "reset_anim 复位姿势")

	# 1.7 相机 rig：Q/E 步进 90°（阻尼到位），V 复位
	_ok(main.cam_rig != null and main.cam_rig.camera != null, "相机 rig 已建立")
	main.cam_rig.rotate_by(90.0)
	await _wait_cam(main, 90.0)
	_ok(absf(wrapf(main.cam_rig.yaw - 90.0, -180.0, 180.0)) < 1.0, "视角 +90° 到位 (yaw=%.1f)" % main.cam_rig.yaw)
	var cp: Vector3 = main.cam_rig.camera.position
	_ok(cp.x > 10.0 and absf(cp.z - 0.5) < 0.3, "相机在 +X 侧机位 (%.1f, %.1f, %.1f)" % [cp.x, cp.y, cp.z])
	main.cam_rig.rotate_by(90.0)
	await _wait_cam(main, 180.0)
	_ok(absf(absf(main.cam_rig.yaw) - 180.0) < 1.0, "再 +90° → 背面机位 (yaw=%.1f)" % main.cam_rig.yaw)
	main.cam_rig.reset_view()
	await _wait_cam(main, 0.0)
	_ok(absf(wrapf(main.cam_rig.yaw, -180.0, 180.0)) < 1.0, "V 复位回正面机位 (yaw=%.1f)" % main.cam_rig.yaw)

	# 1.8 相机 rig：俯仰（拖动 / 限幅）/ 滚轮缩放 / 右键平移 / 复位
	var rig = main.cam_rig
	var p0: float = rig.pitch_desired
	rig.rotate_drag(0.0, 100.0)     # 往下拖 100px → 更俯视 +18°
	_ok(absf(rig.pitch_desired - (p0 + 100.0 * CameraRig.DRAG_PITCH_DEG_PER_PX)) < 0.01, "左键纵向拖动调俯仰 (pitch=%.1f)" % rig.pitch_desired)
	rig.tilt_by(999.0)
	_ok(is_equal_approx(rig.pitch_desired, CameraRig.PITCH_MAX), "俯仰上限 %.0f°" % CameraRig.PITCH_MAX)
	rig.tilt_by(-999.0)
	_ok(is_equal_approx(rig.pitch_desired, CameraRig.PITCH_MIN), "俯仰下限 %.0f°" % CameraRig.PITCH_MIN)
	rig.reset_view()
	rig.wheel(true)
	_ok(rig.dist_desired < CameraRig.DIST, "滚轮上 → 拉近 (dist=%.1f)" % rig.dist_desired)
	rig.zoom(0.0001)
	_ok(is_equal_approx(rig.dist_desired, CameraRig.DIST_MIN), "缩放下限 %.1f" % CameraRig.DIST_MIN)
	rig.reset_view()
	var td0: Vector3 = rig.target_desired
	rig.pan_drag(Vector2(80, 0))
	_ok(not rig.target_desired.is_equal_approx(td0), "右键拖动 → 平移目标点 (%.2f, %.2f)" % [rig.target_desired.x, rig.target_desired.z])
	rig.reset_view()
	_ok(rig.target_desired.is_equal_approx(CameraRig.TARGET) and is_equal_approx(rig.dist_desired, CameraRig.DIST) and is_equal_approx(rig.pitch_desired, CameraRig.PITCH_DEG) and absf(rig.yaw_desired) < 0.01, "V 复位：目标点/旋转/俯仰/距离全回默认")

	# 1.9 音频：总管就绪 / 11 个 SFX + BGM 都在 / 静音开关
	_ok(main.audio != null, "音频总管已建立")
	var have := 0
	for nm in ["switch", "jump", "land", "glide", "slip", "grow", "climb", "plate", "gate", "win", "reset", "shock", "fan"]:
		if main.audio.has_stream(nm):
			have += 1
	_ok(have == 13, "13 个 SFX 已加载 (%d/13)" % have)
	_ok(ResourceLoader.exists("res://assets/audio/bgm_toybox.wav"), "BGM 已就位")
	main.audio.toggle_mute()
	main.audio.play("switch")
	_ok(main.audio.muted, "M → 静音（静音时 play 不报错）")
	main.audio.toggle_mute()
	_ok(not main.audio.muted, "M → 恢复")

	# 1.10 美术氛围：光柱 / 尘埃 / 蜡笔画 / TOYS 标签都在
	_ok(main._lvl.get_node_or_null("BeamA") != null and main._lvl.get_node_or_null("BeamPool") != null, "光柱 + 地面光斑存在")
	_ok(main._lvl.get_node_or_null("Dust") != null and main._lvl.get_node_or_null("CrayonSheet") != null and main._lvl.get_node_or_null("ToysLabel") != null, "尘埃 + 蜡笔画 + TOYS 标签存在")

	# 1.11 镜头：能拉更近（DIST_MIN≤3.5）/ 双指手势缩放 / C 切换跟随镜头
	var rig2 = main.cam_rig
	_ok(CameraRig.DIST_MIN <= 3.5, "镜头可以拉得很近 (DIST_MIN=%.1f)" % CameraRig.DIST_MIN)
	rig2.reset_view()
	rig2.dist_desired = 16.5
	var mg := InputEventMagnifyGesture.new()
	mg.factor = 1.25
	rig2._unhandled_input(mg)
	_ok(rig2.dist_desired < 16.5, "捏合放大 → 拉近 (dist=%.1f)" % rig2.dist_desired)
	var pg := InputEventPanGesture.new()
	pg.delta = Vector2(0, 1.0)
	var before_pan: float = rig2.dist_desired
	rig2._unhandled_input(pg)
	_ok(rig2.dist_desired < before_pan, "双指上下滑动 → 缩放 (%.1f → %.1f)" % [before_pan, rig2.dist_desired])
	rig2.reset_view()
	main.set_active(1, true)
	rig2.toggle_mode()
	_ok(rig2.mode == CameraRig.MODE_FOLLOW, "C → 跟随当前角色镜头")
	for i in 120:
		await process_frame
	var want_t: Vector3 = main.chars[1].global_position + Vector3(0, CameraRig.FOLLOW_HEIGHT, 0)
	_ok(rig2.target.distance_to(want_t) < 0.3, "跟随目标贴住纸人 (Δ=%.2f)" % rig2.target.distance_to(want_t))
	main.set_active(2)
	for i in 120:
		await process_frame
	want_t = main.chars[2].global_position + Vector3(0, CameraRig.FOLLOW_HEIGHT, 0)
	_ok(rig2.target.distance_to(want_t) < 0.3, "切到木人后镜头跟过去 (Δ=%.2f)" % rig2.target.distance_to(want_t))
	_ok(rig2.dist < 8.0, "跟随镜头更近 (dist=%.1f)" % rig2.dist)
	rig2.toggle_mode()
	_ok(rig2.mode == CameraRig.MODE_GLOBAL, "再按 C → 回全局镜头")
	for i in 120:
		await process_frame
	_ok(rig2.target.distance_to(CameraRig.TARGET) < 0.5, "回全局后目标点回房间中心")

	# 2. 切换
	main.set_active(2)
	_ok(main.active_kind == 2 and main.chars[2].active and not main.chars[1].active, "切到木人")
	main.set_active(3)
	_ok(main.active_kind == 3 and main.chars[3].active and not main.chars[2].active, "切到金属人")

	# 3. 纸人趴下钻门缝 → 箱外地板
	main.set_active(1)
	var paper = main.chars[1]
	paper.position = Vector3(-1.35, 0.3, -0.5)      # 站到右侧小门底下的门缝前
	await process_frame
	# F = 互动（E 键已改作相机顺时针旋转）：先发 E 应无事发生，再发 F 应触发趴下钻缝
	var ev_e := InputEventKey.new()
	ev_e.keycode = KEY_E
	ev_e.pressed = true
	main._unhandled_input(ev_e)
	await process_frame
	_ok(not main.busy, "E 键不再触发互动（E 归相机旋转）")
	var ev_f := InputEventKey.new()
	ev_f.keycode = KEY_F
	ev_f.pressed = true
	main._unhandled_input(ev_f)
	await process_frame
	_ok(main.busy, "F 键触发互动（趴下钻门缝）")
	await create_timer(0.45).timeout
	_ok(paper.scripted_pose and paper.model.rotation.x > deg_to_rad(55.0), "钻缝时纸人趴下（模型前倾 rotX=%.0f°）" % rad_to_deg(paper.model.rotation.x))
	await _wait_idle(main)
	_ok(paper.position.x > -0.4 and absf(paper.position.y) < 0.05, "纸人从门缝爬到箱外地板 (x=%.2f, y=%.2f)" % [paper.position.x, paper.position.y])
	_ok(not main._in_box(paper.position), "纸人已不在箱内")
	_ok(not paper.scripted_pose and absf(paper.model.rotation.x) < 0.01, "爬出后站起（姿势复位）")

	# 3.5 错误反馈：木人在门缝前撞门（钻不过去）/ 纸人站压力板太轻
	main.set_active(2)
	var wood = main.chars[2]
	wood.position = Vector3(-1.2, 0.3, -0.2)
	await process_frame
	main.try_interact()
	await process_frame
	_ok(main.busy and not main.vine_grown, "木人在门缝前按 F → 撞门（不是长藤）")
	_ok(main.last_toast.find("太厚") >= 0, "错误反馈：木人钻不过去「%s」" % main.last_toast)
	await _wait_idle(main)
	wood.position = Vector3(-3.2, 0.3, -1.9)
	main.set_active(1)
	paper.position = Vector3(-4.3, 0.3, -1.95)
	for i in 4:
		await process_frame
	_ok(main.last_toast.find("太轻") >= 0, "错误反馈：纸人站压力板太轻「%s」" % main.last_toast)
	_ok(not main.plate_pressed and not main.gate_open, "轻的压不动压力板")
	paper.position = Vector3(-0.1, 0.0, -0.5)

	# 4. 金属人先踩压力板（插销还没拔）→ 门只颤一下，打不开
	main.set_active(3)
	var metal = main.chars[3]
	metal.position = Vector3(-4.3, 0.3, -1.95)
	await process_frame
	await process_frame
	_ok(main.plate_pressed, "金属人压住压力板")
	_ok(not main.gate_open, "插销没拔 → 门开不了")
	_ok(main.last_toast.find("颤") >= 0, "反馈：门板被门外卡住「%s」" % main.last_toast)
	metal.position = Vector3(-3.2, 0.3, -1.0)
	for i in 4:
		await process_frame
	_ok(not main.plate_pressed, "金属人离开 → 压力板弹起")

	# 5. 纸人在箱外拔插销（门的第一把锁）
	main.set_active(1)
	paper.position = Vector3(-0.46, 0.0, -0.80)
	await process_frame
	main.try_interact()
	_ok(main.busy, "纸人在门外的插销前按 F")
	await _wait_idle(main)
	_ok(main.latch_open, "插销已拔掉")
	_ok(not main._latch.visible and main._latch_fallen.visible, "插销掉在门外地上")

	# 6. 金属人踩板 → 门板翻下成坡；一松脚 → 弹回（第二把锁：重量要「一直在」）
	main.set_active(3)
	metal.position = Vector3(-4.3, 0.3, -1.95)
	await process_frame
	await create_timer(1.1).timeout
	_ok(main.gate_open, "拔了插销 → 金属人踩板，门板翻下")
	_ok(absf(main._hinge.rotation.z - deg_to_rad(-95.0)) < 0.06, "门板已翻成斜坡 (rotZ=%.0f)" % rad_to_deg(main._hinge.rotation.z))
	_ok(not main.gate_propped, "还没长藤 → 门没被撑住")
	metal.position = Vector3(-3.2, 0.3, -1.0)
	await process_frame
	await create_timer(0.55).timeout
	_ok(not main.gate_open and absf(main._hinge.rotation.z) < 0.05, "金属人一松脚 → 门板弹回 (rotZ=%.1f)" % rad_to_deg(main._hinge.rotation.z))
	_ok(main.last_toast.find("弹") >= 0, "反馈：门弹回去了「%s」" % main.last_toast)

	# 7. 木人在门内侧土堆长藤 → 藤缠住门轴 → 再踩板就不弹回了（第三把锁）
	main.set_active(2)
	wood.position = Vector3(-1.62, 0.3, -1.72)
	await process_frame
	main.try_interact()
	_ok(main.vine_grown, "木人在门内侧土堆长出藤")
	_ok(main._lvl.get_node("Vine").get_child_count() >= 8, "藤有茎 + 两个箍（%d 段）" % main._lvl.get_node("Vine").get_child_count())
	main.set_active(3)
	metal.position = Vector3(-4.3, 0.3, -1.95)
	await process_frame
	await process_frame
	_ok(main.gate_open and main.gate_propped, "金属人再踩板 → 门翻下并被藤扣住")
	metal.position = Vector3(-3.2, 0.3, -1.0)
	await process_frame
	await create_timer(0.6).timeout
	_ok(main.gate_open and absf(main._hinge.rotation.z - deg_to_rad(-95.0)) < 0.06, "金属人松脚也不再弹回（藤撑住了门轴）")

	# 8. 提示按钮：H 逐层展开 / 计数 / 第四层跟着进度
	main.toggle_tips()
	_ok(main.tips_open and main.tips_unlocked == 1 and main._tip_panel.visible, "H → 提示面板打开（第 1 层：目标）")
	_ok(main._tip_text.text.find("目标") >= 0 and main._tip_count.text.find("1 / 4") >= 0, "第 1 层只给目标「%s」" % main._tip_count.text)
	main.toggle_tips()
	_ok(main.tips_unlocked == 2 and main._tip_text.text.find("观察") >= 0, "再按 → 第 2 层：观察")
	main.toggle_tips()
	main.toggle_tips()
	_ok(main.tips_unlocked == 4 and main._tip_text.text.find("下一步") >= 0, "第 3、4 层：天性 + 下一步")
	_ok(main._tip_next_step().find("门已经开了") >= 0, "第 4 层跟着进度说话「%s」" % main._tip_next_step())
	_ok(main._tip_more.text.find("收起") >= 0, "四层看完 → 按钮变「收起」")
	main.toggle_tips()
	_ok(not main.tips_open and not main._tip_panel.visible, "再按 → 收起面板")

	# 9. 三只进退出区 → 通关
	paper.position = Vector3(4.4, 0.0, 1.4)
	wood.position = Vector3(5.0, 0.0, 1.4)
	metal.position = Vector3(5.6, 0.0, 1.4)
	await process_frame
	await process_frame
	_ok(main.won, "三只进退出区 → 通关")

	# 10. 重置
	main.reset_room()
	await process_frame
	_ok(not main.won and not main.vine_grown and not main.plate_pressed and not main.gate_open and not main.latch_open and not main.gate_propped, "R 重置全部状态")
	_ok(main._latch.visible and not main._latch_fallen.visible and main._latch.position.is_equal_approx(main._latch_home), "R 重置：插销回到门上")
	_ok(main.tips_unlocked == 0 and not main.tips_open, "R 重置：提示回到未看")
	_ok(main.active_kind == 1, "重置后回到纸人")
	_ok(not main.chars[1].active == false, "纸人重新可操控")

	print("-----")
	print("Total: %d, Failures: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
