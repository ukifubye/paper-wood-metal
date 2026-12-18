extends CharacterBody3D
## 玩具人控制器（M0 灰盒）：WASD 移动，空格跳（纸人长按滑翔）。

var kind: int = 1
var char_name: String = ""
var move_speed: float = 4.0
var jump_speed: float = 4.8
var can_glide: bool = false
var active: bool = false
var frozen: bool = false
var gravity: float = 20.0
var gliding: bool = false

var _space_was_down: bool = false

func _physics_process(delta: float) -> void:
	if frozen or not active:
		velocity = Vector3.ZERO
		gliding = false
		return

	# 重力
	if not is_on_floor():
		velocity.y -= gravity * delta
		if can_glide and gliding and velocity.y < -1.6:
			velocity.y = -1.6
	else:
		gliding = false

	# 输入（固定镜头：W=-Z, S=+Z, A=-X, D=+X）
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.z += 1.0
	if dir.length() > 0.001:
		dir = dir.normalized()
	var spd: float = move_speed
	if gliding:
		spd = move_speed * 0.85
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd

	# 跳跃（按键边沿，避免按住连跳）
	var space_down: bool = Input.is_key_pressed(KEY_SPACE)
	var jump_edge: bool = space_down and not _space_was_down
	_space_was_down = space_down
	if is_on_floor() and jump_edge:
		velocity.y = jump_speed
	# 纸人滑翔：空中 + 下落 + 按住空格
	if can_glide and not is_on_floor() and velocity.y < 0.0 and space_down:
		gliding = true
	else:
		gliding = false

	move_and_slide()
