extends CanvasLayer
## 手机触屏 UI（横屏）。默认隐藏：收到第一个真实触摸 InputEventScreenTouch 才出现
## （桌面键鼠玩家永远看不到这些按钮）；调试用 `godot --path . -- --touch` 或 main._touch.enable(true) 强制打开。
##
##   · 左上：角色切换 —— Paper / Wood / Metal（图标：折角纸片 / 年轮圆片 / 六角螺母）
##   · 左下：浮动摇杆（左半屏按下处＝圆心）→ InputState.move（等价 WASD，相机相对）
##   · 右下：两个圆键，一上一下 ——
##        上：互动（走到能互动的东西旁会亮起；没得做就变灰不可点）——文案固定「互动」，不提示能做什么
##        下：跳（点一下跳；按住不放，或点一下再按住，都能让纸人滑翔）
##   · 右上：镜头（全局/跟随）· 复位 · 提示 · ☰ 菜单
##   · 竖屏 → 整屏「请把手机横过来」；提示面板 / 菜单 / 通关时自动收起按钮
## 右半屏空白处的单指拖动＝转镜头（走 engine 的「触摸模拟鼠标左键」→ camera_rig 已有），双指＝缩放（已有）。

const InputState = preload("res://src/input_state.gd")
const CHAR_LABELS := {1: "Paper", 2: "Wood", 3: "Metal"}

var main: Node = null

var _enabled := false
var _portrait := false
var _ui: Control
var _rotate: Control

var _chips: Dictionary = {}
var _rot_icon: RotIcon
var _rot_title: Label
var _rot_sub: Label
var _rot_vp: Vector2 = Vector2.ZERO
var _tools: Control
var _chip_active := 0

var _stick_zone: Control
var _jump_btn: Button
var _act_btn: Button
var _act_ready := true      # 初值 true：_build() 末尾 _set_act(false) 才会真的落到按钮上
var _cam_btn: Button
var _cam_mode_shown := -1

var _st_on: StyleBoxFlat
var _st_act_glow: StyleBoxFlat
var _st_off: StyleBoxFlat
var _st_jump: StyleBoxFlat
var _st_jump_press: StyleBoxFlat
var _st_tool: StyleBoxFlat
var _st_tool_press: StyleBoxFlat

# ============================================================ 内部控件类

