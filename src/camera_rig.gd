extends Node
## 轨道相机（手感照搬 Magic_Machines 的 camera_rig：目标点 + 偏航 yaw + 固定俯仰 + 距离，指数阻尼、帧率无关）
##
## 玩具人出逃记：每房一个固定 3/4 俯视机位（俯角 38°、FOV 40 少畸变），视角绕房间中心旋转：
##   - Tab 顺时针 90° ／ Q 逆时针 90°（四个 90° 机位，读图仍稳）
##   - 左键拖动：自由旋转（0.22°/px，同 Magic_Machines），松手吸附到最近的 90°
##   - C：视角复位（回到 yaw=0 的正面机位）
## 移动方向由 main 把 `yaw_rad()` 传给角色做「相机相对输入」——转完视角 W 仍是屏幕上方。

const FOV := 40.0
const PITCH_DEG := 38.0            # 3/4 俯视（与 M0 灰盒相机一致）
const DIST := 16.5
const TARGET := Vector3(-0.1, 0.9, 0.5)
const SMOOTH := 10.0               # 阻尼速度（越大越跟手）
const ROTATE_STEP := 90.0
const SNAP_DEG := 90.0
const DRAG_DEG_PER_PX := 0.22      # 左键拖动灵敏度（同 Magic_Machines）

var camera: Camera3D
var yaw: float = 0.0
var yaw_desired: float = 0.0
var _dragging: bool = false

func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "Cam"
	camera.fov = FOV
	camera.current = true
	add_child(camera)
	apply()

## 把当前（已阻尼到位的）yaw 写成相机变换：相机 = 目标点 + 球面方向 * 距离。
func apply() -> void:
	if camera == null:
		return
	var y := deg_to_rad(yaw)
	var p := deg_to_rad(PITCH_DEG)
	var dir := Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p))
	camera.position = TARGET + dir * DIST
	camera.look_at(TARGET, Vector3.UP)

func _process(delta: float) -> void:
	if camera == null:
		return
	var k: float = 1.0 - exp(-SMOOTH * delta)
	var dyaw: float = wrapf(yaw_desired - yaw, -180.0, 180.0)
	if absf(dyaw) > 0.05:
		yaw = wrapf(yaw + dyaw * k, -180.0, 180.0)
		apply()
	elif dyaw != 0.0:
		yaw = yaw_desired
		apply()

## 当前视角朝向（弧度；+Z 方向为 0，顺时针为正）。
func yaw_rad() -> float:
	return deg_to_rad(yaw)

## 转一步（deg，可为负）。落在 90° 网格上的步进会自动吸附，保证四个正交机位对齐。
func rotate_by(step_deg: float) -> void:
	yaw_desired = wrapf(yaw_desired + step_deg, -180.0, 180.0)
	yaw_desired = wrapf(roundf(yaw_desired / SNAP_DEG) * SNAP_DEG, -180.0, 180.0)

## 松手吸附到最近的 90° 机位（拖动时是自由的，松手归位）。
func snap_to_grid() -> void:
	yaw_desired = wrapf(roundf(yaw_desired / SNAP_DEG) * SNAP_DEG, -180.0, 180.0)

## 视角复位：回正面机位（yaw=0）。
func reset_view() -> void:
	yaw_desired = 0.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		match ke.keycode:
			KEY_TAB:
				rotate_by(ROTATE_STEP)
				get_viewport().set_input_as_handled()
			KEY_Q:
				rotate_by(-ROTATE_STEP)
			KEY_C:
				reset_view()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		_dragging = mb.pressed
		if not _dragging:
			snap_to_grid()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		# 与 Magic_Machines 的 camera_rig 一致：直接用 relative（高分屏上会偏快一点，可接受）
		yaw_desired = wrapf(yaw_desired + mm.relative.x * DRAG_DEG_PER_PX, -180.0, 180.0)
