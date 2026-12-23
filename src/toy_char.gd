extends CharacterBody3D
const Keybinds = preload("res://src/keybinds.gd")
## 玩具人控制器：WASD 移动，空格跳（纸人长按滑翔）+ 程序化「玩具感」动效（不花 Tripo 积分）。
## 音效由 main 连这里的信号（jumped / landed / glide_changed）触发。

signal jumped(kind: int)
signal landed(kind: int)
signal glide_changed(kind: int, on: bool)

const InputState = preload("res://src/input_state.gd")

var kind: int = 1
var char_name: String = ""
var move_speed: float = 4.0
var jump_speed: float = 4.8
var can_glide: bool = false
var active: bool = false
var frozen: bool = false
var gravity: float = 20.0
var gliding: bool = false
var scripted_pose: bool = false   # 脚本演出（趴下钻缝）中：_rest_pose 别动模型姿势
var in_wind: bool = false         # 在风区里（main 每帧喂）：纸人张开滑翔会被风托起、往前送
var wind_lift: float = 24.0       # 风的升力（> gravity 才会往上升）
var wind_push: float = 2.4        # 风往前（+Z）推的速度
var in_water: bool = false        # 在水里（main 每帧喂）：浮住 / 沉底 / 限速
var water_y: float = 0.0          # 浮着的目标高度（木人浮在水面；金属人 = 缸底）
var water_speed: float = 0.72     # 水里横向速度倍率

var model: Node3D = null      # 外观包裹层：程序化动效（bob / pitch / roll / 朝向）作用在它身上
var mesh_node: Node3D = null  # 真正的模型（GLB 或胶囊回退），静态朝向补偿在它身上
var facing: float = 0.0       # 世界朝向：+Z 为 0，atan2(dir.x, dir.z)
var move_dir: Vector3 = Vector3.ZERO   # 这一物理帧的输入方向（相机相对换算后；被挡住时 velocity 会变 0，所以另记一份——推积木要用）
var anim_t: float = 0.0
var cam_yaw: float = 0.0      # 当前镜头 yaw（弧度）——main 每帧喂进来，WASD 用它换算成相机相对方向

var _space_was_down: bool = false
var _was_on_floor: bool = true
var _glide_prev: bool = false

func _physics_process(delta: float) -> void:
	if frozen or not active:
		velocity = Vector3.ZERO
		move_dir = Vector3.ZERO
		gliding = false
		if _glide_prev:
			_glide_prev = false
			glide_changed.emit(kind, false)
		if not scripted_pose:
			_rest_pose(delta)
		return

	# 水里：不给重力——木人浮在 water_y，金属人沉在缸底（y 由 main 给）
	if in_water:
		if water_y > -900.0:
			# 浮着的那种（木人）：贴到水面
			velocity.y = 0.0
			position.y = lerpf(position.y, water_y, clampf(delta * 8.0, 0.0, 1.0))
		elif not is_on_floor():
			# 沉底的那种（金属人）：正常往下沉，会被缸里的台阶 / 缸底接住
			velocity.y -= gravity * delta
		gliding = false
	# 重力
	elif not is_on_floor():
		velocity.y -= gravity * delta
		if can_glide and gliding and velocity.y < -2.6:
			velocity.y = -2.6
	else:
		gliding = false

	# 输入（相机相对：W=屏幕上方；镜头转 90° 后 W 仍然是「屏幕上方」）
	var v := Vector2.ZERO
	if Input.is_key_pressed(Keybinds.key("left")) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(Keybinds.key("right")) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(Keybinds.key("up")) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(Keybinds.key("down")) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	v += InputState.move            # 触屏摇杆（长度 ≤ 1；和键盘相加后统一归一）
	var dir := Vector3.ZERO
	if v.length() > 0.001:
		v = v.normalized()
		var fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))    # 屏幕上方 = 镜头朝向的水平投影
		var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
		dir = right * v.x - fwd * v.y
	var spd: float = move_speed
	if gliding:
		spd = move_speed * 0.85
	if in_water:
		spd *= water_speed
	move_dir = dir
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd

	# 跳跃（按键边沿，避免按住连跳）
	var space_down: bool = Input.is_key_pressed(Keybinds.key("jump")) or InputState.jump_held
	var jump_edge: bool = space_down and not _space_was_down
	_space_was_down = space_down
	if (is_on_floor() or in_water) and jump_edge:
		velocity.y = jump_speed
		in_water = false                          # 从水里蹬出来（main 每帧只在下落时才算「在水里」）
		jumped.emit(kind)
	# 纸人滑翔：空中 + 下落 + 按住空格（在风区里时，正在上升也算在滑翔）
	if can_glide and not in_water and not is_on_floor() and space_down and (velocity.y < 0.0 or in_wind):
		gliding = true
	else:
		gliding = false
	# 风：张开的纸翼兜住风 → 被托起 + 往前（+Z）送
	if gliding and in_wind:
		velocity.y = minf(velocity.y + wind_lift * delta, 1.35)
		velocity.z = maxf(velocity.z, wind_push)
	if gliding != _glide_prev:
		_glide_prev = gliding
		glide_changed.emit(kind, gliding)

	_update_facing(dir, delta)
	_animate(delta, dir)
	move_and_slide()
	var on_floor: bool = is_on_floor()
	if on_floor and not _was_on_floor:
		landed.emit(kind)
	_was_on_floor = on_floor

