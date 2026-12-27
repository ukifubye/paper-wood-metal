extends Node
## 轨道相机（手感照搬 Magic_Machines 的 camera_rig：目标点 + yaw + 俯仰 + 距离，指数阻尼、帧率无关）
##
## 操作（与 Magic_Machines 同一套习惯）：
##   - Q 按住 = 持续逆时针旋转；E 按住 = 持续顺时针旋转（120°/s，平滑连转；Tab 同为顺时针别名）
##   - 左键按住拖动：横向 = 旋转 yaw；纵向 = 调俯仰（往下拖更俯视，往上拖更平视，22°~85°）
##   - 右键 / 中键拖动：平移镜头（拖地图的手感，限制在房间范围内）
##   - 滚轮 / 触控板双指捏合 / 双指滑动 / 触屏双指捏合：拉近拉远；触屏双指拖动：平移
##   - Z / X 按住：俯仰 −/+（40°/s）；**C：切换镜头模式**（全局 ↔ 从后方跟随当前角色，再按回全局）；V：视角复位
## 移动方向由 main 把 yaw_rad() 传给角色做「相机相对输入」——转完视角 W 仍是屏幕上方。

const FOV := 40.0
const PITCH_DEG := 38.0            # 默认俯仰（3/4 俯视，与 M0 灰盒相机一致）
const PITCH_MIN := 22.0            # 最低（接近平视）
const PITCH_MAX := 85.0            # 最高（接近正俯视）
const DRAG_PITCH_DEG_PER_PX := 0.18
const DIST := 16.5
const DIST_MIN := 3.0             # 可以拉到很近看角色细节（原来 7.0 太远）
const DIST_MAX := 30.0
# ---------- 跟随镜头（C 切换）----------
const MODE_GLOBAL := 0
const MODE_FOLLOW := 1
const FOLLOW_PITCH := 26.0         # 跟随镜头默认俯仰（更平视、像第三人称）
const FOLLOW_DIST := 5.0           # 跟随镜头默认距离
const FOLLOW_HEIGHT := 0.75        # 看角色胸口/头部的高度
const TARGET := Vector3(-0.1, 0.9, 0.5)
const PAN_X_MIN := -4.6
const PAN_X_MAX := 4.8
const PAN_Z_MIN := -2.4
const PAN_Z_MAX := 2.6
const SMOOTH := 12.0               # 阻尼速度（越大越跟手）
const ZOOM_STEP := 0.88            # 滚轮每格缩放比例
const ROTATE_SPEED := 120.0        # 长按 Q / Tab 的旋转速度（度/秒，同 Magic_Machines）
const TILT_SPEED := 40.0           # 长按 Z / X 的俯仰速度（度/秒）
const DRAG_DEG_PER_PX := 0.22      # 左键拖动旋转：每像素约 0.22°（与 Magic_Machines 一致）
const DRAG_THRESHOLD := 6.0        # 左键/右键拖动超过这么多像素才算拖动

var camera: Camera3D
var target := TARGET
var target_desired := TARGET
var yaw: float = 0.0
var yaw_desired: float = 0.0
var pitch := PITCH_DEG
var pitch_desired := PITCH_DEG
var dist := DIST
var dist_desired := DIST
var mode: int = MODE_GLOBAL         # MODE_GLOBAL / MODE_FOLLOW（C 键切换）
var follow: Node3D = null           # 跟随模式下跟的角色（main 每帧喂进来）
var _saved := {}                    # 进跟随前存下的全局机位（回全局时还原）
# 「本关的家」：reset_view / 平移范围都按它走（不同关卡机位不同，由 main 调 set_home 设置）
var home_target: Vector3 = TARGET
var home_pitch: float = PITCH_DEG
var home_dist: float = DIST
var pan_x: Vector2 = Vector2(PAN_X_MIN, PAN_X_MAX)
var pan_z: Vector2 = Vector2(PAN_Z_MIN, PAN_Z_MAX)

var _left_dragging := false
var _left_drag_moved := 0.0
var _drag_btn := MOUSE_BUTTON_NONE
var _drag_moved := 0.0
# 触屏：双指捏合缩放 + 双指拖动平移（单指走模拟鼠标 = 左键拖动旋转）
var _touch_points := {}
var _two_finger_active := false
var _two_finger_dist := 0.0
var _two_finger_mid_prev := Vector2.ZERO