class ToolBtn extends Button:
	## 右上角小按钮：自绘矢量图标 + 文字（图标：相机 / 回转箭头 / 灯泡 / 三条横线）
	var glyph := "cam"
	var label := ""
	var font: Font = null
	var fsize := 15

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		text = ""
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func set_label(t: String) -> void:
		if t == label:
			return
		label = t
		refit()

	func refit() -> void:
		if font == null:
			return
		var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		custom_minimum_size = Vector2(14.0 + 22.0 + 6.0 + tw + 14.0, 46.0)
		size = custom_minimum_size
		queue_redraw()

	func _draw() -> void:
		if font == null:
			return
		var col := Color(1.0, 0.95, 0.84)
		var cy: float = size.y * 0.5
		_draw_icon(Vector2(14.0 + 11.0, cy), col)
		draw_string(font, Vector2(14.0 + 22.0 + 6.0, cy + float(fsize) * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)

	func _draw_icon(c: Vector2, col: Color) -> void:
		var ink := Color(0.20, 0.14, 0.09, 0.9)
		match glyph:
			"cam":
				# 相机：机身 + 镜头圈 + 取景器小凸起
				draw_rect(Rect2(c.x - 10.0, c.y - 5.0, 20.0, 14.0), col, false, 2.0)
				draw_circle(c + Vector2(0.0, 2.0), 4.6, col)
				draw_circle(c + Vector2(0.0, 2.0), 2.0, ink)
				draw_line(c + Vector2(-4.0, -5.0), c + Vector2(4.0, -5.0), col, 2.2, true)
				draw_rect(Rect2(c.x - 4.0, c.y - 7.4, 8.0, 2.6), col)
			"reset":
				# 回转箭头：3/4 弧 + 箭头
				draw_arc(c, 8.0, deg_to_rad(-50.0), deg_to_rad(215.0), 20, col, 2.0, true)
				var a: float = deg_to_rad(-50.0)
				var tip := c + Vector2(cos(a), sin(a)) * 8.0
				draw_colored_polygon(PackedVector2Array([tip + Vector2(-1.0, -5.5), tip + Vector2(5.5, 0.5), tip + Vector2(-3.5, 4.5)]), col)
			"bulb":
				# 灯泡：玻璃泡 + 灯座 + 三道光
				draw_circle(c + Vector2(0.0, -2.0), 6.4, col)
				draw_rect(Rect2(c.x - 3.4, c.y + 4.4, 6.8, 4.6), col)
				draw_line(c + Vector2(-11.0, -9.0), c + Vector2(-8.0, -6.0), col, 1.7, true)
				draw_line(c + Vector2(11.0, -9.0), c + Vector2(8.0, -6.0), col, 1.7, true)
				draw_line(c + Vector2(0.0, -12.5), c + Vector2(0.0, -9.4), col, 1.7, true)
			"menu":
				# 三条横线（汉堡菜单）
				for i in 3:
					var y: float = c.y - 5.5 + float(i) * 5.5
					draw_line(Vector2(c.x - 10.0, y), Vector2(c.x + 10.0, y), col, 2.2, true)


class RotIcon extends Control:
	## 竖屏遮罩里的「竖屏手机 + 旋转箭头」小图标（自绘，跟着视口大小缩放）
	var col := Color(0.98, 0.90, 0.76)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s: float = minf(size.x, size.y)
		var c := size * 0.5
		# 竖着的手机轮廓
		var pw: float = s * 0.30
		var ph: float = s * 0.56
		var r := Rect2(c.x - pw * 0.5, c.y - ph * 0.5, pw, ph)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = col
		sb.set_border_width_all(maxi(2, int(s * 0.035)))
		sb.set_corner_radius_all(int(s * 0.07))
		draw_style_box(sb, r)
		# 听筒 / 主页键
		draw_line(Vector2(c.x - pw * 0.14, r.position.y + ph * 0.10), Vector2(c.x + pw * 0.14, r.position.y + ph * 0.10), col, maxf(2.0, s * 0.03), true)
		draw_circle(Vector2(c.x, r.end.y - ph * 0.11), s * 0.035, col)
		# 旋转箭头（绕着手机右上方向右转 90°）
		var rad: float = s * 0.40
		var w: float = maxf(2.5, s * 0.045)
		draw_arc(c, rad, deg_to_rad(-155.0), deg_to_rad(-25.0), 28, col, w, true)
		var a: Vector2 = c + Vector2(cos(deg_to_rad(-25.0)), sin(deg_to_rad(-25.0))) * rad
		draw_colored_polygon(PackedVector2Array([
			a + Vector2(-s * 0.10, -s * 0.02), a + Vector2(s * 0.06, -s * 0.01), a + Vector2(-s * 0.01, s * 0.11),
		]), col)

class StickZone extends Control:
	signal moved(v: Vector2)
	const RADIUS := 74.0
	var base: Panel
	var knob: Panel
	var _idx := -1
	var _origin := Vector2.ZERO

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		base = _ring(148.0, Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.42))
		knob = _ring(62.0, Color(1.0, 0.93, 0.82, 0.92), Color(0.98, 0.55, 0.26, 0.95))
		base.visible = false
		knob.visible = false

	func _ring(d: float, bg: Color, border: Color) -> Panel:
		var p := Panel.new()
		p.size = Vector2(d, d)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.border_color = border
		s.set_border_width_all(2)
		s.set_corner_radius_all(int(d))
		p.add_theme_stylebox_override("panel", s)
		add_child(p)
		return p

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			var t := e as InputEventScreenTouch
			if t.pressed and _idx == -1:
				_start(t.index, t.position)
			elif not t.pressed and t.index == _idx:
				_end()
			accept_event()
		elif e is InputEventScreenDrag:
			var d := e as InputEventScreenDrag
			if _idx != -1 and d.index == _idx:
				_aim(d.position)
				accept_event()
		elif e is InputEventMouseButton:
			var mb := e as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed and _idx == -1:
					_start(0, mb.position)
				elif not mb.pressed and _idx == 0:
					_end()
				accept_event()
		elif e is InputEventMouseMotion:
			var mm := e as InputEventMouseMotion
			if _idx == 0 and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
				_aim(mm.position)
				accept_event()

	func _start(idx: int, pos: Vector2) -> void:
		_idx = idx
		_origin = pos
		base.position = pos - Vector2(RADIUS, RADIUS)
		knob.position = pos - knob.size * 0.5
		base.visible = true
		knob.visible = true
		moved.emit(Vector2.ZERO)

	func _aim(pos: Vector2) -> void:
		var d: Vector2 = pos - _origin
		var r: float = RADIUS * 0.9
		var l: float = d.length()
		var cl: Vector2 = d
		if l > r:
			cl = d / l * r
		knob.position = _origin + cl - knob.size * 0.5
		var v: Vector2 = cl / r
		if v.length() < 0.18:
			v = Vector2.ZERO
		moved.emit(v)

	func _end() -> void:
		_idx = -1
		base.visible = false
		knob.visible = false
		moved.emit(Vector2.ZERO)

	func cancel() -> void:
		if _idx != -1:
			_end()


