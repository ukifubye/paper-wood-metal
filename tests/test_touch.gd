extends SceneTree
## 手机触屏 UI 逻辑测试（无头）
##   godot --headless --path . --script res://tests/test_touch.gd
## 覆盖：默认不显示 / 首个触摸才出现 / 三个角色块切人 / 摇杆 = WASD / 跳&长按滑翔 /
##       互动按钮文案随情境亮/灰 + 执行 / 镜头·复位·菜单 / 通关触屏文案 + 点屏幕进下一关 / 竖屏判定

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

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	await process_frame
	var main = MainScript.new()
	root.add_child(main)
	await _frames(6)

	var th = main._touch
	# ---------- 默认（键鼠）：触屏 UI 不出现 ----------
	_ok(th != null and th.visible == false, "默认不显示触屏 UI（桌面键鼠看不到按钮）")
	_ok(main.touch_mode == false, "默认不是触屏模式")
	_ok(main._key_hints.visible and main.get("_tip_btn") == null, "键鼠模式：左下角键帽条在；右下角「提示 H」按钮已删除（提示只留键帽条里的 [H] 提示）")
	_ok(not th._ui.visible == false, "触屏 UI 内部节点已构建")

	# ---------- 第一个触摸事件 → 触屏 UI 出现 ----------
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.pressed = true
	ev.position = Vector2(640, 360)
	Input.parse_input_event(ev)
	await _frames(3)
	_ok(th.visible == true, "收到第一个触摸 → 触屏 UI 出现")
	_ok(main.touch_mode == true, "进入触屏模式")
	_ok(not main._key_hints.visible and main.get("_tip_btn") == null, "触屏模式：藏键帽条（提示走右上灯泡按钮）")
	_ok(th._chips.size() == 3 and th._chips.has(1) and th._chips.has(3), "左上 3 个角色块（Paper/Wood/Metal）")
	_ok(th._chips[1].caption == "Paper" and th._chips[2].caption == "Wood" and th._chips[3].caption == "Metal", "角色块英文名 Paper / Wood / Metal")
	_ok(th._chips[1].on and not th._chips[2].on, "当前角色（纸人）高亮")

	# ---------- 切人 ----------
	th._on_chip(2)
	await _frames(2)
	_ok(main.active_kind == 2, "点 Wood 块 → 切到木人")
	_ok(th._chips[2].on and not th._chips[1].on, "高亮跟着切到木人")
	th._on_chip(1)
	await _frames(2)
	_ok(main.active_kind == 1, "点 Paper 块 → 切回纸人")

	# ---------- 摇杆 = WASD（相机相对）----------
	var p0: Vector3 = main.chars[1].position
	th._on_stick(Vector2(1.0, 0.0))
	await _frames(16)
	var p1: Vector3 = main.chars[1].position
	_ok(InputState.move == Vector2(1.0, 0.0), "摇杆向量写进 InputState.move")
	_ok(p1.x - p0.x > 0.25, "摇杆向右推 → 纸人往屏幕右（+X）走 %.2f" % (p1.x - p0.x))
	th._on_stick(Vector2.ZERO)
	await _frames(6)
	var p2: Vector3 = main.chars[1].position
	await _frames(8)
	_ok(absf(main.chars[1].position.x - p2.x) < 0.06, "松手（向量归零）→ 立刻停")

	# ---------- 跳：点一下 ----------
	var y0: float = main.chars[1].position.y
	th._on_jump_down()
	await _frames(4)
	_ok(InputState.jump_held == true, "按住「跳」→ InputState.jump_held")
	_ok(main.chars[1].position.y > y0 + 0.05, "点一下「跳」→ 纸人起跳（y %.2f → %.2f）" % [y0, main.chars[1].position.y])

	# ---------- 按住不放（或点一下再按住）→ 纸人滑翔 ----------
	await _frames(26)                                  # 到最高点、开始下落
	var gliding_hold: bool = main.chars[1].gliding
	_ok(gliding_hold, "按住「跳」不放 → 纸人张开滑翔")
	th._on_jump_up()
	await _frames(4)
	_ok(InputState.jump_held == false, "松开「跳」→ jump_held 归零")
	_ok(not main.chars[1].gliding, "松开后不再滑翔")
	# 落地后再来一次「双击后按住」：第一下点、第二下按住
	while not main.chars[1].is_on_floor():
		await process_frame
	await _frames(4)
	th._on_jump_down()
	await _frames(2)
	th._on_jump_up()
	await _frames(2)
	th._on_jump_down()
	await _frames(30)
	_ok(main.chars[1].gliding, "点一下再按住（第二下保持）→ 也能滑翔")
	th._on_jump_up()
	await _frames(2)

	# ---------- 互动按钮：触屏文案随情境亮/灰 ----------
	await _frames(4)
	_ok(main.context_action() == "" and th._act_btn.disabled, "搁板上没东西可互动 → 按钮灰（context='' / disabled）")
	# 第一关：纸人走到门缝前
	main.chars[1].position = Vector3(main.GAP_ANCHOR.x - 0.3, 0.30, main.GAP_ANCHOR.y)
	main.chars[1].velocity = Vector3.ZERO
	await _frames(3)
	_ok(main.context_action() == "钻门缝", "第一关纸人在门缝前 → 有可互动（%s）" % main.context_action())
	_ok(not th._act_btn.disabled, "互动按钮亮起（可点）")
	_ok(th._act_btn.text == "互动", "互动按钮文案固定「互动」（不写动作名，%s）" % th._act_btn.text)
	# 第一关：纸人在箱外插销旁
	main.chars[1].position = Vector3(main.LATCH_ANCHOR.x, 0.0, main.LATCH_ANCHOR.y)
	main.chars[1].velocity = Vector3.ZERO
	await _frames(3)
	_ok(main.context_action() == "拔插销", "第一关纸人在门外插销旁 → 「拔插销」（%s）" % main.context_action())
	# 第一关：木人在土堆旁
	th._on_chip(2)
	await _frames(2)
	main.chars[2].position = main.SOIL_POS + Vector3(0.2, 0.0, 0.2)
	main.chars[2].velocity = Vector3.ZERO
	await _frames(3)
	_ok(main.context_action() == "长藤", "第一关木人在土堆旁 → 「长藤」（%s）" % main.context_action())
	th._on_act()
	await _frames(10)
	_ok(main.vine_grown, "点「互动」按钮 → 执行（木人长藤）")

	# ---------- 右上：镜头 / 复位 ----------
	var mode0: int = main.cam_rig.mode
	th._on_cam()
	await _frames(3)
	_ok(main.cam_rig.mode != mode0, "点「镜头」→ 切镜头模式（全局↔跟随）")
	_ok(String(th._cam_btn.label) == "跟随", "镜头按钮文字跟着变「跟随」（%s）" % th._cam_btn.label)
	th._on_reset()
	await _frames(3)
	_ok(main.cam_rig.mode == 0, "点「复位」→ 回全局镜头")

	# ---------- ☰ 菜单 ----------
	th._on_menu()
	await _frames(3)
	_ok(main.pause_open and main._pause_panel.visible, "点 ☰ → 菜单面板打开")
	_ok(not th._ui.visible, "菜单开着时：触屏按钮收起（不挡按钮）")
	th._on_menu()
	await _frames(3)
	_ok(not main.pause_open and th._ui.visible, "再点 ☰（或继续）→ 菜单关、按钮回来")

	# ---------- 提示：触屏模式下按钮文字去掉 H，有「收起」按钮 ----------
	th._on_tips()
	await _frames(3)
	_ok(main.tips_open and not th._ui.visible, "点「提示」→ 面板打开、按钮收起")
	_ok(main._tip_more.text.find("H") < 0, "触屏下「再看一条」不带 H（%s）" % main._tip_more.text)
	_ok(main._tip_close_btn.visible, "触屏提示面板有「收起」按钮")
	main._close_tips()
	await _frames(3)
	_ok(not main.tips_open and th._ui.visible, "收起 → 回到游戏")

	# ---------- 第二关：互动按钮（书桌）----------
	main.goto_level(2)
	await _frames(10)
	_ok(main.context_action() == "", "第二关开局（搁板上）→ 互动键灰")
	th._on_chip(2)
	await _frames(2)
	main.chars[2].position = Vector3(main.L2_POT_POS.x - 0.3, 0.0, main.L2_POT_POS.z)
	main.chars[2].velocity = Vector3.ZERO
	await _frames(4)
	_ok(main.context_action() == "让藤长出来", "第二关木人在盆栽旁 → 有可互动（%s）" % main.context_action())
	await _frames(3)
	_ok(not th._act_btn.disabled and th._act_btn.text == "互动", "第二关盆栽旁：互动键亮、文案仍是「互动」")
	th._on_act()
	await _frames(12)
	_ok(main.desk_vine, "点「互动」→ 木人长出藤")
	await _frames(30)
	_ok(main.context_action() == "顺藤滑下", "藤长出来后 → 「顺藤滑下」（%s）" % main.context_action())

	# ---------- 通关：触屏文案 + 点一下进第二关 ----------
	main.goto_level(1)
	await _frames(8)
	main.chars[1].position = Vector3(5.0, 0.05, 1.6)
	main.chars[2].position = Vector3(5.6, 0.05, 1.6)
	main.chars[3].position = Vector3(6.2, 0.05, 1.6)
	await _frames(4)
	_ok(main.won, "三只走到橙地毯 → 第一关通关")
	_ok(main._win_sub.text.find("点一下屏幕") >= 0, "触屏通关文案：点一下屏幕（%s）" % main._win_sub.text)
	_ok(not th._ui.visible, "通关遮罩出来时按钮收起")
	var tap := InputEventScreenTouch.new()
	tap.index = 0
	tap.pressed = true
	tap.position = Vector2(640, 300)
	Input.parse_input_event(tap)
	await _frames(6)
	_ok(main.level == 2, "点一下屏幕 → 进第二关")

	# ---------- 竖屏判定 ----------
	_ok(th.is_portrait(Vector2(390, 844)), "竖屏 390×844 → 竖屏（显示「请把手机横过来」）")
	_ok(not th.is_portrait(Vector2(844, 390)), "横屏 844×390 → 不是竖屏")

	# ---------- 关掉触屏 UI：恢复键盘 HUD ----------
	th.enable(false)
	await _frames(3)
	_ok(main.touch_mode == false and main._key_hints.visible, "关掉触屏模式 → 键帽条回来")

	# ---------- 竖屏遮罩：字要够大（竖屏画布 1280 宽被缩到手机屏宽）----------
	th._rot_vp = Vector2.ZERO
	th._fit_rotate_text(Vector2(1280, 2770))
	var rtfs: int = th._rot_title.get_theme_font_size("font_size")
	var rsfs: int = th._rot_sub.get_theme_font_size("font_size")
	_ok(rtfs >= 96, "竖屏标题「请把手机横过来」字号 ≥ 96 画布像素（现在 %d）" % rtfs)
	_ok(rtfs * 390.0 / 1280.0 >= 30.0, "折算到 390 宽手机 ≈ %.0f CSS px（原来 34 号只有 10 px）" % (rtfs * 390.0 / 1280.0))
	_ok(rsfs * 390.0 / 1280.0 >= 17.0, "副标题折算约 %.0f CSS px（≥17）" % (rsfs * 390.0 / 1280.0))
	_ok(th._rot_icon != null and th._rot_icon.custom_minimum_size.x >= 200.0, "还有旋转图标（%.0f px 画布）" % th._rot_icon.custom_minimum_size.x)
	# 横屏视口下也不偏离（同一个比例）
	th._rot_vp = Vector2.ZERO
	th._fit_rotate_text(Vector2(1565, 720))
	_ok(th._rot_title.get_theme_font_size("font_size") >= 96, "横向宽画布（1565）时标题仍 ≥ 96（%d）" % th._rot_title.get_theme_font_size("font_size"))

	print("Total: %d, Failures: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
