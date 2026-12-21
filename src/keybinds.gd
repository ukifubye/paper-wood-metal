extends RefCounted
## 可自定义的按键（动作 id → 键码），存 user://controls.cfg。
## 用法：const Keybinds = preload("res://src/keybinds.gd")
##   Keybinds.key("jump")           → 当前绑定的键码（没设过就是默认值）
##   Keybinds.set_key("jump", KEY_G) → 换键（冲突时和占用者交换）+ 立刻写盘
##   Keybinds.reset_all()            → 全回默认
## 固定键（不在自定义范围内）：Q / E 转镜头 · Z / X 俯仰 · V 复位视角 · F1 键位表 · Esc 菜单 · M 静音

const PATH := "user://controls.cfg"

const ACTIONS: Array = [
	{"id": "up", "name": "向上走", "default": KEY_W},
	{"id": "down", "name": "向下走", "default": KEY_S},
	{"id": "left", "name": "向左走", "default": KEY_A},
	{"id": "right", "name": "向右走", "default": KEY_D},
	{"id": "jump", "name": "跳 / 滑翔", "default": KEY_SPACE},
	{"id": "interact", "name": "互动", "default": KEY_F},
	{"id": "char1", "name": "切到纸人", "default": KEY_1},
	{"id": "char2", "name": "切到木人", "default": KEY_2},
	{"id": "char3", "name": "切到金属人", "default": KEY_3},
	{"id": "reset", "name": "重开本关", "default": KEY_R},
	{"id": "tips", "name": "提示面板", "default": KEY_H},
	{"id": "camera", "name": "镜头模式（全局/跟随）", "default": KEY_C},
]

static var _keys: Dictionary = {}

static func defaults() -> Dictionary:
	var d := {}
	for a in ACTIONS:
		d[a["id"]] = int(a["default"])
	return d

static func _ensure() -> void:
	if not _keys.is_empty():
		return
	_keys = defaults()
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		for a in ACTIONS:
			var v = cf.get_value("keys", a["id"], a["default"])
			if typeof(v) == TYPE_INT and int(v) > 0:
				_keys[a["id"]] = int(v)

static func key(id: String) -> int:
	_ensure()
	return int(_keys.get(id, 0))

static func all() -> Dictionary:
	_ensure()
	return _keys

static func action_name(id: String) -> String:
	for a in ACTIONS:
		if a["id"] == id:
			return String(a["name"])
	return id

## 换键：如果这个键已经被别的动作占着 → 两个动作交换（不会出现两个动作抢同一个键）
static func set_key(id: String, kc: int) -> void:
	_ensure()
	if kc <= 0:
		return
	for other in _keys:
		if other != id and int(_keys[other]) == kc:
			_keys[other] = int(_keys[id])
			break
	_keys[id] = kc
	save()

static func reset_all() -> void:
	_keys = defaults()
	save()

static func save() -> void:
	_ensure()
	var cf := ConfigFile.new()
	for id in _keys:
		cf.set_value("keys", id, int(_keys[id]))
	cf.save(PATH)

## 键帽上显示的短名（只用字体里肯定有的字：拉丁字母 / 数字 / 中文）
static func key_name(kc: int) -> String:
	var n: String = OS.get_keycode_string(kc)
	match n:
		"Space":
			return "空格"
		"Escape":
			return "Esc"
		"Up":
			return "上"
		"Down":
			return "下"
		"Left":
			return "左"
		"Right":
			return "右"
		"Tab":
			return "Tab"
		"Enter", "Kp Enter":
			return "回车"
		"Backspace":
			return "退格"
		"Shift":
			return "Shift"
		"Ctrl":
			return "Ctrl"
		"Alt":
			return "Alt"
	return n