class Chip extends Button:
	## 角色小方块：自定义绘制图标 + 英文名（Paper / Wood / Metal）
	var kind := 1
	var on := false
	var font: Font = null
	var caption := ""

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		text = ""
		custom_minimum_size = Vector2(84, 74)

	func _draw() -> void:
		if font == null:
			return
		var w: float = size.x
		var h: float = size.y
		var col: Color = Color(0.99, 0.94, 0.84) if on else Color(0.88, 0.80, 0.66, 0.86)
		var ink: Color = Color(0.30, 0.20, 0.12, 0.85 if on else 0.55)
		var cx: float = w * 0.5
		var cy: float = h * (0.45 if on else 0.40)
		var sc: float = 0.92 if on else 1.0          # 当前那张稍微缩一点，给右上角「当前」标签让位置
		match kind:
			1:  # 纸：一张带折角的纸片 + 两条折痕
				var pts := PackedVector2Array([
					Vector2(cx - 11 * sc, cy - 12 * sc), Vector2(cx + 4 * sc, cy - 12 * sc), Vector2(cx + 11 * sc, cy - 5 * sc),
					Vector2(cx + 11 * sc, cy + 12 * sc), Vector2(cx - 11 * sc, cy + 12 * sc),
				])
				draw_colored_polygon(pts, col)
				draw_polyline(PackedVector2Array([Vector2(cx + 4 * sc, cy - 12 * sc), Vector2(cx + 4 * sc, cy - 5 * sc), Vector2(cx + 11 * sc, cy - 5 * sc)]), ink, 1.6, true)
				draw_line(Vector2(cx - 6 * sc, cy + 1 * sc), Vector2(cx + 6 * sc, cy + 1 * sc), ink, 1.4, true)
				draw_line(Vector2(cx - 6 * sc, cy + 6 * sc), Vector2(cx + 2 * sc, cy + 6 * sc), ink, 1.4, true)
			2:  # 木：年轮圆片
				draw_circle(Vector2(cx, cy), 13.0 * sc, col)
				draw_arc(Vector2(cx, cy), 9.2 * sc, 0.0, TAU, 24, ink, 1.6, true)
				draw_arc(Vector2(cx, cy), 5.2 * sc, 0.0, TAU, 18, ink, 1.6, true)
				draw_line(Vector2(cx + 0.5 * sc, cy - 0.5 * sc), Vector2(cx + 7.5 * sc, cy - 8.5 * sc), ink, 1.6, true)
			3:  # 金属：六角螺母 + 中孔
				var hexa := PackedVector2Array()
				for i in 6:
					var a: float = PI / 6.0 + float(i) * PI / 3.0
					hexa.append(Vector2(cx + cos(a) * 13.5 * sc, cy + sin(a) * 13.5 * sc))
				draw_colored_polygon(hexa, col)
				draw_circle(Vector2(cx, cy), 5.0 * sc, Color(0.24, 0.20, 0.16, 0.92))
				draw_polyline(hexa, ink, 1.5, true)
		draw_string(font, Vector2(0, h - 11), caption, HORIZONTAL_ALIGNMENT_CENTER, w, 14, col)
		if on:
			# 当前角色：右上角一个橙底「当前」小标签（和桌面左上角色栏同一套语言）
			var bw := 28.0
			var bh := 14.0
			var br := Rect2(w - bw - 4.0, 4.0, bw, bh)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.93, 0.45, 0.22)
			sb.set_corner_radius_all(7)
			draw_style_box(sb, br)
			draw_string(font, Vector2(br.position.x, br.position.y + 10.6), "当前", HORIZONTAL_ALIGNMENT_CENTER, bw, 9, Color(1.0, 0.96, 0.88))

