extends SceneTree
## 操作设置（自定义按键）+ 左下键帽提示条 测试
##   godot --headless --path . --script res://tests/test_keys.gd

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

func _key(kc: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = kc
	e.pressed = true
	return e

func _run() -> void:
	await process_frame
	main = MainScript.new()
	root.add_child(main)
	await _frames(12)
	var KB = main.Keybinds

	# ---------- 默认键位 ----------
	_ok(KB.key("up") == KEY_W and KB.key("left") == KEY_A and KB.key("down") == KEY_S and KB.key("right") == KEY_D, "默认移动键 = W / A / S / D")
	_ok(KB.key("jump") == KEY_SPACE and KB.key("interact") == KEY_F, "默认 跳/滑翔 = 空格、互动 = F")
	_ok(KB.key("char1") == KEY_1 and KB.key("char2") == KEY_2 and KB.key("char3") == KEY_3, "默认切人 = 1 / 2 / 3")
	_ok(KB.key("reset") == KEY_R and KB.key("tips") == KEY_H and KB.key("camera") == KEY_C, "默认 重置 R / 提示 H / 镜头模式 C")
	_ok(KB.ACTIONS.size() == 12, "自定义动作共 12 个")

	# ---------- 左下角键帽条 ----------
	var kh = main._key_hints
	_ok(kh != null and kh.visible, "键鼠模式：左下角键帽条可见")
	var has_k := {}
	var has_space := false
	for tk in kh.tokens:
		if tk.has("k"):
			has_k[String(tk["k"])] = true
		if tk.has("space"):
			has_space = true
	_ok(has_k.has("W") and has_k.has("A") and has_k.has("S") and has_k.has("D"), "键帽条：W A S D 各画成一个键帽")
	_ok(has_k.has("F") and has_k.has("R") and has_k.has("H") and has_k.has("Esc"), "键帽条：F / R / H / Esc 都包在键帽里")
	_ok(has_space and not has_k.has("空格"), "键帽条：跳用「宽空格键帽 + ␣ 符号」而不是写「空格」两个字")
	var labels := []
	for tk in kh.tokens:
		if tk.has("t"):
			labels.append(String(tk["t"]))
	_ok(labels.has("跳/滑翔") and not labels.has("跳"), "键帽条文案：跳 → 跳/滑翔（%s）" % str(labels))
	_ok(not labels.has("（纸人长按滑翔）") and main._help_full_text().find("长按滑翔") < 0, "去掉「（纸人长按滑翔）」")
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	_ok(kh.size.x > 500.0 and kh.position.x < 60.0 and absf(kh.position.y + kh.size.y - (vp.y - 18.0)) < 6.0, "键帽条在画面左下角（x=%.0f y=%.0f 宽 %.0f）" % [kh.position.x, kh.position.y, kh.size.x])
	_ok(kh.position.x + kh.size.x < vp.x - 200.0, "键帽条不压到右下角的「提示」按钮")

	# ---------- 菜单 → 设置 → 操作设置 ----------
	main.toggle_pause()
	await _frames(4)
	main._open_settings()
	await _frames(4)
	var names: Array = []
	var ys := {}
	for ch in main._settings_panel.get_children():
		if ch is Button and not (ch is SwitchBtn2):
			names.append(String((ch as Button).text))
			ys[String((ch as Button).text)] = (ch as Control).position.y
	_ok(names.has("操作设置"), "Esc 菜单 →「设置」里有「操作设置」（%s）" % str(names))
	_ok(ys.get("操作设置", 0.0) > main._pause_fs_btn.position.y and ys.get("操作设置", 0.0) < ys.get("返回", 0.0), "「操作设置」在设置里排在全屏开关下面、「返回」上面（y=%.0f）" % ys.get("操作设置", -1.0))
	main._close_settings()
	await _frames(2)

	# ---------- 打开改键面板 ----------
	main._open_keys_panel()
	await _frames(3)
	_ok(main._keys_panel.visible and not main._pause_panel.visible, "点「操作设置」→ 改键面板打开、菜单面板让位")
	_ok(main._key_btns.size() == 12, "改键面板列出 12 个动作的键位按钮")
	_ok((main._key_btns["jump"] as Button).text == "空格" and (main._key_btns["interact"] as Button).text == "F", "键位按钮上显示当前键名（空格 / F）")

	# ---------- 改键：互动 F → G ----------
	main._begin_rebind("interact")
	await _frames(2)
	_ok(main._rebind_action == "interact" and (main._key_btns["interact"] as Button).text == "按新键…", "点键位按钮 → 等待按新键（按钮显示「按新键…」）")
	main._input(_key(KEY_G))
	await _frames(3)
	_ok(KB.key("interact") == KEY_G and main._rebind_action == "", "按下 G → 互动改成 G")
	_ok((main._key_btns["interact"] as Button).text == "G", "按钮文字跟着变成 G")
	var sig_txt := ""
	for tk in kh.tokens:
		if tk.has("k"):
			sig_txt += String(tk["k"])
	_ok(sig_txt.find("G") >= 0, "左下角键帽条同步：出现了 G 键帽（%s）" % sig_txt)

	# 改键面板收起（否则 _unhandled_input 会当作还在设置里）
	main._close_keys_panel()
	await _frames(3)

	# ---------- 重键对调 ----------
	KB.set_key("interact", KEY_W)
	_ok(KB.key("interact") == KEY_W and KB.key("up") == KEY_G, "把互动改成已被「向上走」占用的 W → 两个动作对调（互动=W、向上走=G）")
	KB.set_key("interact", KEY_F)
	KB.set_key("up", KEY_W)
	_ok(KB.key("interact") == KEY_F and KB.key("up") == KEY_W, "再换回来（互动=F、向上走=W）")

	# ---------- 新键驱动游戏动作 ----------
	KB.set_key("char1", KEY_G)
	main.set_active(2, true)
	await _frames(2)
	main._unhandled_input(_key(KEY_1))
	await _frames(3)
	_ok(main.active_kind == 2, "纸人键改成 G 后，按 1 不再切人（还是木人）")
	main._unhandled_input(_key(KEY_G))
	await _frames(3)
	_ok(main.active_kind == 1, "按新的 G → 切到纸人")
	KB.set_key("char1", KEY_1)

	KB.set_key("camera", KEY_B)
	var m0: int = main.cam_rig.mode
	main._unhandled_input(_key(KEY_B))
	await _frames(3)
	_ok(main.cam_rig.mode != m0, "镜头模式键改成 B → 按 B 能切全局/跟随")
	main._unhandled_input(_key(KEY_B))
	KB.set_key("camera", KEY_C)

	# ---------- Esc 取消改键 ----------
	main._open_keys_panel()
	await _frames(2)
	main._begin_rebind("reset")
	main._input(_key(KEY_ESCAPE))
	await _frames(2)
	_ok(main._rebind_action == "" and KB.key("reset") == KEY_R, "改键时按 Esc → 取消，键位不变")

	# ---------- 改键面板开着时 Esc 回菜单（不触发游戏动作）----------
	var tip0: bool = main.tips_open
	main._unhandled_input(_key(KEY_ESCAPE))
	await _frames(3)
	_ok(not main._keys_open and main._pause_panel.visible and main.tips_open == tip0, "改键面板开着时按 Esc → 回到菜单面板，不弹提示面板")

	# ---------- 恢复默认 ----------
	main._keys_defaults()
	await _frames(3)
	_ok(KB.key("interact") == KEY_F and KB.key("char1") == KEY_1 and KB.key("camera") == KEY_C, "「恢复默认」→ 全部回默认键位")
	_ok(main._keys_hint_lbl.text.begins_with("已恢复默认"), "面板提示行说已恢复默认")

	# ---------- 存档到本机 + 重新读取 ----------
	KB.set_key("tips", KEY_T)
	KB.save()
	KB._keys = {}
	_ok(KB.key("tips") == KEY_T, "改键写到 user://controls.cfg，重读后还在（tips = T）")
	KB.reset_all()
	KB._keys = {}
	_ok(KB.key("tips") == KEY_H, "reset_all 之后重读 = 默认 H")

	# ---------- 改键后提示牌仍按「玩法键」收 ----------
	KB.set_key("interact", KEY_G)
	main.goto_level(1)
	await _frames(6)
	main._toast("测试提示牌")
	await _frames(2)
	main._toast_tick(0.4)
	main._input(_key(KEY_G))
	_ok(main._toast_fade > 0.0, "改键后，新键 G（互动）仍算「下一个动作」→ 提示牌淡出")
	main._toast_tick(0.4)
	main._toast("再测")
	await _frames(2)
	main._toast_tick(0.4)
	main._input(_key(KEY_F))
	_ok(main._toast_fade <= 0.0, "旧键 F 已经是普通键 → 不再收提示牌")

	# ---------- 字形 ----------
	var bad := {}
	var probe: String = String(main._help_full_text())
	for a in KB.ACTIONS:
		probe += String(a["name"]) + KB.key_name(int(a["default"]))
	for kc in [KEY_ESCAPE, KEY_TAB, KEY_ENTER, KEY_BACKSPACE, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE]:
		probe += KB.key_name(kc)
	for i in probe.length():
		var c: int = probe.unicode_at(i)
		if c > 0x7F and not main._font.has_char(c):
			bad[probe.substr(i, 1)] = true
	_ok(bad.size() == 0, "键位文案里的汉字/键名都在字体里：%s" % str(bad.keys()))

	# ---------- 收尾：恢复默认、删掉测试写的文件 ----------
	KB.reset_all()
	KB._keys = {}
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KB.PATH))
	main._close_keys_panel()
	main.toggle_pause()
	print("Total: %d, Failures: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
