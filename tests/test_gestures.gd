extends SceneTree
## 触屏镜头手势测试：单指转镜头 / 双指平移 / 双指捏合缩放 / UI 区域不误触
##   godot --headless --path . --script res://tests/test_gestures.gd

const MainScript = preload("res://src/main.gd")

var checks := 0
var failures := 0
var main
var rig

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

func _touch(idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = pressed
	rig._unhandled_input(e)

func _drag(idx: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = pos
	rig._unhandled_input(e)

func _run() -> void:
	await process_frame
	main = MainScript.new()
	root.add_child(main)
	await _frames(10)
	rig = main.cam_rig
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	# 找一个肯定不在 UI 上的点（屏幕右半、偏中间的空白区；左半屏是摇杆区）
	var free_p: Vector2 = Vector2(vp.x * 0.66, vp.y * 0.5)

	# ---------- 0) ui_owns 判定 ----------
	main._touch.enable(true)
	await _frames(6)
	_ok(main._touch.ui_owns(main._touch._stick_zone.get_global_rect().get_center()), "摇杆区（左半屏）算 UI：算")
	_ok(main._touch.ui_owns((main._touch._chips[1] as Control).get_global_rect().get_center()), "左上角色块算 UI")
	_ok(main._touch.ui_owns((main._touch._act_btn as Control).get_global_rect().get_center()), "右下「互动」键算 UI")
	_ok(not main._touch.ui_owns(free_p), "右半屏空白处不算 UI（可起手做镜头手势）")
	main._touch.enable(false)
	await _frames(4)
	_ok(not main._touch.ui_owns(free_p), "触屏 HUD 关掉后任何点都不算 UI")
	main._touch.enable(true)
	await _frames(6)

	# ---------- 1) 单指划动 = 转镜头 ----------
	rig.reset_view()
	await _frames(4)
	var yaw0: float = rig.yaw_desired
	var pitch0: float = rig.pitch_desired
	var tgt0: Vector3 = rig.target_desired
	_touch(0, free_p, true)
	_drag(0, free_p + Vector2(40, 0))
	_ok(absf(rig.yaw_desired - yaw0) > 1.0, "单指横向划动 → 镜头左右转（yaw %.1f → %.1f）" % [yaw0, rig.yaw_desired])
	_ok(absf(rig.pitch_desired - pitch0) < 0.01, "横向划动不该改俯仰")
	_drag(0, free_p + Vector2(40, 30))
	_ok(absf(rig.pitch_desired - pitch0) > 1.0, "单指纵向划动 → 俯仰变（%.1f → %.1f）" % [pitch0, rig.pitch_desired])
	_ok(rig.target_desired.distance_to(tgt0) < 0.001, "单指划动不会误触发平移")
	_touch(0, free_p + Vector2(40, 30), false)
	await _frames(3)

	# ---------- 2) 从 UI 上起手：不算镜头手势 ----------
	rig.reset_view()
	await _frames(3)
	var yaw1: float = rig.yaw_desired
	var joy: Vector2 = main._touch._stick_zone.get_global_rect().get_center()
	_touch(0, joy, true)
	_drag(0, joy + Vector2(60, 0))
	_ok(absf(rig.yaw_desired - yaw1) < 0.001, "从摇杆区起手拖动 → 镜头不转（那是摇杆）")
	_touch(0, joy + Vector2(60, 0), false)
	var chip_p: Vector2 = (main._touch._chips[2] as Control).get_global_rect().get_center()
	_touch(0, chip_p, true)
	_drag(0, chip_p + Vector2(50, 10))
	_ok(absf(rig.yaw_desired - yaw1) < 0.001, "从左上角色块起手拖动 → 镜头不转（那是切人块）")
	_touch(0, chip_p + Vector2(50, 10), false)
	await _frames(3)

	# ---------- 3) 双指平移 ----------
	rig.reset_view()
	await _frames(3)
	var yaw2: float = rig.yaw_desired
	var tgt2: Vector3 = rig.target_desired
	_touch(0, free_p + Vector2(-60, 0), true)
	_touch(1, free_p + Vector2(60, 0), true)
	_drag(0, free_p + Vector2(-30, 0))
	_drag(1, free_p + Vector2(90, 0))
	_ok(rig.target_desired.distance_to(tgt2) > 0.05, "双指同时划动 → 视角平移（目标点动了 %.2f）" % rig.target_desired.distance_to(tgt2))
	_ok(absf(rig.yaw_desired - yaw2) < 0.001, "双指平移时镜头不转")
	_touch(0, free_p + Vector2(-30, 0), false)
	_touch(1, free_p + Vector2(90, 0), false)
	await _frames(3)

	# ---------- 4) 双指捏合缩放 ----------
	rig.reset_view()
	await _frames(3)
	var d0: float = rig.dist_desired
	_touch(0, free_p + Vector2(-50, 0), true)
	_touch(1, free_p + Vector2(50, 0), true)
	_drag(0, free_p + Vector2(-100, 0))       # 间距 100 → 200：两指远离 = 拉近
	_ok(rig.dist_desired < d0 - 0.2, "双指远离（放大）→ 镜头拉近（%.1f → %.1f）" % [d0, rig.dist_desired])
	var d1: float = rig.dist_desired
	_drag(0, free_p + Vector2(-10, 0))        # 间距 200 → 110：靠拢 = 拉远
	_ok(rig.dist_desired > d1 + 0.2, "双指靠拢（缩小）→ 镜头拉远（%.1f → %.1f）" % [d1, rig.dist_desired])
	_touch(0, free_p + Vector2(-10, 0), false)
	_touch(1, free_p + Vector2(50, 0), false)
	await _frames(3)

	# ---------- 5) 一指 + 一指：先单指再落第二指 ----------
	rig.reset_view()
	await _frames(3)
	var yaw3: float = rig.yaw_desired
	_touch(0, free_p, true)
	_drag(0, free_p + Vector2(20, 0))         # 单指时确实转了
	_ok(absf(rig.yaw_desired - yaw3) > 0.5, "先单指拖动 → 转镜头")
	var yaw_after1: float = rig.yaw_desired
	_touch(1, free_p + Vector2(80, 0), true)  # 第二指落下 → 进入双指
	_drag(0, free_p + Vector2(40, 0))
	_ok(absf(rig.yaw_desired - yaw_after1) < 0.001, "第二指落下后 → 变双指（不再转镜头）")
	_touch(1, free_p + Vector2(80, 0), false) # 抬起第二指
	_drag(0, free_p + Vector2(70, 0))
	_ok(absf(rig.yaw_desired - yaw_after1) > 0.5, "抬起一指后剩下的手指又能转镜头")
	_touch(0, free_p + Vector2(70, 0), false)
	await _frames(3)

	# ---------- 6) 摇杆手指 + 另一只手单指：那根单指仍可转镜头（不误当双指平移）----------
	rig.reset_view()
	await _frames(3)
	var yaw4: float = rig.yaw_desired
	var tgt4: Vector3 = rig.target_desired
	_touch(0, joy, true)                      # 左手按住摇杆（UI）
	_touch(1, free_p, true)
	_drag(1, free_p + Vector2(60, 0))
	_ok(absf(rig.yaw_desired - yaw4) > 1.0, "按住摇杆时另一根手指划动 → 仍能转镜头")
	_ok(rig.target_desired.distance_to(tgt4) < 0.001, "而且不会被误判成双指平移")
	_touch(1, free_p + Vector2(60, 0), false)
	_touch(0, joy, false)
	await _frames(3)

	# ---------- 7) 触屏手势期间，模拟鼠标的拖动事件不重复转镜头 ----------
	rig.reset_view()
	await _frames(3)
	var yaw5: float = rig.yaw_desired
	_touch(0, free_p, true)
	_drag(0, free_p + Vector2(10, 0))
	var yaw_mid: float = rig.yaw_desired
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(120, 0)
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	rig._unhandled_input(mm)
	_ok(absf(rig.yaw_desired - yaw_mid) < 0.001, "手指按着时，模拟鼠标的 motion 不再叠加转镜头")
	_touch(0, free_p + Vector2(10, 0), false)
	await _frames(3)
	# 手指都抬起后鼠标照常能用（桌面路径没坏）
	var yaw6: float = rig.yaw_desired
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = true
	rig._unhandled_input(mb)
	mm.relative = Vector2(40, 0)
	rig._unhandled_input(mm)
	_ok(absf(rig.yaw_desired - yaw6) > 1.0, "手指抬起后：键鼠左键拖动仍能转镜头（桌面路径不受影响）")
	var mbu := InputEventMouseButton.new()
	mbu.button_index = MOUSE_BUTTON_LEFT
	mbu.pressed = false
	rig._unhandled_input(mbu)
	_ok(not rig._left_dragging, "左键松开 → 拖动状态复位")

	main._touch.enable(false)
	print("Total: %d, Failures: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