func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "Cam"
	camera.fov = FOV
	camera.current = true
	add_child(camera)
	apply()

## 把当前（已阻尼到位的）目标点/偏航/俯仰/距离写成相机变换：相机 = 目标点 + 球面方向 * 距离。
func apply() -> void:
	if camera == null:
		return
	var y := deg_to_rad(yaw)
	var p := deg_to_rad(pitch)
	var dir := Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p))
	camera.position = target + dir * dist
	camera.look_at(target, Vector3.UP)

func _process(delta: float) -> void:
	if camera == null:
		return
	# 长按 Q / E 持续旋转（Tab 作为顺时针别名）；Z / X 连续俯仰（同 Magic_Machines 的 _process 轮询写法）
	if not locked:
		if Input.is_key_pressed(KEY_Q):
			yaw_desired = wrapf(yaw_desired - ROTATE_SPEED * delta, -180.0, 180.0)
		if Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_TAB):
			yaw_desired = wrapf(yaw_desired + ROTATE_SPEED * delta, -180.0, 180.0)
		if Input.is_key_pressed(KEY_Z):
			tilt_by(-TILT_SPEED * delta)
		if Input.is_key_pressed(KEY_X):
			tilt_by(TILT_SPEED * delta)
	# 跟随镜头：目标点每帧贴住当前角色（位置阻尼在下面统一做）
	if mode == MODE_FOLLOW and follow != null and is_instance_valid(follow):
		target_desired = follow.global_position + Vector3(0.0, FOLLOW_HEIGHT, 0.0)
	var k: float = 1.0 - exp(-SMOOTH * delta)
	var dirty := false
	if not target.is_equal_approx(target_desired):
		target = target.lerp(target_desired, k)
		dirty = true
	var dyaw: float = wrapf(yaw_desired - yaw, -180.0, 180.0)
	if absf(dyaw) > 0.05:
		yaw = wrapf(yaw + dyaw * k, -180.0, 180.0)
		dirty = true
	if absf(pitch - pitch_desired) > 0.02:
		pitch = lerpf(pitch, pitch_desired, k)
		dirty = true
	if absf(dist - dist_desired) > 0.02:
		dist = lerpf(dist, dist_desired, k)
		dirty = true
	if dirty:
		apply()

## 当前视角朝向（弧度；+Z 方向为 0）。
func yaw_rad() -> float:
	return deg_to_rad(yaw)

## 转一步（deg）。给测试 / 预设机位用；键盘旋转是 _process 里按 ROTATE_SPEED 连续加的。
func rotate_by(step_deg: float) -> void:
	yaw_desired = wrapf(yaw_desired + step_deg, -180.0, 180.0)

## 左键拖动：水平 → yaw，垂直 → 俯仰（往下拖 = 抬高视角更俯视）。
func rotate_drag(rel_x: float, rel_y: float = 0.0) -> void:
	yaw_desired = wrapf(yaw_desired + rel_x * DRAG_DEG_PER_PX, -180.0, 180.0)
	tilt_by(rel_y * DRAG_PITCH_DEG_PER_PX)

## 调整俯仰（正 = 更俯视）。
func tilt_by(deg: float) -> void:
	pitch_desired = clampf(pitch_desired + deg, PITCH_MIN, PITCH_MAX)

func zoom(factor: float) -> void:
	dist_desired = clampf(dist_desired * factor, DIST_MIN, DIST_MAX)

## 滚轮一格：向上拉近、向下拉远。
func wheel(up: bool) -> void:
	zoom(ZOOM_STEP if up else 1.0 / ZOOM_STEP)

## 触控板双指上下滑动缩放：上滑（delta_y>0）拉近、下滑拉远（macOS 上 Godot 的 PanGesture 向上为正值）。
## 系数 0.5（原来 0.05 太弱：一次双指滑动只缩 3%，玩家会以为没反应）。
func zoom_by_pan(delta_y: float) -> void:
	var f: float = pow(1.0 / ZOOM_STEP, -delta_y * 0.5)
	dist_desired = clampf(dist_desired * f, DIST_MIN, DIST_MAX)