# ============================================================ 构建

func _ready() -> void:
	layer = 20
	visible = false
	_build()
	set_process(true)
	# 手机/平板：开局直接显示（不用等第一次触摸）。桌面浏览器 is_touchscreen_available() 为 false → 永远不显示。
	if DisplayServer.is_touchscreen_available() or OS.get_cmdline_user_args().has("--touch"):
		enable(true)

func _rrect(bg: Color, border: Color, radius: int, bw: int = 2, margin: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s

func _font() -> Font:
	return main._font if main != null and main._font != null else ThemeDB.fallback_font

func _full_rect(p: Control) -> void:
	p.anchor_left = 0.0
	p.anchor_top = 0.0
	p.anchor_right = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = 0.0
	p.offset_top = 0.0
	p.offset_right = 0.0
	p.offset_bottom = 0.0

func _build() -> void:
	# ---- 竖屏遮罩 ----
	_rotate = Control.new()
	_rotate.name = "RotateMask"
	_full_rect(_rotate)
	_rotate.visible = false
	add_child(_rotate)
	var mask := ColorRect.new()
	mask.color = Color(0.06, 0.05, 0.04, 0.94)
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_rect(mask)
	_rotate.add_child(mask)
	var cc := CenterContainer.new()
	_full_rect(cc)
	_rotate.add_child(cc)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 14)
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(rv)
	_rot_icon = RotIcon.new()
	rv.add_child(_rot_icon)
	_rot_title = Label.new()
	_rot_title.text = "请把手机横过来"
	_rot_title.add_theme_font_override("font", _font())
	_rot_title.add_theme_color_override("font_color", Color(1.0, 0.95, 0.84))
	_rot_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(_rot_title)
	_rot_sub = Label.new()
	_rot_sub.text = "这个游戏的画面是横屏的"
	_rot_sub.add_theme_font_override("font", _font())
	_rot_sub.add_theme_color_override("font_color", Color(0.82, 0.72, 0.56))
	_rot_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(_rot_sub)
	_fit_rotate_text(get_viewport().get_visible_rect().size)

	# ---- 棋盘层 ----
	_ui = Control.new()
	_ui.name = "Ui"
	_full_rect(_ui)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)

	# 摇杆区：左半屏（放在最底层，按钮都在它上面）
	_stick_zone = StickZone.new()
	_stick_zone.name = "StickZone"
	_stick_zone.anchor_left = 0.0
	_stick_zone.anchor_top = 0.26
	_stick_zone.anchor_right = 0.46
	_stick_zone.anchor_bottom = 1.0
	_stick_zone.offset_left = 0.0
	_stick_zone.offset_top = 0.0
	_stick_zone.offset_right = 0.0
	_stick_zone.offset_bottom = 0.0
	_ui.add_child(_stick_zone)
	_stick_zone.moved.connect(_on_stick)

	# 左上：角色切换 Paper / Wood / Metal
	var chips := HBoxContainer.new()
	chips.name = "Chars"
	chips.position = Vector2(18, 14)
	chips.add_theme_constant_override("separation", 8)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(chips)
	for k in [1, 2, 3]:
		var c := Chip.new()
		c.name = "Chip%d" % k
		c.kind = k
		c.caption = String(CHAR_LABELS[k])
		c.font = _font()
		c.add_theme_stylebox_override("normal", _chip_style(false))
		c.add_theme_stylebox_override("hover", _chip_style(false))
		c.add_theme_stylebox_override("pressed", _chip_style(true))
		c.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		c.pressed.connect(_on_chip.bind(k))
		chips.add_child(c)
		_chips[k] = c

	# 右上：镜头 / 复位 / 提示 / ☰
	_st_tool = _rrect(Color(0.20, 0.14, 0.09, 0.62), Color(0.80, 0.68, 0.46, 0.55), 12, 1, 8)
	_st_tool_press = _rrect(Color(0.50, 0.32, 0.15, 0.85), Color(0.95, 0.80, 0.55, 0.9), 12, 1, 8)
	var tools := HBoxContainer.new()
	tools.name = "Tools"
	tools.anchor_left = 1.0
	tools.anchor_top = 0.0
	tools.anchor_right = 1.0
	tools.anchor_bottom = 0.0
	tools.offset_left = -420.0
	tools.offset_top = 14.0
	tools.offset_right = -18.0
	tools.offset_bottom = 62.0
	tools.alignment = BoxContainer.ALIGNMENT_END
	tools.add_theme_constant_override("separation", 6)
	tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(tools)
	_tools = tools
	_cam_btn = _tool_btn("cam", "全局", _on_cam)
	tools.add_child(_cam_btn)
	tools.add_child(_tool_btn("reset", "复位", _on_reset))
	tools.add_child(_tool_btn("bulb", "提示", _on_tips))
	tools.add_child(_tool_btn("menu", "菜单", _on_menu))

	# 右下：互动（上）+ 跳（下）两个圆
	_st_jump = _rrect(Color(0.97, 0.64, 0.36, 0.92), Color(1.0, 0.92, 0.78, 0.95), 62, 3, 0)
	_st_jump_press = _rrect(Color(0.86, 0.50, 0.24, 0.98), Color(1.0, 0.94, 0.82, 1.0), 62, 3, 0)
	_st_on = _rrect(Color(0.97, 0.64, 0.36, 0.95), Color(1.0, 0.92, 0.78, 0.95), 48, 3, 2)
	_st_off = _rrect(Color(0.16, 0.12, 0.09, 0.45), Color(0.80, 0.70, 0.55, 0.28), 48, 2, 2)
	# 互动可用 → 发光高亮（亮金键面 + 外圈光晕，呼吸脉动在 _process 里改 shadow）
	_st_act_glow = _rrect(Color(1.0, 0.74, 0.32, 1.0), Color(1.0, 0.98, 0.86, 1.0), 48, 4, 2)
	_st_act_glow.shadow_color = Color(1.0, 0.78, 0.30, 0.55)
	_st_act_glow.shadow_size = 10

	var col := VBoxContainer.new()
	col.name = "Acts"
	col.anchor_left = 1.0
	col.anchor_top = 1.0
	col.anchor_right = 1.0
	col.anchor_bottom = 1.0
	col.offset_left = -22.0 - 124.0
	col.offset_top = -22.0 - 234.0
	col.offset_right = -22.0
	col.offset_bottom = -22.0
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 14)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(col)

	_act_btn = Button.new()
	_act_btn.name = "ActBtn"
	_act_btn.focus_mode = Control.FOCUS_NONE
	_act_btn.custom_minimum_size = Vector2(96, 96)
	_act_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_act_btn.add_theme_font_override("font", _font())
	_act_btn.add_theme_font_size_override("font_size", 20)
	_act_btn.add_theme_color_override("font_color", Color(0.20, 0.11, 0.04))
	_act_btn.add_theme_color_override("font_hover_color", Color(0.20, 0.11, 0.04))
	_act_btn.add_theme_color_override("font_pressed_color", Color(0.20, 0.11, 0.04))
	_act_btn.add_theme_color_override("font_disabled_color", Color(0.85, 0.78, 0.66, 0.40))
	_act_btn.add_theme_stylebox_override("normal", _st_on)
	_act_btn.add_theme_stylebox_override("hover", _st_on)
	_act_btn.add_theme_stylebox_override("pressed", _st_jump_press)
	_act_btn.add_theme_stylebox_override("disabled", _st_off)
	_act_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_act_btn.pressed.connect(_on_act)
	col.add_child(_act_btn)

	_jump_btn = Button.new()
	_jump_btn.name = "JumpBtn"
	_jump_btn.text = "跳/滑翔"
	_jump_btn.focus_mode = Control.FOCUS_NONE
	_jump_btn.custom_minimum_size = Vector2(124, 124)
	_jump_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_jump_btn.add_theme_font_override("font", _font())
	_jump_btn.add_theme_font_size_override("font_size", 21)
	_jump_btn.add_theme_color_override("font_color", Color(0.20, 0.11, 0.04))
	_jump_btn.add_theme_color_override("font_hover_color", Color(0.20, 0.11, 0.04))
	_jump_btn.add_theme_color_override("font_pressed_color", Color(0.20, 0.11, 0.04))
	_jump_btn.add_theme_stylebox_override("normal", _st_jump)
	_jump_btn.add_theme_stylebox_override("hover", _st_jump)
	_jump_btn.add_theme_stylebox_override("pressed", _st_jump_press)
	_jump_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_jump_btn.button_down.connect(_on_jump_down)
	_jump_btn.button_up.connect(_on_jump_up)
	col.add_child(_jump_btn)
	var jsub := Label.new()
	jsub.name = "Sub"
	jsub.text = "按住滑翔"
	jsub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	jsub.add_theme_font_override("font", _font())
	jsub.add_theme_font_size_override("font_size", 11)
	jsub.add_theme_color_override("font_color", Color(0.24, 0.13, 0.05, 0.78))
	jsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jsub.anchor_left = 0.0
	jsub.anchor_right = 1.0
	jsub.anchor_top = 1.0
	jsub.anchor_bottom = 1.0
	jsub.offset_top = -34.0
	jsub.offset_bottom = -14.0
	_jump_btn.add_child(jsub)

	_set_act(false)

