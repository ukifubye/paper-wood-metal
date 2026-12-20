extends Control
## 左上角「角色栏」（桌面键鼠模式；自绘，不用字体符号）
##
##   ┌ 1 ┐ ┌ 2 ┐ ┌ 3 ┐     ← 键帽数字 = 按 1 / 2 / 3 切换；鼠标点卡片也能切
##   │图标│ │图标│ │图标│
##   │纸人│ │木人│ │金属人│
##   └───┘ └───┘ └───┘
##   当前角色那张：纸色亮底 + 橙边 + 右上「当前」标签 + 天性一行（滑翔·钻缝…）；另外两张压暗、没有标签
##   底部一条：按 1 / 2 / 3 切换角色 · 跟随镜头 · 静音

signal picked(kind: int)

const NAMES := {1: "纸人", 2: "木人", 3: "金属人"}
const TRAITS := {1: "滑翔 · 钻缝", 2: "生长 · 绝缘", 3: "导电 · 压重"}
const CARD_W := 118.0
const CARD_H := 94.0
const GAP := 10.0
const HINT_H := 26.0

var font: Font = null
var active := 1
var status := ""
var hint := "按 1 / 2 / 3 切换角色"

var _sb_card_on: StyleBoxFlat
var _sb_card_off: StyleBoxFlat
var _sb_pill: StyleBoxFlat
var _sb_badge: StyleBoxFlat

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(CARD_W * 3.0 + GAP * 2.0 + 6.0, CARD_H + 8.0 + HINT_H)
	size = custom_minimum_size
	_sb_card_on = _sb(Color(0.985, 0.93, 0.80, 0.97), Color(0.93, 0.45, 0.22), 13, 2.5)
	_sb_card_off = _sb(Color(0.15, 0.105, 0.06, 0.80), Color(0.50, 0.39, 0.26, 0.85), 13, 1.5)
	_sb_pill = _sb(Color(0.13, 0.09, 0.05, 0.62), Color(0.62, 0.47, 0.28, 0.55), 13, 1.0)
	_sb_badge = _sb(Color(0.93, 0.45, 0.22), Color(0.93, 0.45, 0.22), 10, 0)