# ---------- 程序化「玩具感」动效 ----------
func _update_facing(dir: Vector3, delta: float) -> void:
	if dir.length_squared() > 0.0001:
		var want := atan2(dir.x, dir.z)
		facing = lerp_angle(facing, want, clampf(delta * 12.0, 0.0, 1.0))
	if model != null:
		model.rotation.y = facing

func _animate(delta: float, dir: Vector3) -> void:
	if model == null:
		return
	anim_t += delta
	var moving := dir.length_squared() > 0.0001
	var bob := 0.0
	var pitch := 0.0
	var roll := 0.0
	if in_water:
		# 浮在水里 / 沉在水底：左右轻摆 + 缓慢上下浮（不是走路的碎步）
		bob = 0.03 * sin(anim_t * 2.4)
		roll = sin(anim_t * 3.1) * 0.10
		pitch = 0.10 * sin(anim_t * 1.7) if moving else 0.0
	elif gliding and kind == 1:
		# 纸人滑翔：前倾 + 轻飘摆
		pitch = 0.55
		roll = sin(anim_t * 7.0) * 0.10
		bob = 0.02 * sin(anim_t * 9.0)
	elif not is_on_floor():
		# 空中：随升降微微仰/俯
		pitch = clampf(-velocity.y * 0.02, -0.12, 0.14)
	elif moving:
		match kind:
			1:  # 纸人：轻快碎步 + 前倾
				pitch = 0.12
				roll = sin(anim_t * 11.0) * 0.07
				bob = absf(sin(anim_t * 11.0)) * 0.045
			2:  # 木人：左右摇摆的大步
				pitch = 0.06
				roll = sin(anim_t * 8.0) * 0.14
				bob = absf(sin(anim_t * 8.0)) * 0.06
			_:  # 金属人：顿挫的机械步
				pitch = 0.05
				var ph: float = anim_t * 5.0
				bob = absf(sin(ph)) * 0.03
				roll = sin(ph) * 0.035
	else:
		match kind:
			1:
				roll = sin(anim_t * 1.8) * 0.035
				bob = 0.012 * sin(anim_t * 2.4)
			2:
				roll = sin(anim_t * 1.3) * 0.02
				bob = 0.018 * sin(anim_t * 2.2)
			_:
				bob = 0.006 * sin(anim_t * 1.5)
	_apply_pose(bob, pitch, roll)

func _apply_pose(bob: float, pitch: float, roll: float) -> void:
	model.position.y = bob
	model.rotation.x = pitch
	model.rotation.z = roll

func _rest_pose(delta: float) -> void:
	# 未操控 / 被冻结：缓缓回到静止站姿（原地定格）
	if model == null:
		return
	var k: float = clampf(delta * 8.0, 0.0, 1.0)
	model.position.y = lerpf(model.position.y, 0.0, k)
	model.rotation.x = lerpf(model.rotation.x, 0.0, k)
	model.rotation.z = lerpf(model.rotation.z, 0.0, k)

func reset_anim() -> void:
	facing = 0.0
	anim_t = 0.0
	if model != null:
		model.position = Vector3.ZERO
		model.rotation = Vector3.ZERO