func _chip_style(on: bool) -> StyleBoxFlat:
	if on:
		return _rrect(Color(0.78, 0.42, 0.20, 0.96), Color(1.0, 0.86, 0.62, 0.95), 16, 2, 0)
	return _rrect(Color(0.22, 0.16, 0.11, 0.72), Color(0.62, 0.50, 0.34, 0.60), 16, 1, 0)

func _tool_btn(icon: String, txt: String, cb: Callable) -> Button:
	var b := ToolBtn.new()
	b.glyph = icon
	b.label = txt
	b.font = _font()
	b.fsize = 15
	b.add_theme_stylebox_override("normal", _st_tool)
	b.add_theme_stylebox_override("hover", _st_tool)
	b.add_theme_stylebox_override("pressed", _st_tool_press)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(cb)
	b.refit()
	return b

# ============================================================ 开关 / 每帧

func enable(on: bool = true) -> void:
	_enabled = on
	visible = on
	if main != null:
		main.set_touch_mode(on)
	if not on:
		_reset_inputs()

func _input(event: InputEvent) -> void:
	if _enabled:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		enable(true)

func is_portrait(vp: Vector2) -> bool:
	return vp.y > vp.x * 1.02

func _is_portrait() -> bool:
	return is_portrait(get_viewport().get_visible_rect().size)

