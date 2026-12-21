extends Control
## 屏幕左下角的键位提示条（自绘）：
##   [W][A][S][D] 移动 · [␣] 跳/滑翔 · [F] 互动 · [R] 重置 · [H] 提示 · [Esc] 菜单 · [F1] 键位/视角
## 每个键画成一块「键盘键帽」（圆角小方块 + 立体底边 + 字），空格键画成一条宽键帽 + ␣ 符号。
## token 由 main 按当前键位生成（改键后调 set_tokens 刷新）：
##   {"k": "W"} 键帽 · {"space": true} 宽空格键 · {"t": "移动"} 说明文字 · {"sep": true} 小圆点分隔

var font: Font = null
var tokens: Array = []
var ink := Color(0.40, 0.30, 0.18)
var key_bg := Color(0.20, 0.14, 0.09, 0.88)
var key_edge := Color(0.07, 0.05, 0.03, 0.92)        # 键帽底下那一层「厚度」
var key_line := Color(0.88, 0.76, 0.52)
var key_fg := Color(1.0, 0.95, 0.84)
var fsize := 15
var key_h := 30.0
var key_fs := 14

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	visible = false

func set_tokens(t: Array) -> void:
	tokens = t
	_refit()

func _cap_w(label: String) -> float:
	if font == null:
		return 30.0
	return maxf(28.0, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, key_fs).x + 18.0)

const SPACE_W := 70.0
const GAP_K := 4.0
const GAP_T := 8.0
const GAP_SEP := 12.0

func _refit() -> void:
	if font == null:
		return
	var x: float = 0.0
	for tk in tokens:
		if tk.has("k"):
			x += _cap_w(String(tk["k"])) + GAP_K
		elif tk.has("space"):
			x += SPACE_W + GAP_K
		elif tk.has("t"):
			x += font.get_string_size(String(tk["t"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x + GAP_T
		elif tk.has("sep"):
			x += GAP_SEP * 2.0
	size = Vector2(x, key_h + 6.0)
	custom_minimum_size = size
	queue_redraw()

func _draw() -> void:
	if font == null:
		return
	var cy: float = key_h * 0.5
	var x: float = 0.0
	for tk in tokens:
		if tk.has("k"):
			var label: String = String(tk["k"])
			var w: float = _cap_w(label)
			_draw_keycap(Rect2(x, 0.0, w, key_h))
			draw_string(font, Vector2(x, cy + float(key_fs) * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER, w, key_fs, key_fg)
			x += w + GAP_K
		elif tk.has("space"):
			var r := Rect2(x, 0.0, SPACE_W, key_h)
			_draw_keycap(r)
			# 空格键的符号 ␣（自己画：一个开口朝上的小方框）
			var sx: float = r.position.x + SPACE_W * 0.5
			var sy: float = cy + 1.0
			draw_polyline(PackedVector2Array([
				Vector2(sx - 11.0, sy - 5.0), Vector2(sx - 11.0, sy + 4.0),
				Vector2(sx + 11.0, sy + 4.0), Vector2(sx + 11.0, sy - 5.0),
			]), key_fg, 2.0, true)
			x += SPACE_W + GAP_K
		elif tk.has("t"):
			var txt: String = String(tk["t"])
			draw_string(font, Vector2(x, cy + float(fsize) * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, ink)
			x += font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x + GAP_T
		elif tk.has("sep"):
			draw_circle(Vector2(x + GAP_SEP, cy), 2.2, Color(ink.r, ink.g, ink.b, 0.75))
			x += GAP_SEP * 2.0

func _draw_keycap(r: Rect2) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = key_edge
	sb.set_corner_radius_all(8)
	draw_style_box(sb, Rect2(r.position.x, r.position.y + 3.0, r.size.x, r.size.y))
	var sb2 := StyleBoxFlat.new()
	sb2.bg_color = key_bg
	sb2.border_color = key_line
	sb2.set_border_width_all(1)
	sb2.border_width_bottom = 3
	sb2.set_corner_radius_all(8)
	draw_style_box(sb2, Rect2(r.position.x, r.position.y, r.size.x, r.size.y - 2.0))