## 右键拖动平移：像素位移换算成地面位移（随相机距离缩放），方向与「拖地图」一致。
## 跟随模式下不平移（目标点跟着角色走，平移没有意义）。
func pan_drag(rel: Vector2) -> void:
	if camera == null or mode == MODE_FOLLOW:
		return
	var vp_h: float = get_viewport().get_visible_rect().size.y
	if vp_h <= 0.0:
		return
	var units_per_px: float = 2.0 * dist * tan(deg_to_rad(camera.fov * 0.5)) / vp_h
	var b: Basis = camera.global_transform.basis
	var right := Vector3(b.x.x, 0.0, b.x.z).normalized()
	var fwd := Vector3(-b.z.x, 0.0, -b.z.z).normalized()
	target_desired -= right * rel.x * units_per_px    # 向右拖 → 画面跟着手走 → 目标点左移
	target_desired += fwd * rel.y * units_per_px      # 向下拖 → 目标点往远处走
	_clamp_target()

func _clamp_target() -> void:
	target_desired.x = clampf(target_desired.x, pan_x.x, pan_x.y)
	target_desired.z = clampf(target_desired.z, pan_z.x, pan_z.y)

## 设置本关的默认机位（关卡切换时由 main 调用）；立刻生效（含阻尼值）。
func set_home(t: Vector3, pitch_deg: float, dist: float, px: Vector2 = Vector2(PAN_X_MIN, PAN_X_MAX), pz: Vector2 = Vector2(PAN_Z_MIN, PAN_Z_MAX)) -> void:
	home_target = t
	home_pitch = pitch_deg
	home_dist = dist
	pan_x = px
	pan_z = pz
	target = t
	target_desired = t
	pitch = pitch_deg
	pitch_desired = pitch_deg
	dist = dist
	dist_desired = dist
	yaw = 0.0
	yaw_desired = 0.0
	mode = MODE_GLOBAL
	follow = null
	_saved = {}
	apply()

func on_drag_button(button: int, pressed: bool) -> void:
	if pressed:
		_drag_btn = button
		_drag_moved = 0.0
	elif _drag_btn == button:
		_drag_btn = MOUSE_BUTTON_NONE

## 右键 / 中键拖动中：平移并返回 true。
func on_motion(rel: Vector2) -> bool:
	if _drag_btn == MOUSE_BUTTON_NONE:
		return false
	_drag_moved += rel.length()
	if _drag_moved >= DRAG_THRESHOLD:
		pan_drag(rel)
	return true

## 视角复位：回全局镜头，目标点 / 旋转 / 俯仰 / 距离全回默认。
func reset_view() -> void:
	mode = MODE_GLOBAL
	follow = null
	_saved = {}
	target_desired = home_target
	yaw_desired = 0.0
	pitch_desired = home_pitch
	dist_desired = home_dist

## C：切换镜头模式 —— 全局（默认，绕房间中心旋转）↔ 从后方跟随当前角色。
## 进跟随时：记住全局机位，切到「近一点的第三人称」（俯仰 26°、距离 5.0，yaw 沿用当前值 → 就是「在角色身后」）。
## 回全局时：把记住的机位还原。返回切换后的 mode。
func toggle_mode() -> int:
	if mode == MODE_GLOBAL:
		mode = MODE_FOLLOW
		_saved = {"target": target_desired, "yaw": yaw_desired, "pitch": pitch_desired, "dist": dist_desired}
		pitch_desired = FOLLOW_PITCH
		dist_desired = FOLLOW_DIST
		if follow != null and is_instance_valid(follow):
			target_desired = follow.global_position + Vector3(0.0, FOLLOW_HEIGHT, 0.0)
	else:
		mode = MODE_GLOBAL
		if not _saved.is_empty():
			target_desired = _saved.get("target", TARGET)
			yaw_desired = _saved.get("yaw", 0.0)
			pitch_desired = _saved.get("pitch", PITCH_DEG)
			dist_desired = _saved.get("dist", DIST)
			_saved = {}
	return mode

# ---------- 触屏：单指转镜头 / 双指平移 / 双指捏合缩放 ----------
## 由 main 注入：某个屏幕点是否落在 UI 控件上（摇杆、角色块、互动/跳/工具按钮…）。
## 落在 UI 上起的触摸不算镜头手势（否则点「跳」的时候拖一下就会转镜头）。
var locked: bool = false                 # 标题页：屏蔽一切镜头输入（main 每帧自己摇镜头）
var ui_block: Callable = Callable()
var _blocked_touches := {}          # 这些 index 是 UI 的手指，镜头不碰
var _one_prev := Vector2.ZERO       # 单指上一次位置