func _process(_dt: float) -> void:
	if not _enabled or main == null:
		return
	var portrait: bool = _is_portrait()
	if portrait != _portrait:
		_portrait = portrait
		_rotate.visible = portrait
	if portrait:
		_fit_rotate_text(get_viewport().get_visible_rect().size)
	var hide_ui: bool = portrait or main.pause_open or main.tips_open or main.won
	if _ui.visible == hide_ui:
		_ui.visible = not hide_ui
		if hide_ui:
			_reset_inputs()
	# 互动键：有动作 → 发光高亮；没动作 → 灰不可点。（只亮/灰，不写动作名：不剥夺探索）
	_set_act(main.context_action() != "")
	_pulse_act_glow()
	# 当前角色高亮
	var k: int = int(main.active_kind)
	if k != _chip_active:
		_chip_active = k
		for key in _chips:
			var c: Chip = _chips[key]
			c.on = (key == k)
			c.add_theme_stylebox_override("normal", _chip_style(c.on))
			c.add_theme_stylebox_override("hover", _chip_style(c.on))
			c.queue_redraw()
	# 镜头按钮文字跟着模式走
	var m: int = int(main.cam_rig.mode) if main.cam_rig != null else 0
	if m != _cam_mode_shown:
		_cam_mode_shown = m
		(_cam_btn as ToolBtn).set_label("跟随" if m == 1 else "全局")