func _sb(bg: Color, border: Color, r: int, bw: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(r)
	return s

func set_active(k: int) -> void:
	if k == active:
		return
	active = k
	queue_redraw()

func set_status(s: String) -> void:
	if s == status:
		return
	status = s
	queue_redraw()

func set_hint(s: String) -> void:
	if s == hint:
		return
	hint = s
	queue_redraw()

func _card_rect(i: int, on: bool) -> Rect2:
	var x: float = 3.0 + float(i) * (CARD_W + GAP)
	if on:
		return Rect2(x - 3.0, 0.0, CARD_W + 6.0, CARD_H + 6.0)
	return Rect2(x + 3.0, 7.0, CARD_W - 6.0, CARD_H - 8.0)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			for i in 3:
				if _card_rect(i, (i + 1) == active).has_point(mb.position):
					picked.emit(i + 1)
					accept_event()
					return

func _draw() -> void:
	if font == null:
		return
	for i in 3:
		_draw_card(i + 1, _card_rect(i, (i + 1) == active), (i + 1) == active)
	_draw_hint()

func _draw_card(k: int, r: Rect2, on: bool) -> void:
	draw_style_box(_sb_card_on if on else _sb_card_off, r)
	var ink: Color = Color(0.26, 0.17, 0.10, 0.95) if on else Color(0.93, 0.86, 0.72, 0.80)
	var body: Color = (Color(0.30, 0.20, 0.12) if on else Color(0.86, 0.78, 0.62, 0.80))
	var fs_name: int = 18 if on else 15
	var name_y: float = r.position.y + (r.size.y - 22.0 if on else r.size.y - 16.0)
	# —— 键帽数字（1 / 2 / 3）——
	var key := Rect2(r.position.x + 9.0, r.position.y + 9.0, 24.0, 24.0)
	# 当前那张：深色键帽 + 亮数字（像真的键盘键）；另外两张：淡键帽 + 淡数字
	var kb: StyleBoxFlat = _sb(Color(0.30, 0.20, 0.12, 0.95) if on else Color(0.95, 0.88, 0.72, 0.20), Color(0, 0, 0, 0), 7, 0)
	draw_style_box(kb, key)
	var kink: Color = Color(1.0, 0.95, 0.85) if on else Color(0.95, 0.88, 0.72, 0.80)
	draw_string(font, Vector2(key.position.x, key.position.y + 17.5), str(k), HORIZONTAL_ALIGNMENT_CENTER, key.size.x, 14, kink)
	# —— 图标 ——
	var c := Vector2(r.position.x + r.size.x * 0.5, r.position.y + (r.size.y * 0.44 if on else r.size.y * 0.46))
	_draw_icon(k, c, on, body, ink)
	# —— 名字 ——
	draw_string(font, Vector2(r.position.x, name_y), String(NAMES[k]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs_name, ink)
	# —— 天性（只有当前角色看得到）——
	if on:
		draw_string(font, Vector2(r.position.x, r.position.y + r.size.y - 8.0), String(TRAITS[k]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, Color(0.26, 0.17, 0.10, 0.72))
		# —— 「当前」标签 ——
		var bw := 42.0
		var bh := 20.0
		var b := Rect2(r.position.x + r.size.x - bw - 8.0, r.position.y + 8.0, bw, bh)
		draw_style_box(_sb_badge, b)
		draw_string(font, Vector2(b.position.x, b.position.y + 14.5), "当前", HORIZONTAL_ALIGNMENT_CENTER, bw, 11, Color(1.0, 0.96, 0.88))

func _draw_icon(kind: int, c: Vector2, on: bool, body: Color, ink: Color) -> void:
	var s: float = 1.0 if on else 0.86
	match kind:
		1:  # 纸：带折角的纸片 + 两条折痕
			var pts := PackedVector2Array([
				c + Vector2(-11, -12) * s, c + Vector2(4, -12) * s, c + Vector2(11, -5) * s,
				c + Vector2(11, 12) * s, c + Vector2(-11, 12) * s,
			])
			draw_colored_polygon(pts, body)
			draw_polyline(PackedVector2Array([c + Vector2(4, -12) * s, c + Vector2(4, -5) * s, c + Vector2(11, -5) * s]), ink, 1.6, true)
			draw_line(c + Vector2(-6, 2) * s, c + Vector2(6, 2) * s, ink, 1.4, true)
			draw_line(c + Vector2(-6, 7) * s, c + Vector2(2, 7) * s, ink, 1.4, true)
			if not on:
				draw_polyline(PackedVector2Array([c + Vector2(-11, -12) * s, c + Vector2(11, -5) * s]), ink, 1.0, true)
		2:  # 木：年轮圆片
			draw_circle(c, 13.0 * s, body)
			draw_arc(c, 9.2 * s, 0.0, TAU, 24, ink, 1.6, true)
			draw_arc(c, 5.2 * s, 0.0, TAU, 18, ink, 1.6, true)
			draw_line(c + Vector2(0.5, -0.5) * s, c + Vector2(7.5, -8.5) * s, ink, 1.6, true)
		3:  # 金属：六角螺母 + 中孔
			var hexa := PackedVector2Array()
			for i in 6:
				var a: float = PI / 6.0 + float(i) * PI / 3.0
				hexa.append(c + Vector2(cos(a), sin(a)) * 13.5 * s)
			draw_colored_polygon(hexa, body)
			draw_circle(c, 5.0 * s, Color(0.985, 0.93, 0.80, 0.97) if on else Color(0.12, 0.09, 0.05, 0.92))
			draw_polyline(hexa, ink, 1.5, true)

func _draw_hint() -> void:
	var txt: String = hint + ("　·　" + status if status != "" else "")
	var fs: int = 13
	var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var y: float = CARD_H + 8.0
	var r := Rect2(0.0, y, tw + 24.0, HINT_H)
	draw_style_box(_sb_pill, r)
	draw_string(font, Vector2(12.0, y + 18.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.96, 0.90, 0.78, 0.92))