func _ui_blocks(pos: Vector2) -> bool:
	if not ui_block.is_valid():
		return false
	return bool(ui_block.call(pos))

func _touch_distance() -> float:
	var pts := _touch_points.values()
	if pts.size() < 2:
		return 0.0
	return (pts[0] as Vector2).distance_to(pts[1])

func _touch_mid() -> Vector2:
	var pts := _touch_points.values()
	if pts.size() < 2:
		return Vector2.ZERO
	return ((pts[0] as Vector2) + (pts[1] as Vector2)) * 0.5

func _two_init() -> void:
	_two_finger_dist = _touch_distance()
	_two_finger_mid_prev = _touch_mid()

func _handle_screen_touch(event: InputEventScreenTouch) -> void:
	_left_dragging = false            # 触屏期间丢掉「模拟鼠标左键」的拖动状态
	_drag_btn = MOUSE_BUTTON_NONE
	if event.pressed:
		if _ui_blocks(event.position):
			_blocked_touches[event.index] = true
			return
		_blocked_touches.erase(event.index)
		_touch_points[event.index] = event.position
		_one_prev = event.position
		if _touch_points.size() >= 2:
			_two_finger_active = true
			_two_init()
	else:
		_blocked_touches.erase(event.index)
		_touch_points.erase(event.index)
		if _touch_points.size() < 2:
			_two_finger_active = false
		if _touch_points.size() == 1:
			_one_prev = _touch_points.values()[0]

## 返回 true = 被镜头手势吃掉（调用方 set_input_as_handled）
func _handle_screen_drag(event: InputEventScreenDrag) -> bool:
	if _blocked_touches.has(event.index):
		return false
	if not _touch_points.has(event.index):
		return false
	_touch_points[event.index] = event.position
	var n: int = _touch_points.size()
	if n == 1:
		# 单指划动 = 转镜头：左右 → 绕圈，上下 → 抬/压俯仰
		var d: Vector2 = event.position - _one_prev
		_one_prev = event.position
		if d.length() > 0.0:
			rotate_drag(d.x, d.y)
		return true
	# 双指：两指中点 = 平移（像拖地图）；两指间距 = 捏合缩放（远离拉近、靠拢拉远）
	if not _two_finger_active:
		_two_finger_active = true
		_two_init()
		return true
	var new_dist := _touch_distance()
	if _two_finger_dist > 1.0 and new_dist > 1.0:
		var factor: float = new_dist / _two_finger_dist
		if absf(factor - 1.0) > 0.0015:
			zoom(1.0 / factor)
	_two_finger_dist = new_dist
	var mid := _touch_mid()
	var mid_delta: Vector2 = mid - _two_finger_mid_prev
	if mid_delta.length() > 0.01:
		pan_drag(mid_delta)
	_two_finger_mid_prev = mid
	return true

func _touch_busy() -> bool:
	return _two_finger_active or not _touch_points.is_empty()

func _unhandled_input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventScreenTouch:
		_handle_screen_touch(event)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag:
		if _handle_screen_drag(event):
			get_viewport().set_input_as_handled()
		return
	# 触控板捏合缩放（macOS trackpad pinch）→ MagnifyGesture；factor>1 双指远离 = 拉近
	if event is InputEventMagnifyGesture:
		if (event as InputEventMagnifyGesture).factor != 1.0:
			zoom(1.0 / (event as InputEventMagnifyGesture).factor)
		return
	# 触控板双指滑动 → 缩放（上滑拉近、下滑拉远）
	if event is InputEventPanGesture:
		zoom_by_pan((event as InputEventPanGesture).delta.y)
		return
	if event is InputEventMouseButton:
		if _touch_busy():
			return                # 触屏手势自己在处理，别让模拟鼠标的按下/拖动重复转镜头
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed:
				wheel(mb.button_index == MOUSE_BUTTON_WHEEL_UP)
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			on_drag_button(mb.button_index, mb.pressed)
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_left_dragging = mb.pressed
			_left_drag_moved = 0.0
			return
	if event is InputEventMouseMotion:
		if _touch_busy():
			return
		var mm := event as InputEventMouseMotion
		if _left_dragging:
			_left_drag_moved += mm.relative.length()
			if _left_drag_moved >= DRAG_THRESHOLD:
				rotate_drag(mm.relative.x, mm.relative.y)
			return
		on_motion(mm.relative)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_V:
				reset_view()            # C（镜头模式）挪到 main：它是可自定义键