## 这个屏幕点是不是落在触屏 UI 控件上？（摇杆 / 角色块 / 互动·跳 / 右上工具键 / 面板）
## 镜头手势（单指转镜头、双指平移缩放）只从「没被 UI 占的区域」起手，免得点按钮时顺手转镜头。
func ui_owns(pos: Vector2) -> bool:
	if not _enabled or not visible:
		return false
	if _rotate.visible:
		return true
	if main != null and (main.pause_open or main.tips_open or main.won):
		return true
	if not _ui.visible:
		return false
	for key in _chips:
		var c: Control = _chips[key]
		if c.visible and c.get_global_rect().has_point(pos):
			return true
	if _tools != null:
		for ch in _tools.get_children():
			if ch is Control and (ch as Control).visible and (ch as Control).get_global_rect().has_point(pos):
				return true
	for b in [_act_btn, _jump_btn]:
		if b != null and b.visible and (b as Control).get_global_rect().has_point(pos):
			return true
	if _stick_zone != null and _stick_zone.visible and _stick_zone.get_global_rect().has_point(pos):
		return true
	return false

## 竖屏遮罩的字号：按画布宽度算（竖屏时画布是 1280 宽被缩到手机屏宽，固定 34 号字只剩 ~10 px）。
## 标题 ≈ 画布宽 8.5%（390 宽的手机上约 33 CSS px）、副标题 4.5%、图标 26%。
func _fit_rotate_text(vp: Vector2) -> void:
	if _rot_title == null:
		return
	if vp.is_equal_approx(_rot_vp):
		return
	_rot_vp = vp
	var w: float = maxf(vp.x, 640.0)
	var tfs: int = int(clampf(w * 0.085, 64.0, 220.0))
	var sfs: int = int(clampf(w * 0.045, 36.0, 120.0))
	_rot_title.add_theme_font_size_override("font_size", tfs)
	_rot_sub.add_theme_font_size_override("font_size", sfs)
	var isz: float = clampf(w * 0.24, 180.0, 560.0)
	if _rot_icon != null:
		_rot_icon.custom_minimum_size = Vector2(isz, isz)
		_rot_icon.size = Vector2(isz, isz)

func _set_act(ready: bool) -> void:
	if ready == _act_ready:
		return
	_act_ready = ready
	if _act_btn == null:
		return
	_act_btn.disabled = not ready
	_act_btn.text = "互动"
	# 可用：发光高亮（呼吸）；不可用：灰
	_act_btn.add_theme_stylebox_override("normal", _st_act_glow if ready else _st_off)
	_act_btn.add_theme_stylebox_override("hover", _st_act_glow if ready else _st_off)
	_act_btn.add_theme_color_override("font_color", Color(0.22, 0.10, 0.02) if ready else Color(0.85, 0.78, 0.66, 0.40))
	_act_btn.add_theme_color_override("font_focus_color", Color(0.22, 0.10, 0.02) if ready else Color(0.85, 0.78, 0.66, 0.40))
	_act_btn.queue_redraw()
	if not ready and _st_act_glow != null:
		_st_act_glow.shadow_size = 10
		_st_act_glow.shadow_color = Color(1.0, 0.78, 0.30, 0.55)

## 互动键「发光」的呼吸脉动（只改 stylebox 的 shadow，开销很小）
func _pulse_act_glow() -> void:
	if _act_btn == null or _st_act_glow == null or not _act_ready:
		return
	var p: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.0052)
	_st_act_glow.shadow_size = int(round(8.0 + 12.0 * p))
	_st_act_glow.shadow_color = Color(1.0, 0.78, 0.30, 0.28 + 0.50 * p)
	_st_act_glow.bg_color = Color(1.0, 0.72, 0.30, 1.0).lerp(Color(1.0, 0.86, 0.46, 1.0), p)
	_act_btn.queue_redraw()

func _reset_inputs() -> void:
	InputState.reset()
	if _stick_zone != null and _stick_zone.has_method("cancel"):
		_stick_zone.cancel()

# ============================================================ 回调

func _on_stick(v: Vector2) -> void:
	InputState.move = v

func _on_chip(k: int) -> void:
	InputState.poke()
	if main != null:
		main.set_active(k)

func _on_act() -> void:
	InputState.poke()
	if main != null:
		main.try_interact()

func _on_jump_down() -> void:
	InputState.poke()
	InputState.jump_held = true

func _on_jump_up() -> void:
	InputState.jump_held = false

func _on_cam() -> void:
	if main != null and main.cam_rig != null:
		main.cam_rig.toggle_mode()

func _on_reset() -> void:
	if main != null and main.cam_rig != null:
		main.cam_rig.reset_view()

func _on_tips() -> void:
	if main != null:
		main.toggle_tips()

func _on_menu() -> void:
	if main != null:
		main.toggle_pause()
