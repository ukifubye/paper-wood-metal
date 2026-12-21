extends Button
## 菜单最底下那个「全屏显示」大开关：文字 + 自绘的滑动开关（轨道 + 滑块）。
## 为什么不用 CheckButton：它的勾选框图标是主题固定的小图，手机 0.66 倍缩放后只有十几像素，看不清。
## 这里整块自己画：触屏字号 36、轨道 96×52、滑块直径 44 —— 不放大一眼也能看到当前是开还是关。

signal switched(on: bool)

var font: Font = null
var label := "全屏显示"
var on: bool = false
var fsize: int = 36
var track_w: float = 96.0
var track_h: float = 52.0
var text_col := Color(1.0, 0.90, 0.70)

func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	text = ""
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	flat = true
	for sn in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxEmpty.new()
		add_theme_stylebox_override(sn, sb)

func set_on_no_signal(v: bool) -> void:
	if v == on:
		return
	on = v
	queue_redraw()

func _pressed() -> void:
	on = not on
	queue_redraw()
	switched.emit(on)

func _draw() -> void:
	if font == null:
		return
	var cy: float = size.y * 0.5
	draw_string(font, Vector2(6.0, cy + float(fsize) * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, text_col)
	var r := Rect2(size.x - 8.0 - track_w, cy - track_h * 0.5, track_w, track_h)
	# 轨道
	var tr := StyleBoxFlat.new()
	tr.bg_color = Color(0.93, 0.45, 0.22) if on else Color(0.28, 0.21, 0.13, 0.96)
	tr.border_color = Color(1.0, 0.90, 0.72, 0.85) if on else Color(0.62, 0.52, 0.38, 0.75)
	tr.set_border_width_all(2)
	tr.set_corner_radius_all(int(track_h * 0.5))
	draw_style_box(tr, r)
	# 滑块（白圆）+ 一点底影
	var kr: float = track_h * 0.5 - 5.0
	var kx: float = (r.end.x - track_h * 0.5) if on else (r.position.x + track_h * 0.5)
	var kc := Vector2(kx, cy + 1.5)
	draw_circle(kc, kr + 1.5, Color(0.0, 0.0, 0.0, 0.30))
	draw_circle(kc - Vector2(0.0, 1.5), kr, Color(1.0, 0.97, 0.91))
	# 开的时候滑块上画一个小对勾（更一眼能看出「开」）
	if on:
		var c2 := kc - Vector2(0.0, 1.5)
		draw_polyline(PackedVector2Array([
			c2 + Vector2(-kr * 0.42, 0.0), c2 + Vector2(-kr * 0.10, kr * 0.34), c2 + Vector2(kr * 0.46, -kr * 0.36),
		]), Color(0.20, 0.13, 0.07), 2.6, true)
