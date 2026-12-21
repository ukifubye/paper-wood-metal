extends RefCounted
## 触屏输入的统一出口（static）：TouchHud 往这里写，toy_char / main 从这里读。
## 键盘路径完全不经过这里——各自 Input.is_key_pressed(...)，两边是「或」的关系。
## 用法：const InputState = preload("res://src/input_state.gd")

static var move: Vector2 = Vector2.ZERO   ## 摇杆向量：x 右为正、y 下为正，长度 ≤ 1（相机相对，同 WASD）
static var jump_held: bool = false        ## 触屏「跳」按钮按住中（＝空格按住：点按跳、按住滑翔）
static var poke_seq: int = 0              ## 玩家在触屏上做了「下一个动作」的计数（点互动/跳/切人）→ main 用来收起提示条

static func poke() -> void:
	poke_seq += 1

static func reset() -> void:
	move = Vector2.ZERO
	jump_held = false
