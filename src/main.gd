extends Node3D
## M0 灰盒切片：玩具箱房间
## 三只玩具人（纸/木/金属）轮流操控：纸人溜缝+滑翔，木人生长+攀藤，金属人压重开门。
## 目标：三只都走进右侧的出口地毯 → 通关。

const ToyChar = preload("res://src/toy_char.gd")
const CameraRig = preload("res://src/camera_rig.gd")
const AudioScript = preload("res://src/audio.gd")
const TouchHud = preload("res://src/touch_hud.gd")
const RoleBar = preload("res://src/role_bar.gd")
const Keybinds = preload("res://src/keybinds.gd")
const KeyHints = preload("res://src/key_hints.gd")
const InteractGlow = preload("res://src/interact_glow.gd")
const SwitchBtn = preload("res://src/switch_btn.gd")
const InputState = preload("res://src/input_state.gd")

# ---------- 房间 / 玩具箱几何 ----------
const BOX_X0 := -5.0
const BOX_X1 := -1.0
const BOX_Z0 := -2.5
const BOX_Z1 := 1.5
const BOX_FLOOR_Y := 0.3
const WALL_H := 2.2
const LID_TOP := 2.72

# ---------- 交互锚点 ----------
# 纸人溜缝 = 从右侧小门底下的门缝趴下钻出去（门板底边抬高 0.26 留出缝）
const GAP_ANCHOR := Vector2(-1.15, -0.5)       # 门缝前（箱内）
const CRAWL_IN := Vector3(-1.42, 0.30, -0.5)   # 趴下位置
const CRAWL_MID := Vector3(-0.62, 0.30, -0.5)  # 正钻在缝里（已过门板平面）
const CRAWL_OUT := Vector3(-0.10, 0.0, -0.5)   # 完全爬出来（箱外地板 y=0）
# —— 关卡「一扇门 · 三把锁」 ——
#   ① 门被门外侧一根小插销锁着 → 只有纸人能钻门缝出去拔掉它
#   ② 压力板只有金属人压得住（一松脚门就弹回）
#   ③ 藤蔓长在门内侧墙角、缠住门轴 → 门板落下去就不再弹回
const SOIL_POS := Vector3(-1.62, 0.30, -1.72)  # 土堆：门内侧墙角（藤就在门边）
const LATCH_ANCHOR := Vector2(-0.46, -0.80)    # 插销（门的外侧、靠下）
const PLATE_POS := Vector3(-4.3, 0.30, -1.95)  # 压力板
const GATE_OPEN_DEG := -95.0
const TIP_TOTAL := 4

const EXIT_MIN := Vector2(3.4, 0.3)
const EXIT_MAX := Vector2(6.6, 2.9)

# ================= 第二关：书桌（电与风） =================
const L2_DRAWER_ANCHOR := Vector2(-3.6, 1.15)   # 抽屉缝前（桌面上）
const L2_TAKE_ANCHOR := Vector2(-3.6, 1.32)     # 从拉开的抽屉托盘里取电池
const L2_BATTERY_BOX_POS := Vector3(-1.9, 0.06, -0.9)
const L2_GAP_POS := Vector3(-0.67, 0.0, -1.04)  # 断口：金属人站这儿搭线
const L2_FAN_POS := Vector3(0.6, 0.0, -1.25)
const L2_PLUG_POS := Vector2(5.3, 1.05)         # 插线板（带电电线右侧）
const L2_ROPE_ANCHOR := Vector2(3.6, 1.35)      # 电线翻下桌沿的地方（滑索入口）
const L2_VINE_END := Vector3(2.0, -1.0, 7.4)   # 滑到椅面的落点
const L2_CORD_X := 3.6                          # 带电电线横在桌面上的那条线
const L2_WIND_MIN := Vector3(-0.3, -0.4, -0.6)  # 风区
const L2_WIND_MAX := Vector3(1.5, 2.4, 8.8)
const L2_EXIT_MIN := Vector2(-0.25, 7.0)
const L2_EXIT_MAX := Vector2(2.05, 9.8)
const L2_POT_POS := Vector3(4.05, 0.0, 1.10)    # 桌上的小盆栽（在带电电线右侧、木人专属）
const L2_VINE_ANCHOR := Vector2(4.05, 1.42)     # 藤翻过桌沿的地方（滑藤入口）
const L2_SHELF_Y := 1.60                        # 书桌上方搁板的上表面（= 第一关的舞台）
const L2_SPAWN := {1: Vector3(-1.3, 1.6, -1.42), 2: Vector3(-2.0, 1.6, -1.44), 3: Vector3(-0.6, 1.6, -1.42)}

# ===== 第三关：男孩的房间（鱼缸 · 窗）—— 详见 docs/level3-plan.md =====
const L3_FLOOR_Y := -2.7
const L3_CAB_X0 := 9.0
const L3_CAB_X1 := 10.6
const L3_CAB_Z0 := -1.9
const L3_CAB_Z1 := 5.6
const L3_CAB_TOP := -0.9
const L3_TANK_X0 := 9.1
const L3_TANK_X1 := 10.5
const L3_TANK_Z0 := -0.6
const L3_TANK_Z1 := 4.6
const L3_TANK_MID_Z := 2.0
const L3_WATER_Y := -1.05
const L3_TANK_BOTTOM := -1.75
const L3_BOARD_X := 9.35                             # 泡沫板中心 x（贴前壁那一侧，右边让出 0.85 的泳道给金属人）
const L3_BOARD_Z_A := -0.30                          # 板靠 A 码头（紧贴码头边沿）
const L3_BOARD_Z_B := 4.15                           # 板靠 B 码头（避开出水台阶）
const L3_BOARD_HX := 0.25                            # 板半宽（0.5 宽）
const L3_BOARD_HZ := 0.275                           # 板半长（0.55 长）
const L3_PUMP_POS := Vector3(10.12, -1.68, -0.42)    # 缸底滤筒（贴着 A 端缸壁，不挡金属人走路）
const L3_SILL_X0 := 10.5
const L3_SILL_X1 := 11.0
const L3_SILL_Z0 := 3.95
const L3_SILL_Z1 := 6.05
const L3_SILL_Y := -0.2
const L3_STOOL_POS := Vector3(8.74, -1.20, -1.25)    # 矮脚凳顶面（上柜第 5 级；0.52(x) × 1.2(z)）
const L3_BOOKS_POS := Vector3(8.13, -1.50, -1.25)    # 绘本摞顶面（上柜第 4 级；0.48(x) × 1.05(z)）
const L3_BLOCK_H := [0.30, 0.60, 0.90]               # 三块可推积木的高度（低/中/高 = 上柜第 1/2/3 级）
const L3_BLOCK_HALF := 0.31                          # 积木半宽（0.62 见方）
const L3_BLOCK_SPOT := [Vector3(6.32, -2.55, -1.25), Vector3(6.95, -2.40, -1.25), Vector3(7.58, -2.25, -1.25)]   # 台阶理想位 = 积木中心（低/中/高；沿 +x 一级级上去）
const L3_STAIR_Z := -1.25
const L3_SILLBOX_POS := Vector3(10.15, -0.725, 5.25) # 窗台前的小箱子（B 码头 → 窗台 的半级）
const L3_SILLBOX_TOP := -0.55
const L3_BLOCK_SOLIDS := [
	Rect2(-5.8, 1.4, 2.4, 2.4),        # 玩具箱
	Rect2(-6.0, -1.6, 12.0, 3.2),      # 小书桌（地上那张；别把积木推进去）
	Rect2(8.48, -1.85, 0.52, 1.2),     # 矮脚凳
	Rect2(7.89, -1.775, 0.48, 1.05),   # 绘本摞
	Rect2(3.05, 1.05, 0.5, 0.5),       # 皮球
	Rect2(5.35, 0.70, 0.3, 0.3),       # 桌腿（右）
	Rect2(-5.65, 0.95, 0.3, 0.3),      # 桌腿（左）
	Rect2(1.97, 2.92, 0.86, 0.36),     # 拖鞋
	Rect2(1.07, 2.62, 0.86, 0.36),     # 拖鞋
	Rect2(4.5, 4.5, 1.0, 0.8),         # 地上的绘本
]
const L3_WIN_Z0 := 4.0
const L3_WIN_Z1 := 6.0                               # 窗洞 2.0 宽；滑开后开口 ≈1.08（金属人 0.68 宽，好过）
const L3_WIN_Y0 := -0.1
const L3_WIN_Y1 := 1.25
const L3_WIN_SASH_Z := 4.63                          # 可滑动的窗扇（4.18..5.08）
const L3_WIN_SASH_OPEN_Z := 5.53                     # 滑开后叠到固定窗扇上（5.08..5.98）→ 开口 4.06..5.08
const L3_WIN_FIX_Z := 5.53                           # 固定窗扇（5.08..5.98）
const L3_SCREEN_POS := Vector3(10.86, 0.62, 5.0)     # 磁吸纱窗中心（室内侧）
const L3_METAL_STUCK := Vector3(10.83, -0.05, 5.0)   # 金属人被吸住的位置
const L3_DOOR_ANCHOR := Vector2(-9.3, 3.2)
const L3_A_DOCK := Vector3(9.8, -0.9, -1.25)
const L3_B_DOCK := Vector3(9.8, -0.9, 4.9)
const L3_AWNING_Y := -0.55
const L3_EXIT_MIN := Vector2(11.6, 3.9)
const L3_EXIT_MAX := Vector2(14.0, 6.2)
const L3_SPAWN := {1: Vector3(0.35, -1.0, 7.6), 2: Vector3(0.9, -1.0, 7.6), 3: Vector3(1.45, -1.0, 7.6)}

const HELP_FIXED := "视角：长按 Q / E 旋转 · 左键拖动 转/俯仰 · 右键拖动 平移 · 滚轮 缩放 · Z / X 俯仰 · V 复位 · M 静音 · Esc 菜单 · F1 收起"

const CHAR_DEFS := {
	1: {"name": "纸人", "speed": 5.2, "jump": 5.4, "radius": 0.26, "height": 0.92,
		"color": Color(0.99, 0.97, 0.92), "spawn": Vector3(-4.2, 0.3, 0.6)},
	2: {"name": "木人", "speed": 4.1, "jump": 4.9, "radius": 0.30, "height": 1.02,
		"color": Color(0.55, 0.32, 0.12), "spawn": Vector3(-3.0, 0.3, -0.4)},
	3: {"name": "金属人", "speed": 2.9, "jump": 3.8, "radius": 0.34, "height": 1.12,
		"color": Color(0.35, 0.55, 0.85), "spawn": Vector3(-2.2, 0.3, 0.8)},
}

# Tripo 导出的三只主角 GLB（高 1.0、原点在脚底）；缺失时自动落回胶囊灰盒
const CHAR_MODELS := {
	1: "res://assets/models/ch_paper.glb",
	2: "res://assets/models/ch_wood.glb",
	3: "res://assets/models/ch_metal.glb",
}
const CHAR_MODEL_YAW := {1: -90.0, 2: -90.0, 3: -90.0}

# ---------- 状态 ----------
var chars: Dictionary = {}
var active_kind: int = 1
var busy: bool = false
var won: bool = false
var vine_grown: bool = false
var gate_open: bool = false
var plate_pressed: bool = false      # = 金属人此刻正站在压力板上
var latch_open: bool = false         # 门外的插销已被纸人拔掉
var gate_propped: bool = false       # 藤缠住门轴 → 门落下去不再弹回
var last_toast: String = ""          # 最近一条反馈（测试/调试用）
var tips_unlocked: int = 0           # 已解锁的提示层数（0 = 还没点开过）
var tips_open: bool = false
var help_open: bool = false
var level: int = 1
var touch_mode: bool = false        # 触屏 UI 开着（手机）：藏键盘键位行，改用屏幕按钮
var pause_open: bool = false        # ☰ 菜单面板开着
var settings_open: bool = false     # 「设置」子面板开着（在菜单里点进去）
# —— 第二关状态 ——
var plugged: bool = true            # 台灯插头还插着（电线带电）
var drawer_open: bool = false       # 抽屉被纸人从里面顶开了
var battery_in: bool = false        # 电池装进电池盒
var circuit_on: bool = false        # 金属人正搭在断口上导电
var fan_on: bool = false            # 风扇在转（= 起风）

var _tween: Tween
var _wiggle: Tween
var _hinge: Node3D
var _vine_root: Node3D
var _latch: Node3D
var _latch_home: Vector3
var _latch_fallen: Node3D
var _plate: Node3D
var _plate_home: Vector3
var _gate_tweak: Tween
var _rattle_cd: float = 0.0
var _latch_warned: bool = false
var _light_cd: float = 0.0
var _light_prev: Dictionary = {1: false, 2: false}
var _toast_show: bool = false
var _toast_hold: float = 0.0
var _toast_fade: float = 0.0
var _toast_bg: Panel
var _toast_prev_move: bool = false
var _toast_raw: String = ""
var _toast_poke_seen: int = 0
var _lvl: Node3D
var _shock_cd: Dictionary = {1: 0.0, 2: 0.0, 3: 0.0}
var _wind_prev: Dictionary = {2: false, 3: false}
var _drawer: Node3D
var _drawer_tray: Node3D
var _battery: Node3D
var _fan_blades: Node3D
var _fan_dust: CPUParticles3D
var _wind_beam: MeshInstance3D
var _lamp_light: OmniLight3D
var _env: Environment
var _sun: DirectionalLight3D
var _sky_fill: DirectionalLight3D
var _l3_moon_light: OmniLight3D
var _gap_spark: MeshInstance3D
var _arc: MeshInstance3D
var _plug: Node3D
var _plug_home: Vector3
var desk_vine: bool = false        # 木人让盆栽的藤翻过桌沿垂到椅面（下桌的梯子）
var _desk_vine: Node3D
# —— 第三关状态 ——
var pump_on: bool = true            # 鱼缸水泵在转（水在流，泡沫板推不动）
var board_dock: String = "B"        # 泡沫板靠在哪头：A / B（开局在 B 那头，被水流冲着）
var screen_state: String = "on"     # 磁吸纱窗：on（吸着）/ attached（吸住金属人）/ fallen（塌了）
var window_open: bool = false       # 玻璃窗被推开
var _paper_wet_cd: float = 0.0
var _l3_blocks: Array = []           # 三块可推积木 [{node, h, half}]
var _ledge_t: Dictionary = {1: 0.0, 2: 0.0, 3: 0.0}   # 各只在鱼缸薄边沿上站了多久（到点打滑）
var _ledge_snd_cd: float = 0.0
var _paper_dry_pos: Vector3 = Vector3(9.8, -0.9, -1.25) # 纸人上一次站稳的干地方（落水送回这儿）
var _l3_push_hint_cd: float = 0.0
var _board: Node3D
var _board_from: Vector3
var _pump: Node3D
var _bubbles: CPUParticles3D
var _screen: Node3D
var _win_sash: Node3D
var _water_surf: Node3D
var _fish: Array = []
var _l3_room_light: OmniLight3D
var _l3_glow_mat: StandardMaterial3D
var _l3_wet_prev: Dictionary = {1: false, 2: false, 3: false}
var _win_title: Label
var _win_sub: Label
var _role_bar: RoleBar
var _key_hints: KeyHints
var _kh_sig: String = ""
var _hl_mat: ShaderMaterial          # 互动目标轮廓高亮的材质（当前目标）
var _hl_meshes: Array = []           # 已挂上轮廓材质的网格（换目标/离开时摘掉）
var _hl_key: String = ""             # 当前高亮的互动 key（"": 没有）
var _hl_time: float = 0.0
var _keys_panel: Panel
var _keys_open: bool = false
var _rebind_action: String = ""
var _key_btns: Dictionary = {}
var _keys_hint_lbl: Label
var _hud_help: Label
var _toast_lbl: Label
const TOAST_FADE := 0.28
var _tip_panel: Panel
var _tip_card: Panel
var _tip_text: Label
var _tip_count: Label
var _tip_more: Button
var _tip_close_btn: Button
var _tip_esc_lbl: Label
var _pause_panel: Panel
var _settings_panel: Panel
var _pause_mute_btn: SwitchBtn
var _pause_fs_btn: SwitchBtn
var _pause_note: Label
var _pause_layer: CanvasLayer
var _pause_touch_built: bool = false
var _win_bg: ColorRect
var _touch: CanvasLayer
var _win_layer: CanvasLayer
# ---------- 标题页（landing）----------
const TITLE_CN := "玩具人出逃记"
const TITLE_EN := "TOYS RUN"
const TITLE_LEVELS := ["第一关 · 玩具箱", "第二关 · 书桌", "第三关 · 房间"]
var title_open: bool = false
var title_ls_open: bool = false
var unlocked_level: int = 1
var _hud_layer: CanvasLayer
var _title_layer: CanvasLayer
var _title_root: Control
var _title_shade: ColorRect
var _title_band_top: TextureRect
var _title_band_bot: TextureRect
var _font_title: Font          # 主标题字体：猫啃波波黑 Bold 子集（assets/fonts/Title.ttf）
var _font_title_en: Font       # 英文副标题：Baloo 2 ExtraBold 子集（assets/fonts/TitleLatin.ttf）
var _title_hand: Control       # 主标题 6 个字：逐字 Label（微旋转 + 上下错落 = 手绘感）
var _title_chars: Array = []
const TITLE_ROTS := [-5.0, 4.0, -3.0, 5.0, -4.0, 3.0]
const TITLE_DYS := [6.0, -6.0, 4.0, -2.0, 7.0, -4.0]
const TITLE_OVERLAP := 0.93
var _title_big: Label
var _title_en: Label
var _title_btn_start: Button
var _title_btn_levels: Button
var _title_hint: Label
var _title_ver: Label
var _title_ls_panel: Panel
var _title_ls_btns: Array = []
var _title_ls_back: Button
var _title_ls_head: Label
var _title_ls_note: Label
var _title_touch_built: bool = false
var _title_t: float = 0.0
var _font: Font
var cam_rig: Node
var audio: Node

# ---------- 入口 ----------
func _ready() -> void:
	_font = _load_ui_font()
	audio = AudioScript.new()
	audio.name = "Audio"
	add_child(audio)
	_build_env_and_camera()
	_lvl = Node3D.new()
	_lvl.name = "Level"
	add_child(_lvl)
	_build_chars()
	_build_hud()
	_touch = TouchHud.new()
	_touch.name = "TouchHud"
	_touch.main = self
	add_child(_touch)
	if cam_rig != null:
		cam_rig.ui_block = Callable(_touch, "ui_owns")     # 单指转镜头/双指平移缩放 只从「非 UI 区域」起手
	get_viewport().size_changed.connect(_layout_hud)
	_web_auto_fullscreen()
	_load_progress()
	_build_title()
	goto_level(1)
	if DisplayServer.get_name() != "headless":
		_show_title()

# ---------- 关卡切换 ----------
func _spawn_of(k: int) -> Vector3:
	if level == 2:
		return L2_SPAWN.get(k, Vector3(-4.6, 0.0, 0.4))
	if level == 3:
		return L3_SPAWN.get(k, Vector3(0.9, -1.0, 7.6))
	return CHAR_DEFS[k]["spawn"]

func _reset_level_state() -> void:
	busy = false
	won = false
	vine_grown = false
	gate_open = false
	plate_pressed = false
	latch_open = false
	gate_propped = false
	last_toast = ""
	_toast_show = false
	_toast_fade = 0.0
	_toast_hold = 0.0
	if _toast_lbl != null:
		_toast_lbl.text = ""
		_toast_lbl.modulate.a = 1.0
		_toast_lbl.visible = false
	if _toast_bg != null:
		_toast_bg.visible = false
		_toast_bg.modulate.a = 1.0
	_rattle_cd = 0.0
	_latch_warned = false
	_light_cd = 0.0
	_light_prev = {1: false, 2: false}
	plugged = true
	drawer_open = false
	battery_in = false
	circuit_on = false
	fan_on = false
	desk_vine = false
	_shock_cd = {1: 0.0, 2: 0.0, 3: 0.0}
	_wind_prev = {2: false, 3: false}
	pump_on = true
	board_dock = "B"
	screen_state = "on"
	window_open = false
	_paper_wet_cd = 0.0
	_l3_wet_prev = {1: false, 2: false, 3: false}
	_l3_blocks = []
	_ledge_t = {1: 0.0, 2: 0.0, 3: 0.0}
	_ledge_snd_cd = 0.0
	_paper_dry_pos = L3_A_DOCK
	_l3_push_hint_cd = 0.0
	_board = null
	_pump = null
	_bubbles = null
	_screen = null
	_win_sash = null
	_water_surf = null
	_fish = []
	_l3_room_light = null
	_l3_glow_mat = null
	_hinge = null
	_vine_root = null
	_latch = null
	_latch_fallen = null
	_plate = null
	_drawer = null
	_drawer_tray = null
	_battery = null
	_fan_blades = null
	_fan_dust = null
	_wind_beam = null
	_lamp_light = null
	_gap_spark = null
	_arc = null
	_plug = null
	_desk_vine = null

## 进第 n 关（重建场景 + 复位状态 + 角色回出生点）。reset_room 也走这里。
func goto_level(n: int) -> void:
	if title_open:
		_hide_title()
	level = n
	for ch in _lvl.get_children():
		_lvl.remove_child(ch)
		ch.queue_free()
	_reset_level_state()
	if n == 1:
		_build_room()
		_build_toybox()
		_build_vine()
		_build_props()
		_build_atmosphere()
		cam_rig.set_home(CameraRig.TARGET, CameraRig.PITCH_DEG, CameraRig.DIST)
	elif n == 2:
		_build_desk()
		cam_rig.set_home(Vector3(0.35, 0.35, 3.3), 38.0, 24.5, Vector2(-3.4, 5.0), Vector2(-1.0, 6.8))
	else:
		_build_room3()
		cam_rig.set_home(Vector3(4.0, -0.8, 2.4), 40.0, 28.0, Vector2(-6.5, 8.5), Vector2(-2.0, 7.4))
	_set_night(n == 3)
	_win_layer.visible = false
	_hl_reset()
	InputState.reset()
	if pause_open:
		toggle_pause()
	tips_unlocked = 0
	if tips_open:
		_close_tips()
	if audio != null:
		audio.set_gliding(false)
		audio.set_fan(false)
	for key in chars:
		var c = chars[key]
		c.frozen = false
		c.scripted_pose = false
		c.in_wind = false
		c.in_water = false
		c.velocity = Vector3.ZERO
		c.scale = Vector3.ONE
		c.position = _spawn_of(key)
		c.reset_anim()
	set_active(1, true)
	_update_hud()

## 第三关是夜里：主光/天光/环境压暗，只剩鱼缸灯 + 窗外月光（_build_room3 里那两盏 OmniLight）
func _set_night(on: bool) -> void:
	if _env != null:
		_env.ambient_light_energy = 0.24 if on else 0.36
		_env.background_color = Color(0.11, 0.13, 0.21) if on else Color(0.86, 0.795, 0.72)
		_env.ambient_light_color = Color(0.60, 0.70, 0.97) if on else Color(1.0, 0.93, 0.84)
	if _sun != null:
		_sun.light_energy = 0.20 if on else 1.08
		_sun.light_color = Color(0.66, 0.75, 1.0) if on else Color(1.0, 0.945, 0.865)
	if _sky_fill != null:
		_sky_fill.light_energy = 0.16 if on else 0.36

# ---------- 字体（Web 必须用嵌入字体，否则中文成豆腐块） ----------
func _load_font_or(path: String, fallback: Font) -> Font:
	if ResourceLoader.exists(path):
		var f = load(path)
		if f != null:
			return f
	return fallback

func _load_ui_font() -> Font:
	var path := "res://assets/fonts/CJK.ttf"
	if ResourceLoader.exists(path):
		var f = load(path)
		if f != null:
			return f
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Heiti SC", "STHeiti"])
	return sf

# ---------- 材质 / 方块工具 ----------
func _mat(color: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

func _add_box(parent: Node, pos: Vector3, size: Vector3, color: Color, collide: bool = true, node_name: String = "Box", show_mesh: bool = true, metallic: float = 0.0, alpha: float = 1.0, tex: String = "", uv_scale: Vector2 = Vector2.ONE, uv_off: Vector2 = Vector2.ZERO) -> Node3D:
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = pos
	if collide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		sb.add_child(cs)
		holder.add_child(sb)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var m := _mat(color, 0.85, metallic)
	if tex != "":
		var tp: String = "res://assets/tex/%s.png" % tex
		if ResourceLoader.exists(tp):
			m.albedo_texture = load(tp)
			m.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
			m.uv1_offset = Vector3(uv_off.x, uv_off.y, 0.0)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(color.r, color.g, color.b, alpha)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	if alpha < 1.0:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = show_mesh
	holder.add_child(mi)
	parent.add_child(holder)
	return holder

# ---------- 环境 / 相机 ----------
func _build_env_and_camera() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.86, 0.795, 0.72)          # 暖米色底：压暗一点，亮处才有「亮」的对比
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.93, 0.84)
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.88                                # 整体压暗一点，留出高光
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.12
	# 注意：Compatibility 渲染器里 glow 会把整屏提亮成一片白（实测 46% 像素 >0.99），不要开。
	we.environment = env
	add_child(we)
	_env = env

	# 主光：晨光（暖、低角度 → 长影子、有「早上」的味道）
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42, -56, 0)
	sun.light_color = Color(1.0, 0.945, 0.865)
	sun.light_energy = 1.08
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	_sun = sun

	# 天光补光（冷、无影）：跟暖主光做冷暖对比，暗部不死黑
	var sky_fill := DirectionalLight3D.new()
	sky_fill.name = "SkyFill"
	sky_fill.rotation_degrees = Vector3(-26, 128, 0)
	sky_fill.light_color = Color(0.74, 0.84, 1.0)
	sky_fill.light_energy = 0.36
	sky_fill.shadow_enabled = false
	add_child(sky_fill)
	_sky_fill = sky_fill

	# 轨道相机 rig（Q/E 旋转、拖动/右键拖动、滚轮/双指缩放、C 切全局/跟随镜头、V 复位；见 src/camera_rig.gd）
	cam_rig = CameraRig.new()
	cam_rig.name = "CamRig"
	add_child(cam_rig)

# ---------- 房间 ----------
func _build_room() -> void:
	# 地板：碰撞用一整块隐形板；可见的是 8 条木地板条（贴 tex_wood_floor，每条板取贴图 1/4 高 = 一块板）
	_add_box(_lvl, Vector3(0, -0.25, 0), Vector3(18, 0.5, 12), Color(0.78, 0.62, 0.45), true, "Floor", false)
	for i in range(8):
		var z: float = -6.0 + 0.75 + i * 1.5
		_add_box(_lvl, Vector3(0, -0.155, z), Vector3(18, 0.31, 1.5), Color(1, 1, 1), false, "FloorPlank%d" % i,
			true, 0.0, 1.0, "tex_wood_floor", Vector2(3.0, 0.25), Vector2(0.13 * i, 0.25 * (i % 4)))
	# 墙裙（踢脚线）：贴着边界内侧一圈，把地板「框」成一块微缩景底座（不参与碰撞，藏在边界碰撞体内）
	var skirt := Color(0.93, 0.88, 0.80)
	_add_box(_lvl, Vector3(-9.06, 0.18, 0), Vector3(0.12, 0.36, 12.0), skirt, false, "SkirtL")
	_add_box(_lvl, Vector3(9.06, 0.18, 0), Vector3(0.12, 0.36, 12.0), skirt, false, "SkirtR")
	_add_box(_lvl, Vector3(0, 0.18, -6.06), Vector3(18.0, 0.36, 0.12), skirt, false, "SkirtB")
	_add_box(_lvl, Vector3(0, 0.18, 6.06), Vector3(18.0, 0.36, 0.12), skirt, false, "SkirtF")
	# 隐形边界墙
	_add_box(_lvl, Vector3(-9.25, 2.0, 0), Vector3(0.5, 4.0, 12.5), Color(0.5, 0.5, 0.5), true, "BoundL", false)
	_add_box(_lvl, Vector3(9.25, 2.0, 0), Vector3(0.5, 4.0, 12.5), Color(0.5, 0.5, 0.5), true, "BoundR", false)
	_add_box(_lvl, Vector3(0, 2.0, -6.25), Vector3(18.5, 4.0, 0.5), Color(0.5, 0.5, 0.5), true, "BoundB", false)
	_add_box(_lvl, Vector3(0, 2.0, 6.25), Vector3(18.5, 4.0, 0.5), Color(0.5, 0.5, 0.5), true, "BoundF", false)

# ---------- 玩具箱 ----------
func _glass_mat(alpha: float = 0.20, tint: Color = Color(0.74, 0.91, 0.96)) -> StandardMaterial3D:
	## 玻璃：低粗糙度 + 高光 + 边缘亮（rim）。半透明，能看进箱子里
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(tint.r, tint.g, tint.b, alpha)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.06
	gm.metallic = 0.0
	gm.metallic_specular = 0.9
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	gm.rim_enabled = true
	gm.rim = 0.55
	gm.rim_tint = 0.35
	return gm

func _plastic_mat(col: Color) -> StandardMaterial3D:
	## 塑料：偏亮的光泽 + 一点点边缘光（跟纸板/木头的哑光区别开）
	var pm := StandardMaterial3D.new()
	pm.albedo_color = col
	pm.roughness = 0.26
	pm.metallic = 0.0
	pm.metallic_specular = 0.85
	pm.rim_enabled = true
	pm.rim = 0.25
	pm.rim_tint = 0.45
	return pm

func _set_mesh_mat(holder: Node3D, mat: Material) -> Node3D:
	for ch in holder.get_children():
		if ch is MeshInstance3D:
			(ch as MeshInstance3D).material_override = mat
	return holder

func _add_glass(parent: Node, pos: Vector3, size: Vector3, nm: String, alpha: float = 0.18) -> Node3D:
	var h := _add_box(parent, pos, size, Color(0.78, 0.93, 0.97), false, nm, true, 0.0, alpha)
	_set_mesh_mat(h, _glass_mat(alpha))
	return h

func _add_plastic(parent: Node, pos: Vector3, size: Vector3, col: Color, nm: String, collide: bool = false) -> Node3D:
	var h := _add_box(parent, pos, size, col, collide, nm)
	_set_mesh_mat(h, _plastic_mat(col))
	return h

func _build_toybox() -> void:
	var card := Color(0.80, 0.60, 0.35)
	var frame_col := Color(0.93, 0.95, 0.97)
	# 箱底：纸板（顶面 y=0.3）
	_add_box(_lvl, Vector3(-3.0, 0.15, -0.5), Vector3(4.0, 0.3, 4.0), Color(1, 1, 1), true, "BoxFloor", true, 0.0, 1.0, "tex_cardboard", Vector2(1.6, 0.9))
	# 四面墙 = 透明玻璃（整面都看得见，但还挡人：碰撞体照旧 2.2 高）
	_add_box(_lvl, Vector3(-3.0, 1.4, -2.625), Vector3(4.5, WALL_H, 0.25), card, true, "WallBackCollider", false)
	_add_glass(_lvl, Vector3(-3.0, 1.4, -2.625), Vector3(4.5, WALL_H, 0.25), "WallBackGlass", 0.16)
	_add_box(_lvl, Vector3(-5.125, 1.4, -0.5), Vector3(0.25, WALL_H, 4.5), card, true, "WallLeftCollider", false)
	_add_glass(_lvl, Vector3(-5.125, 1.4, -0.5), Vector3(0.25, WALL_H, 4.5), "WallLeftGlass", 0.16)
	# 右墙分两段，中间留给“右侧小门”（z -1.2 .. 0.2）
	_add_box(_lvl, Vector3(-0.875, 1.4, -1.9125), Vector3(0.25, WALL_H, 1.425), card, true, "WallRightBackCollider", false)
	_add_glass(_lvl, Vector3(-0.875, 1.4, -1.9125), Vector3(0.25, WALL_H, 1.425), "WallRightBackGlass", 0.16)
	_add_box(_lvl, Vector3(-0.875, 1.4, 0.9125), Vector3(0.25, WALL_H, 1.425), card, true, "WallRightFrontCollider", false)
	_add_glass(_lvl, Vector3(-0.875, 1.4, 0.9125), Vector3(0.25, WALL_H, 1.425), "WallRightFrontGlass", 0.16)
	_add_box(_lvl, Vector3(-3.0, 1.4, 1.625), Vector3(4.5, WALL_H, 0.25), card, true, "WallFrontCollider", false)
	_add_glass(_lvl, Vector3(-3.0, 1.4, 1.625), Vector3(4.5, WALL_H, 0.25), "WallFrontGlass", 0.16)
	# 门顶上那一截也补上玻璃（门板 2.2 高，墙 2.5 高）
	_add_glass(_lvl, Vector3(-0.875, 2.35, -0.5), Vector3(0.25, 0.30, 1.42), "WallRightLintelGlass", 0.16)
	# 四角细立柱：白色塑料框（玻璃展示盒的框）
	for cn in [Vector2(-4.97, -2.47), Vector2(-1.03, -2.47), Vector2(-4.97, 1.47), Vector2(-1.03, 1.47)]:
		_add_plastic(_lvl, Vector3(cn.x, 1.46, cn.y), Vector3(0.1, 2.32, 0.1), frame_col, "BoxPost")
		_add_plastic(_lvl, Vector3(cn.x, 0.33, cn.y), Vector3(0.16, 0.06, 0.16), Color(0.80, 0.84, 0.88), "BoxPostFoot")
	# 箱盖：整块透明玻璃盖（俯视镜头照样看得见箱内三只）
	var lid := _add_box(_lvl, Vector3(-3.0, 2.62, -0.5), Vector3(4.5, 0.22, 4.5), Color(0.80, 0.94, 0.98), true, "Lid", true, 0.0, 0.14)
	_set_mesh_mat(lid, _glass_mat(0.14, Color(0.80, 0.94, 0.98)))
	# 盖子四周一圈白塑料包边（让玻璃盖「有边框」，更像盒盖）
	for ln in [[Vector3(-3.0, 2.62, -2.70), Vector3(4.56, 0.10, 0.08)], [Vector3(-3.0, 2.62, 1.70), Vector3(4.56, 0.10, 0.08)], [Vector3(-5.26, 2.62, -0.5), Vector3(0.08, 0.10, 4.40)], [Vector3(-0.74, 2.62, -0.5), Vector3(0.08, 0.10, 4.40)]]:
		_add_plastic(_lvl, ln[0], ln[1], frame_col, "LidRim")

	# 右侧小门（塑料，铰链在底边）：一开始关着，金属人踩压力板后向外翻下变成斜坡（绕 Z 轴）
	var door_col := Color(0.22, 0.56, 0.86)
	_hinge = Node3D.new()
	_hinge.name = "GateHinge"
	_hinge.position = Vector3(-0.88, 0.2, -0.5)
	_lvl.add_child(_hinge)
	# 门板底边在 y=0.56（比箱底 0.30 高 0.26）→ 底下一道「门缝」，只有纸人能趴下钻过去
	_add_plastic(_hinge, Vector3(0, 1.28, 0), Vector3(0.22, 1.84, 1.4), door_col, "GatePanel", true)
	# 门板凸起的一圈「塑料筋」+ 把手（亮黄塑料球）
	_add_plastic(_hinge, Vector3(0.115, 1.30, 0.0), Vector3(0.05, 1.52, 1.12), Color(0.30, 0.64, 0.92), "GatePanelInset")
	_add_plastic(_hinge, Vector3(0.15, 1.28, 0.44), Vector3(0.10, 0.18, 0.18), Color(0.99, 0.82, 0.25), "GateKnob")
	# 门轴（灰色塑料棍，看得见「轴」藤才能缠）
	_add_plastic(_hinge, Vector3(0, 0.02, 0), Vector3(0.08, 0.08, 1.44), Color(0.58, 0.61, 0.66), "GateHingeRod")

	# —— 门外侧的大插销（塑料，一眼能看出「被卡住」）——
	# 奶白粗栓，横着穿过门框上的深灰卡座（上下两颚），栓上挂一把金黄大挂锁，栓尾一个红塑料拉头
	var bar_col := Color(0.97, 0.93, 0.80)
	_latch = _add_plastic(_hinge, Vector3(0.17, 0.78, 0.12), Vector3(0.11, 0.19, 0.80), bar_col, "LatchBolt")
	_latch_home = _latch.position
	_add_plastic(_latch, Vector3(0, 0, 0.46), Vector3(0.19, 0.27, 0.16), Color(0.92, 0.26, 0.18), "LatchTip")
	# 门框上的卡座（深灰塑料）：上下两颚 + 底板，夹住栓头
	_add_plastic(_lvl, Vector3(-0.71, 1.10, -0.66), Vector3(0.22, 0.06, 0.16), Color(0.27, 0.30, 0.34), "LatchJawTop")
	_add_plastic(_lvl, Vector3(-0.71, 0.86, -0.66), Vector3(0.22, 0.06, 0.16), Color(0.27, 0.30, 0.34), "LatchJawBot")
	_add_plastic(_lvl, Vector3(-0.71, 0.98, -0.75), Vector3(0.22, 0.30, 0.05), Color(0.27, 0.30, 0.34), "LatchJawBack")

	# 箱内补光：俯视镜头下让箱里三只看得清（不然阴影里全糊成一片棕）
	var box_light := OmniLight3D.new()
	box_light.name = "BoxLight"
	box_light.position = Vector3(-3.0, 2.15, 0.2)
	box_light.omni_range = 6.0
	box_light.light_energy = 1.8
	box_light.light_color = Color(1.0, 0.95, 0.85)
	_lvl.add_child(box_light)

# ---------- 藤梯（初始隐藏） ----------
func _build_vine() -> void:
	_vine_root = Node3D.new()
	_vine_root.name = "Vine"
	_vine_root.position = SOIL_POS
	_lvl.add_child(_vine_root)
	var green := Color(0.36, 0.62, 0.28)
	# 藤从土里长出来 → 顺着门框爬上去 → 再绕回门轴、把门轴缠死（门落下去就弹不回来）
	var pts: Array = [
		Vector3(0.0, 0.0, 0.0), Vector3(0.08, 0.50, 0.05), Vector3(0.30, 0.95, 0.22),
		Vector3(0.60, 1.22, 0.40), Vector3(0.74, 0.85, 0.50), Vector3(0.77, 0.40, 0.51),
		Vector3(0.74, 0.06, 0.52),
	]
	for i in range(pts.size() - 1):
		_vine_seg(pts[i], pts[i + 1], 0.055 if i < 3 else 0.045, green, "VineSeg%d" % i)
	# 两个绿色藤箍套在门轴上
	for zz in [0.50, 0.26]:
		var ring := MeshInstance3D.new()
		ring.name = "VineRing"
		var tm := TorusMesh.new()
		tm.inner_radius = 0.085
		tm.outer_radius = 0.19
		tm.rings = 20
		tm.ring_segments = 8
		ring.mesh = tm
		ring.position = Vector3(0.74, 0.02, zz)
		ring.rotation_degrees = Vector3(90, 0, 0)
		ring.material_override = _mat(green, 0.85)
		_vine_root.add_child(ring)
	# 两片叶子
	var l1 := _add_box(_vine_root, Vector3(0.26, 0.98, 0.20), Vector3(0.24, 0.03, 0.15), Color(0.44, 0.70, 0.32), false, "VineLeafA")
	l1.rotation_degrees = Vector3(0, 34, 18)
	var l2 := _add_box(_vine_root, Vector3(0.66, 1.16, 0.42), Vector3(0.20, 0.03, 0.13), Color(0.44, 0.70, 0.32), false, "VineLeafB")
	l2.rotation_degrees = Vector3(0, -28, -14)
	_vine_root.visible = false

func _vine_seg(a: Vector3, b: Vector3, r: float, col: Color, nm: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = a.distance_to(b)
	cm.radial_segments = 8
	mi.mesh = cm
	mi.position = (a + b) * 0.5
	mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	mi.material_override = _mat(col, 0.85)
	_vine_root.add_child(mi)
	return mi

# ---------- 道具：土堆 / 压力板 / 出口地毯 ----------
func _build_props() -> void:
	_add_box(_lvl, Vector3(SOIL_POS.x, 0.33, SOIL_POS.z), Vector3(0.9, 0.06, 0.9), Color(0.35, 0.25, 0.15), false, "Soil")
	# 压力板 = 深色底框（磨出来的「这里被踩过」的痕迹）+ 可下沉的黄色面板
	_add_box(_lvl, Vector3(PLATE_POS.x, 0.312, PLATE_POS.z), Vector3(1.1, 0.024, 1.1), Color(0.50, 0.37, 0.17), false, "PlateRim")
	_plate = _add_box(_lvl, Vector3(PLATE_POS.x, 0.345, PLATE_POS.z), Vector3(0.9, 0.05, 0.9), Color(0.95, 0.78, 0.3), false, "Plate")
	_plate_home = _plate.position
	# 插销拔掉后掉在门外地上的样子（初始隐藏）
	_latch_fallen = _add_plastic(_lvl, Vector3(-0.50, 0.125, -0.66), Vector3(0.11, 0.19, 0.80), Color(0.97, 0.93, 0.80), "LatchFallen")
	_latch_fallen.rotation_degrees = Vector3(0, 22, 0)
	_add_plastic(_latch_fallen, Vector3(0, 0, 0.46), Vector3(0.19, 0.27, 0.16), Color(0.92, 0.26, 0.18), "LatchFallenTip")
	_latch_fallen.visible = false
	_add_box(_lvl, Vector3(5.0, 0.015, 1.6), Vector3(3.2, 0.03, 2.6), Color(0.95, 0.62, 0.4), false, "ExitRug")
	# 出口标记：一根小旗杆 + 旗面
	_add_box(_lvl, Vector3(5.0, 0.5, 0.35), Vector3(0.06, 1.0, 0.06), Color(0.45, 0.3, 0.2), false, "FlagPole")
	_add_box(_lvl, Vector3(5.22, 0.85, 0.35), Vector3(0.4, 0.26, 0.04), Color(0.95, 0.42, 0.3), false, "Flag")

# ---------- 美术氛围：光柱 / 尘埃 / 男孩的痕迹 / 小摆件 ----------
func _quad(parent: Node, pos: Vector3, size: Vector2, rot_deg: Vector3, tex: String, additive: bool = false, alpha: float = 1.0, node_name: String = "Quad") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.position = pos
	mi.rotation_degrees = rot_deg
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/tex/%s.png" % tex)
	m.albedo_color = Color(1, 1, 1, alpha)
	if additive:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	else:
		if alpha < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.92
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if additive else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func _build_atmosphere() -> void:
	# 光柱：箱盖的缝漏进来的晨光（两片交叉的加色面片 → 任何机位看都有「体积」）
	var beam_c := Vector3(-1.28, 1.95, -0.35)
	_quad(_lvl, beam_c, Vector2(1.7, 2.9), Vector3(-6, 0, -12), "tex_beam", true, 0.28, "BeamA")
	_quad(_lvl, beam_c, Vector2(1.7, 2.9), Vector3(-6, 90, -12), "tex_beam", true, 0.28, "BeamB")
	# 地面光斑
	_quad(_lvl, Vector3(-1.25, 0.322, -0.35), Vector2(1.9, 1.9), Vector3(-90, 0, 0), "tex_soft_dot", true, 0.32, "BeamPool")

	# 尘埃（CPUParticles3D，GL Compatibility 可用）
	var dust := CPUParticles3D.new()
	dust.name = "Dust"
	dust.position = Vector3(-1.2, 1.7, -0.35)
	dust.amount = 70
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.45, 1.15, 1.3)
	dust.gravity = Vector3(0.03, -0.02, 0.01)
	dust.initial_velocity_min = 0.0
	dust.initial_velocity_max = 0.05
	dust.scale_amount_min = 0.4
	dust.scale_amount_max = 1.2
	dust.color = Color(1.0, 0.95, 0.82, 0.8)
	var dq := QuadMesh.new()
	dq.size = Vector2(0.06, 0.06)
	var dm := StandardMaterial3D.new()
	dm.albedo_texture = load("res://assets/tex/tex_soft_dot.png")
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.vertex_color_use_as_albedo = true
	dm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	dq.material = dm
	dust.mesh = dq
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lvl.add_child(dust)

	# 门缝微光（提示这儿的缝能钻）：竖直加色面片，贴在门缝内侧
	_quad(_lvl, Vector3(-1.0, 0.43, -0.5), Vector2(1.25, 0.3), Vector3(0, 90, 0), "tex_soft_dot", true, 0.55, "GapGlow")
	# 男孩的痕迹：地上的蜡笔画（三只小人 + 太阳 + 箭头指着箱子）
	_quad(_lvl, Vector3(1.05, 0.008, -1.55), Vector2(1.35, 1.0), Vector3(-90, 14, 0), "tex_crayon", false, 1.0, "CrayonSheet")
	# 「TOYS」手写标签（箱前唇外侧）+ 打包胶带（箱盖边缘 / 前唇顶面）
	_quad(_lvl, Vector3(-3.75, 0.5, 1.756), Vector2(0.62, 0.36), Vector3(0, 0, -2.5), "tex_label", false, 1.0, "ToysLabel")
	_quad(_lvl, Vector3(-3.1, 0.668, 1.625), Vector2(1.6, 0.2), Vector3(-90, 0, 0), "tex_tape", false, 0.85, "TapeFront")
	_quad(_lvl, Vector3(-3.0, 0.668, -2.625), Vector2(1.2, 0.2), Vector3(-90, 0, 0), "tex_tape", false, 0.85, "TapeBack")
	# 星星贴纸（箱壁外侧 + 门板外侧）
	_quad(_lvl, Vector3(-4.15, 0.52, -2.752), Vector2(0.34, 0.34), Vector3(0, 180, -8), "tex_sticker_star", false, 1.0, "StickerBack1")
	_quad(_lvl, Vector3(-3.05, 0.5, -2.752), Vector2(0.28, 0.28), Vector3(0, 180, 12), "tex_sticker_star", false, 1.0, "StickerBack2")
	_quad(_lvl, Vector3(-2.1, 0.5, 1.752), Vector2(0.3, 0.3), Vector3(0, 0, 6), "tex_sticker_star", false, 1.0, "StickerFront")

	# 小摆件（纯视觉）：箱内积木 / 纸团，屋外小皮球
	_add_box(_lvl, Vector3(-4.25, 0.41, -0.62), Vector3(0.24, 0.24, 0.24), Color(0.82, 0.30, 0.26), false, "ToyBlockRed").rotation_degrees = Vector3(0, 18, 0)
	_add_box(_lvl, Vector3(-3.9, 0.4, -1.15), Vector3(0.24, 0.24, 0.24), Color(0.28, 0.48, 0.78), false, "ToyBlockBlue").rotation_degrees = Vector3(0, -24, 0)
	var ball := MeshInstance3D.new()
	ball.name = "Crumple"
	var sm := SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.26
	sm.radial_segments = 10
	sm.rings = 6
	ball.mesh = sm
	ball.position = Vector3(-2.55, 0.43, -1.45)
	ball.material_override = _mat(Color(0.96, 0.94, 0.88), 0.95)
	_lvl.add_child(ball)
	var bball := MeshInstance3D.new()
	bball.name = "Ball"
	var bm := SphereMesh.new()
	bm.radius = 0.17
	bm.height = 0.34
	bball.mesh = bm
	bball.position = Vector3(1.9, 0.17, 2.4)
	bball.material_override = _mat(Color(0.95, 0.55, 0.35), 0.55)
	_lvl.add_child(bball)

	# 地毯条纹（让出口更像一块毯子）
	_add_box(_lvl, Vector3(5.0, 0.034, 1.05), Vector3(3.0, 0.012, 0.42), Color(0.98, 0.84, 0.66), false, "RugStripe1")
	_add_box(_lvl, Vector3(5.0, 0.034, 2.15), Vector3(3.0, 0.012, 0.42), Color(0.98, 0.84, 0.66), false, "RugStripe2")

# ---------- 三只角色 ----------
func _build_chars() -> void:
	for k in [1, 2, 3]:
		var d: Dictionary = CHAR_DEFS[k]
		var c = ToyChar.new()
		c.name = "Char%d" % k
		c.kind = k
		c.char_name = String(d["name"])
		c.move_speed = float(d["speed"])
		c.jump_speed = float(d["jump"])
		c.can_glide = (k == 1)
		c.position = d["spawn"]
		c.collision_layer = 2
		c.collision_mask = 1
		var radius: float = float(d["radius"])
		var height: float = float(d["height"])
		# 碰撞胶囊
		var col := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = radius
		cap.height = height
		col.shape = cap
		col.position = Vector3(0, height * 0.5, 0)
		c.add_child(col)
		# 外观：Model（程序化动效的包裹层）→ Mesh（Tripo GLB 高 1.0 → 缩放到胶囊高；缺失回落胶囊）
		var model := Node3D.new()
		model.name = "Model"
		c.add_child(model)
		var mesh_node: Node3D = null
		var model_path: String = CHAR_MODELS.get(k, "")
		if model_path != "" and ResourceLoader.exists(model_path):
			var ps = load(model_path)
			if ps != null and ps is PackedScene:
				var node = (ps as PackedScene).instantiate()
				if node is Node3D:
					mesh_node = node as Node3D
					mesh_node.name = "Mesh"
					mesh_node.scale = Vector3.ONE * height
					mesh_node.rotation_degrees.y = float(CHAR_MODEL_YAW.get(k, 0.0))
		if mesh_node == null:
			var mi := MeshInstance3D.new()
			mi.name = "Mesh"
			var mesh := CapsuleMesh.new()
			mesh.radius = radius
			mesh.height = height
			mi.mesh = mesh
			mi.position = Vector3(0, height * 0.5, 0)
			mi.material_override = _mat(d["color"], 0.7 if k != 3 else 0.3, 0.0 if k != 3 else 0.75)
			mesh_node = mi
		model.add_child(mesh_node)
		c.model = model
		c.mesh_node = mesh_node
		# 脚下光圈（当前角色可见）
		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = radius * 1.55
		rm.outer_radius = radius * 1.55 + 0.075
		rm.rings = 28
		rm.ring_segments = 10
		ring.mesh = rm
		ring.position = Vector3(0, 0.035, 0)
		ring.material_override = _marker_mat()
		ring.name = "Ring"
		ring.visible = false
		c.add_child(ring)
		# 头顶箭头（当前角色可见）
		var arrow := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.15
		cm.height = 0.3
		arrow.mesh = cm
		arrow.position = Vector3(0, height + 0.5, 0)
		arrow.rotation_degrees = Vector3(180, 0, 0)
		arrow.material_override = _marker_mat()
		arrow.name = "Arrow"
		arrow.visible = false
		c.add_child(arrow)
		add_child(c)
		chars[k] = c
		c.jumped.connect(_on_char_jumped)
		c.landed.connect(_on_char_landed)
		c.glide_changed.connect(_on_char_glide)

# ---------- 键位文案（跟着自定义键变）----------
func _kname(id: String) -> String:
	return Keybinds.key_name(Keybinds.key(id))

## F1 展开的完整键位表（第二行是不变的视角/系统键）
func _help_full_text() -> String:
	return "移动 %s%s%s%s · %s 跳/滑翔 · %s 互动 · %s/%s/%s 切人 · %s 重置 · %s 提示 · %s 镜头模式\n%s" % [
		_kname("up"), _kname("left"), _kname("down"), _kname("right"), _kname("jump"), _kname("interact"),
		_kname("char1"), _kname("char2"), _kname("char3"), _kname("reset"), _kname("tips"), _kname("camera"),
		HELP_FIXED]

## 左下角键帽条的 token 列表（顺序 = 显示顺序）
func _key_hints_tokens() -> Array:
	var t: Array = []
	for id in ["up", "left", "down", "right"]:
		t.append({"k": _kname(id)})
	t.append({"t": "移动"})
	t.append({"sep": true})
	t.append({"k": "Q/E"})
	t.append({"t": "转视角"})
	t.append({"sep": true})
	if Keybinds.key("jump") == KEY_SPACE:
		t.append({"space": true})
	else:
		t.append({"k": _kname("jump")})
	t.append({"t": "跳/滑翔"})
	t.append({"sep": true})
	t.append({"k": _kname("interact"), "hot_id": "interact"})
	t.append({"t": "互动"})
	t.append({"sep": true})
	t.append({"k": _kname("reset")})
	t.append({"t": "重置"})
	t.append({"sep": true})
	t.append({"k": _kname("tips")})
	t.append({"t": "提示"})
	t.append({"sep": true})
	t.append({"k": _kname("camera")})
	t.append({"t": "镜头模式"})
	t.append({"sep": true})
	for id in ["char1", "char2", "char3"]:
		t.append({"k": _kname(id)})
	t.append({"t": "切人"})
	t.append({"sep": true})
	t.append({"k": "Esc"})
	t.append({"t": "菜单"})
	return t

func _key_hints_sig() -> String:
	var s := ""
	for tk in _key_hints_tokens():
		s += str(tk) + "|"
	return s

## 当前角色标记（头顶锥 + 脚下光环）：紫色，加一点自发光，在木色环境里更跳
func _marker_mat() -> StandardMaterial3D:
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.58, 0.30, 0.92)
	mm.roughness = 0.35
	mm.metallic = 0.0
	mm.emission_enabled = true
	mm.emission = Color(0.45, 0.20, 0.85)
	mm.emission_energy_multiplier = 0.55
	return mm

# ---------- HUD ----------
func _make_label(parent: Node, fsize: int, color: Color = Color(0.22, 0.15, 0.08)) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func _btn_style(bg: Color, border: Color, r: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(r)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _make_button(parent: Node, text: String, fs: int, pos: Vector2, sz: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(0.90, 0.84, 0.70))
	b.add_theme_stylebox_override("normal", _btn_style(Color(0.30, 0.21, 0.12, 0.92), Color(0.85, 0.68, 0.40)))
	b.add_theme_stylebox_override("hover", _btn_style(Color(0.40, 0.28, 0.15, 0.96), Color(1.0, 0.82, 0.50)))
	b.add_theme_stylebox_override("pressed", _btn_style(Color(0.22, 0.15, 0.08, 0.96), Color(0.85, 0.68, 0.40)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Hud"
	add_child(layer)
	_hud_layer = layer

	# 左上：三张角色卡（键帽 1/2/3 + 图标 + 中文名；当前那张亮底橙边 + 「当前」标签 + 天性），底下一条「按 1 / 2 / 3 切换角色 · 跟随镜头 · 静音」
	_role_bar = RoleBar.new()
	_role_bar.font = _font
	_role_bar.position = Vector2(24, 14)
	_role_bar.picked.connect(_on_role_picked)
	layer.add_child(_role_bar)

	# 左下角：键位提示条（每个键一块「键帽」小方块，空格是宽键帽 + ␣ 符号）
	_key_hints = KeyHints.new()
	_key_hints.font = _font
	_key_hints.visible = true
	_key_hints.set_tokens(_key_hints_tokens())
	_kh_sig = _key_hints_sig()
	layer.add_child(_key_hints)

	_hud_help = _make_label(layer, 15, Color(0.40, 0.30, 0.18))
	_hud_help.position = Vector2(24, 154)
	_hud_help.text = ""
	_hud_help.visible = false

	# 底部反馈行：只报「刚才发生了什么」，不报「你该做什么」（几秒后自己淡出）
	# 提示条：底部居中的一块「纸色圆角牌」（深棕字、橙边、投影）；一直留到玩家做下一个动作为止
	_toast_bg = Panel.new()
	_toast_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := _btn_style(Color(0.985, 0.935, 0.815, 0.975), Color(0.93, 0.45, 0.22), 20)
	tsb.set_border_width_all(3)
	tsb.shadow_color = Color(0.05, 0.03, 0.01, 0.38)
	tsb.shadow_size = 10
	tsb.content_margin_left = 0
	tsb.content_margin_right = 0
	_toast_bg.add_theme_stylebox_override("panel", tsb)
	_toast_bg.visible = false
	layer.add_child(_toast_bg)
	_toast_lbl = _make_label(layer, 26, Color(0.20, 0.13, 0.07))
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_lbl.visible = false

	# 提示面板（按 H 才展开；键位行里已经有 [H] 提示，右下角不再放按钮）
	_tip_panel = Panel.new()
	_tip_panel.position = Vector2(700, 200)
	_tip_panel.size = Vector2(560, 320)
	_tip_panel.add_theme_stylebox_override("panel", _btn_style(Color(0.17, 0.12, 0.07, 0.95), Color(0.80, 0.63, 0.38), 16))
	_tip_panel.visible = false
	layer.add_child(_tip_panel)
	var tl := _make_label(_tip_panel, 20, Color(0.95, 0.84, 0.62))
	tl.text = "提示"
	tl.position = Vector2(22, 14)
	# 每条提示独占一个「卡片」框：一次只显示最新那一条（新的一条盖掉上一条）
	_tip_card = Panel.new()
	_tip_card.position = Vector2(16, 46)
	_tip_card.size = Vector2(528, 120)
	_tip_card.add_theme_stylebox_override("panel", _btn_style(Color(0.27, 0.20, 0.12, 0.96), Color(0.62, 0.48, 0.29), 12))
	_tip_panel.add_child(_tip_card)
	_tip_text = _make_label(_tip_card, 17, Color(0.96, 0.90, 0.79))
	_tip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_text.position = Vector2(16, 16)
	_tip_text.size = Vector2(496, 100)
	_tip_count = _make_label(_tip_panel, 14, Color(0.72, 0.62, 0.46))
	_tip_count.position = Vector2(22, 250)
	_tip_more = _make_button(_tip_panel, "再看一条  H", 16, Vector2(358, 240), Vector2(180, 44), unlock_next_tip)
	_tip_esc_lbl = _make_label(_tip_panel, 13, Color(0.60, 0.51, 0.38))
	_tip_esc_lbl.text = "Esc 收起"
	_tip_esc_lbl.position = Vector2(22, 286)
	_tip_close_btn = _make_button(_tip_panel, "收起", 15, Vector2(442, 10), Vector2(96, 40), _close_tips)
	_tip_close_btn.visible = false

	_win_layer = CanvasLayer.new()
	_win_layer.visible = false
	add_child(_win_layer)
	_win_bg = ColorRect.new()
	_win_bg.color = Color(0.12, 0.08, 0.04, 0.72)
	_win_bg.position = Vector2(0, 0)
	_win_bg.size = Vector2(1280, 720)
	_win_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE      # 别吃掉「点一下进下一关」的触摸
	_win_layer.add_child(_win_bg)
	_win_title = _make_label(_win_layer, 64, Color(1.0, 0.93, 0.72))
	_win_title.text = "逃出玩具箱！"
	_win_title.position = Vector2(0, 255)
	_win_title.size = Vector2(1280, 100)
	_win_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_win_sub = _make_label(_win_layer, 26, Color(1.0, 0.93, 0.72))
	_win_sub.text = "玩具箱通关 · 按 R 重开"
	_win_sub.position = Vector2(0, 380)
	_win_sub.size = Vector2(1280, 50)
	_win_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_pause_panel(layer)
	_build_keys_panel(layer)
	_layout_hud()

# ---------- ☰ 菜单（触屏与键盘共用：Esc 打开）：保存 / 载入 / 全屏显示 / 重开本关 / 退出 ----------
func _build_pause_panel(layer: CanvasLayer) -> void:
	_pause_layer = layer
	_pause_touch_built = touch_mode
	if _pause_panel != null:
		_pause_panel.queue_free()
		_pause_panel = null
	if _settings_panel != null:
		_settings_panel.queue_free()
		_settings_panel = null
	var big: bool = touch_mode
	var w: float = 620.0 if big else 460.0
	var fs: int = 26 if big else 18
	var bh: float = 66.0 if big else 50.0
	var gap: float = 10.0 if big else 8.0
	var pad: float = 30.0 if big else 24.0
	var bw: float = w - pad * 2.0
	_pause_panel = Panel.new()
	_pause_panel.add_theme_stylebox_override("panel", _btn_style(Color(0.17, 0.12, 0.07, 0.96), Color(0.80, 0.63, 0.38), 18))
	_pause_panel.visible = pause_open and not settings_open
	layer.add_child(_pause_panel)
	var t := _make_label(_pause_panel, 30 if big else 22, Color(0.95, 0.84, 0.62))
	t.text = "菜单"
	t.position = Vector2(pad, 14.0)
	var y: float = (50.0 if big else 40.0) + 10.0
	_make_button(_pause_panel, "继续游戏", fs, Vector2(pad, y), Vector2(bw, bh), toggle_pause)
	y += bh + gap
	_make_button(_pause_panel, "重开本关", fs, Vector2(pad, y), Vector2(bw, bh), _pause_reset)
	y += bh + gap
	_make_button(_pause_panel, "保存游戏", fs, Vector2(pad, y), Vector2(bw, bh), _menu_save)
	y += bh + gap
	_make_button(_pause_panel, "载入游戏", fs, Vector2(pad, y), Vector2(bw, bh), _menu_load)
	y += bh + gap
	_make_button(_pause_panel, "设置", fs, Vector2(pad, y), Vector2(bw, bh), _open_settings)
	y += bh + gap
	_make_button(_pause_panel, "回到标题", fs, Vector2(pad, y), Vector2(bw, bh), _menu_go_title)
	y += bh + gap
	_make_button(_pause_panel, "退出游戏", fs, Vector2(pad, y), Vector2(bw, bh), _menu_quit)
	y += bh + gap
	y += gap * 0.4
	_pause_note = _make_label(_pause_panel, 15 if big else 12, Color(0.64, 0.55, 0.42))
	_pause_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_note.position = Vector2(pad, y)
	_pause_note.size = Vector2(bw, 48.0)
	_pause_panel.size = Vector2(w, y + 48.0 + 12.0)
	_build_settings_panel(layer)

## 「设置」子面板：静音开关 + 全屏开关 + 操作设置（键鼠）+ 返回
func _build_settings_panel(layer: CanvasLayer) -> void:
	var big: bool = touch_mode
	var w: float = 620.0 if big else 460.0
	var fs: int = 26 if big else 18
	var bh: float = 66.0 if big else 50.0
	var gap: float = 10.0 if big else 8.0
	var pad: float = 30.0 if big else 24.0
	var bw: float = w - pad * 2.0
	var swh: float = (bh + 26.0) if big else (bh + 4.0)
	_settings_panel = Panel.new()
	_settings_panel.add_theme_stylebox_override("panel", _btn_style(Color(0.17, 0.12, 0.07, 0.97), Color(0.80, 0.63, 0.38), 18))
	_settings_panel.visible = pause_open and settings_open
	layer.add_child(_settings_panel)
	var t := _make_label(_settings_panel, 30 if big else 22, Color(0.95, 0.84, 0.62))
	t.text = "设置"
	t.position = Vector2(pad, 14.0)
	var y: float = (50.0 if big else 40.0) + 10.0
	_pause_mute_btn = SwitchBtn.new()
	_pause_mute_btn.font = _font
	_pause_mute_btn.label = "静音"
	_pause_mute_btn.fsize = (36 if big else 22)
	_pause_mute_btn.track_w = 96.0 if big else 64.0
	_pause_mute_btn.track_h = 52.0 if big else 34.0
	_pause_mute_btn.position = Vector2(pad, y)
	_pause_mute_btn.size = Vector2(bw, swh)
	_pause_mute_btn.switched.connect(_settings_mute)
	_settings_panel.add_child(_pause_mute_btn)
	y += swh + gap
	_pause_fs_btn = SwitchBtn.new()
	_pause_fs_btn.font = _font
	_pause_fs_btn.label = "全屏显示"
	_pause_fs_btn.fsize = (36 if big else 22)
	_pause_fs_btn.track_w = 96.0 if big else 64.0
	_pause_fs_btn.track_h = 52.0 if big else 34.0
	_pause_fs_btn.position = Vector2(pad, y)
	_pause_fs_btn.size = Vector2(bw, swh)
	_pause_fs_btn.switched.connect(_menu_fullscreen)
	_settings_panel.add_child(_pause_fs_btn)
	y += swh + gap
	if not big:
		_make_button(_settings_panel, "操作设置", fs, Vector2(pad, y), Vector2(bw, bh), _open_keys_panel)   # 触屏没有键盘，这一项只在键鼠菜单里
		y += bh + gap
	_make_button(_settings_panel, "返回", fs, Vector2(pad, y), Vector2(bw, bh), _close_settings)
	y += bh + gap
	_settings_panel.size = Vector2(w, y + 10.0)

func _open_settings() -> void:
	settings_open = true
	if _pause_panel != null:
		_pause_panel.visible = false
	if _settings_panel != null:
		_settings_panel.visible = true
	if _pause_mute_btn != null:
		_pause_mute_btn.set_on_no_signal(audio != null and audio.muted)
	if _pause_fs_btn != null:
		_pause_fs_btn.set_on_no_signal(is_fullscreen())
	_layout_hud()

func _close_settings() -> void:
	settings_open = false
	if _settings_panel != null:
		_settings_panel.visible = false
	if pause_open and _pause_panel != null:
		_pause_panel.visible = true
	_layout_hud()

# ---------- 操作设置（自定义按键）----------
func _build_keys_panel(layer: CanvasLayer) -> void:
	_key_btns = {}
	_keys_panel = Panel.new()
	_keys_panel.size = Vector2(660, 512)
	_keys_panel.add_theme_stylebox_override("panel", _btn_style(Color(0.17, 0.12, 0.07, 0.97), Color(0.80, 0.63, 0.38), 18))
	_keys_panel.visible = false
	layer.add_child(_keys_panel)
	var t := _make_label(_keys_panel, 26, Color(0.95, 0.84, 0.62))
	t.text = "操作设置"
	t.position = Vector2(26, 14)
	var sub := _make_label(_keys_panel, 15, Color(0.82, 0.72, 0.55))
	sub.text = "点一下右边某个键，再按键盘上的新键（Esc 取消）；重键会互相对调"
	sub.position = Vector2(26, 52)
	var acts: Array = Keybinds.ACTIONS
	for i in acts.size():
		var a: Dictionary = acts[i]
		var col: int = i / 6
		var row: int = i % 6
		var x: float = 26.0 + float(col) * 312.0
		var y: float = 92.0 + float(row) * 46.0
		var l := _make_label(_keys_panel, 16, Color(0.95, 0.88, 0.74))
		l.text = String(a["name"])
		l.position = Vector2(x, y + 7.0)
		var b := _make_button(_keys_panel, Keybinds.key_name(Keybinds.key(String(a["id"]))), 15, Vector2(x + 176.0, y), Vector2(120, 36), _begin_rebind.bind(String(a["id"])))
		_key_btns[String(a["id"])] = b
	_keys_hint_lbl = _make_label(_keys_panel, 14, Color(0.72, 0.62, 0.46))
	_keys_hint_lbl.text = "还没有改动；当前键位已自动保存到这台设备上"
	_keys_hint_lbl.position = Vector2(26, 372)
	_keys_hint_lbl.size = Vector2(608, 22)
	var fix := _make_label(_keys_panel, 12, Color(0.60, 0.51, 0.38))
	fix.text = "固定键：Q / E 转镜头 · Z / X 俯仰 · V 复位视角 · F1 键位表 · Esc 菜单 · M 静音"
	fix.position = Vector2(26, 398)
	_make_button(_keys_panel, "恢复默认", 16, Vector2(26, 440), Vector2(160, 44), _keys_defaults)
	_make_button(_keys_panel, "返回", 16, Vector2(474, 440), Vector2(160, 44), _close_keys_panel)
	_layout_hud()

func _open_keys_panel() -> void:
	if _keys_panel == null:
		return
	_keys_open = true
	_rebind_action = ""
	_keys_panel.visible = true
	if _pause_panel != null:
		_pause_panel.visible = false
	if _settings_panel != null:
		_settings_panel.visible = false
	_keys_hint_lbl.text = "点一下右边某个键，再按键盘上的新键（Esc 取消）"
	_refresh_key_btns()

func _close_keys_panel() -> void:
	_keys_open = false
	_rebind_action = ""
	if _keys_panel != null:
		_keys_panel.visible = false
	if pause_open:
		if settings_open and _settings_panel != null:
			_settings_panel.visible = true
		elif _pause_panel != null:
			_pause_panel.visible = true
	_refresh_key_btns()

func _begin_rebind(id: String) -> void:
	_rebind_action = id
	_keys_hint_lbl.text = "正在设置「%s」…… 按下键盘上的新键（Esc 取消）" % Keybinds.action_name(id)
	_refresh_key_btns()

func _refresh_key_btns() -> void:
	for id in _key_btns:
		var b: Button = _key_btns[id]
		b.text = "按新键…" if id == _rebind_action else Keybinds.key_name(Keybinds.key(String(id)))
		b.disabled = (_rebind_action != "" and id != _rebind_action)

func _keys_defaults() -> void:
	_rebind_action = ""
	Keybinds.reset_all()
	_keys_hint_lbl.text = "已恢复默认键位：W A S D 走 · 空格 跳/滑翔 · F 互动 · 1/2/3 切人 · R 重置 · H 提示 · C 镜头模式"
	_refresh_key_btns()
	_update_hud()

## 这个键是不是「玩法动作键」（按下它会收起提示牌；转镜头等不算）
func _is_gameplay_key(kc: int) -> bool:
	for id in ["up", "down", "left", "right", "jump", "interact", "char1", "char2", "char3", "reset"]:
		if kc == Keybinds.key(id):
			return true
	return kc in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE]

func toggle_pause() -> void:
	if _pause_panel == null or title_open:
		return
	if not pause_open and _keys_open:
		_close_keys_panel()
	pause_open = not pause_open
	if not pause_open:
		settings_open = false                       # 关菜单时「设置」也一起收掉
		if _settings_panel != null:
			_settings_panel.visible = false
	_pause_panel.visible = pause_open and not settings_open
	if pause_open:
		_close_tips()
		if _pause_mute_btn != null:
			_pause_mute_btn.set_on_no_signal(audio != null and audio.muted)
		if _pause_fs_btn != null:
			_pause_fs_btn.set_on_no_signal(is_fullscreen())
		if _pause_note != null:
			if touch_mode:
				_pause_note.text = "存档保存在本机（这台设备上）· 手机：左边摇杆走 · 右下 互动/跳 · 空白处拖动转镜头"
			else:
				_pause_note.text = "存档保存在本机（这台设备上）· Esc 开/关菜单 · R 重开本关 · M 静音"
		_layout_hud()

func _pause_reset() -> void:
	toggle_pause()
	reset_room()

func _settings_mute(on: bool) -> void:
	if audio != null and audio.muted != on:
		audio.toggle_mute()
	_update_hud()

# ---------- 标题页（landing）：大标题 + 开始游戏 + 选择关卡（进度存 user://progress.json）----------
func _load_progress() -> void:
	unlocked_level = 1
	if FileAccess.file_exists(PROGRESS_PATH):
		var f := FileAccess.open(PROGRESS_PATH, FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(d) == TYPE_DICTIONARY:
				unlocked_level = clampi(int(d.get("unlocked", 1)), 1, 3)

func _save_progress() -> void:
	var f := FileAccess.open(PROGRESS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"unlocked": unlocked_level}))
		f.close()

## 通关第 n 关 → 解锁下一关（通关第三关后停在 3）
func _mark_cleared(n: int) -> void:
	if n >= unlocked_level and unlocked_level < 3:
		unlocked_level = mini(3, n + 1)
		_save_progress()

func _style_title_primary(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _btn_style(Color(0.93, 0.48, 0.20, 0.97), Color(1.0, 0.88, 0.62), 22))
	b.add_theme_stylebox_override("hover", _btn_style(Color(1.0, 0.58, 0.26, 1.0), Color(1.0, 0.94, 0.74), 22))
	b.add_theme_stylebox_override("pressed", _btn_style(Color(0.78, 0.38, 0.14, 1.0), Color(1.0, 0.88, 0.62), 22))
	b.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))

func _title_gradient(flip: bool) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0.95, 0.95, 0.95, 0.0) if flip else Color(0.04, 0.025, 0.01, 0.72))
	g.set_color(1, Color(0.04, 0.025, 0.01, 0.72) if flip else Color(0.95, 0.95, 0.95, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 4
	gt.height = 128
	gt.fill_from = Vector2(0.0, 0.0)
	gt.fill_to = Vector2(0.0, 1.0)
	return gt

func _build_title() -> void:
	if _title_layer != null:
		_title_layer.queue_free()
		_title_layer = null
	_title_ls_btns = []
	_title_touch_built = touch_mode
	var big: bool = touch_mode
	_title_layer = CanvasLayer.new()
	_title_layer.name = "Title"
	_title_layer.layer = 6
	_title_layer.visible = title_open
	add_child(_title_layer)
	_title_root = Control.new()
	_title_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_title_root.size = Vector2(1280, 720)
	_title_layer.add_child(_title_root)
	_title_shade = ColorRect.new()
	_title_shade.color = Color(0.06, 0.04, 0.02, 0.16)
	_title_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_root.add_child(_title_shade)
	_title_band_top = TextureRect.new()
	_title_band_top.texture = _title_gradient(false)
	_title_band_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_band_top.stretch_mode = TextureRect.STRETCH_SCALE
	_title_root.add_child(_title_band_top)
	_title_band_bot = TextureRect.new()
	_title_band_bot.texture = _title_gradient(true)
	_title_band_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_band_bot.stretch_mode = TextureRect.STRETCH_SCALE
	_title_root.add_child(_title_band_bot)

	_font_title = _load_font_or("res://assets/fonts/Title.ttf", _font)
	_font_title_en = _load_font_or("res://assets/fonts/TitleLatin.ttf", _font)
	# _title_big 只当「模板/兜底」（保存文案、量字号）；真正显示的是下面 _title_hand 的 6 个字
	_title_big = _make_label(_title_root, 108, Color(1.0, 0.96, 0.84))
	_title_big.text = TITLE_CN
	_title_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_big.add_theme_font_override("font", _font_title)
	_title_big.add_theme_color_override("font_outline_color", Color(0.22, 0.11, 0.04, 0.95))
	_title_big.add_theme_constant_override("outline_size", 18)
	_title_big.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.0, 0.55))
	_title_big.add_theme_constant_override("shadow_offset_x", 0)
	_title_big.add_theme_constant_override("shadow_offset_y", 8)
	_title_big.visible = false
	_title_hand = Control.new()
	_title_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_root.add_child(_title_hand)
	_title_chars = []
	for i in TITLE_CN.length():
		var tl := Label.new()
		tl.text = TITLE_CN.substr(i, 1)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tl.add_theme_font_override("font", _font_title)
		tl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
		tl.add_theme_color_override("font_outline_color", Color(0.22, 0.11, 0.04, 0.95))
		tl.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.0, 0.55))
		tl.add_theme_constant_override("shadow_offset_x", 0)
		tl.add_theme_constant_override("shadow_offset_y", 8)
		tl.add_theme_constant_override("shadow_outline_size", 0)
		_title_hand.add_child(tl)
		_title_chars.append(tl)

	_title_en = _make_label(_title_root, 30, Color(1.0, 0.84, 0.52))
	_title_en.add_theme_font_override("font", _font_title_en)
	_title_en.text = TITLE_EN
	_title_en.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_en.add_theme_color_override("font_outline_color", Color(0.22, 0.11, 0.04, 0.9))
	_title_en.add_theme_constant_override("outline_size", 8)

	_title_btn_start = _make_button(_title_root, "开始游戏", 38, Vector2.ZERO, Vector2(340, 78), _title_start)
	_style_title_primary(_title_btn_start)
	_title_btn_levels = _make_button(_title_root, "选择关卡", 28, Vector2.ZERO, Vector2(340, 64), _open_level_select)

	_title_hint = _make_label(_title_root, 18, Color(0.98, 0.92, 0.78))
	_title_hint.text = "按 Enter 或 空格 也可以开始"
	_title_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_hint.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.03, 0.85))
	_title_hint.add_theme_constant_override("outline_size", 6)
	_title_hint.visible = not big

	_title_ver = _make_label(_title_root, 15, Color(0.92, 0.85, 0.70, 0.85))
	_title_ver.text = "Paper · Wood · Metal"
	_title_ver.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.03, 0.7))
	_title_ver.add_theme_constant_override("outline_size", 4)

	# 选择关卡面板
	_title_ls_panel = Panel.new()
	_title_ls_panel.add_theme_stylebox_override("panel", _btn_style(Color(0.17, 0.12, 0.07, 0.97), Color(0.80, 0.63, 0.38), 18))
	_title_ls_panel.visible = false
	_title_root.add_child(_title_ls_panel)
	_title_ls_head = _make_label(_title_ls_panel, 28 if big else 22, Color(0.95, 0.84, 0.62))
	_title_ls_head.text = "选择关卡"
	_title_ls_head.position = Vector2(26, 14)
	var fs: int = 26 if big else 18
	var bh: float = 62.0 if big else 48.0
	var gap: float = 10.0 if big else 8.0
	for i in 3:
		var b := _make_button(_title_ls_panel, TITLE_LEVELS[i], fs, Vector2(24, 0), Vector2(100, bh), Callable(self, "_title_pick_level").bind(i + 1))
		b.add_theme_stylebox_override("disabled", _btn_style(Color(0.21, 0.17, 0.13, 0.90), Color(0.42, 0.36, 0.28), 10))
		b.add_theme_color_override("font_disabled_color", Color(0.62, 0.55, 0.44))
		_title_ls_btns.append(b)
	_title_ls_note = _make_label(_title_ls_panel, 14 if big else 12, Color(0.64, 0.55, 0.42))
	_title_ls_note.text = "通关上一关才能进下一关"
	_title_ls_back = _make_button(_title_ls_panel, "返回", fs, Vector2(24, 0), Vector2(100, bh), _close_level_select)
	_layout_title()

func _layout_title() -> void:
	if _title_root == null:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_title_root.size = vp
	_title_shade.position = Vector2.ZERO
	_title_shade.size = vp
	var band_h: float = vp.y * 0.46
	_title_band_top.position = Vector2(0, 0)
	_title_band_top.size = Vector2(vp.x, band_h)
	_title_band_bot.position = Vector2(0, vp.y - band_h)
	_title_band_bot.size = Vector2(vp.x, band_h)
	var fs_big: int = clampi(int(vp.x / 6.6), 34, 130)
	_title_big.add_theme_font_size_override("font_size", fs_big)
	_title_big.add_theme_constant_override("outline_size", int(clampf(fs_big * 0.17, 6.0, 22.0)))
	_title_big.position = Vector2(0, vp.y * 0.12)
	_title_big.size = Vector2(vp.x, int(fs_big * 1.4))
	_layout_title_hand(vp, fs_big, vp.y * 0.12)
	var fs_en: int = clampi(int(vp.x / 25.0), 18, 52)
	_title_en.add_theme_font_size_override("font_size", fs_en)
	_title_en.add_theme_constant_override("outline_size", int(clampf(fs_en * 0.25, 4.0, 10.0)))
	_title_en.position = Vector2(0, vp.y * 0.12 + fs_big * 1.4)
	_title_en.size = Vector2(vp.x, int(fs_en * 1.7))
	var bw: float = clampf(vp.x * 0.30, 220.0, 400.0)
	var bh: float = clampf(vp.y * 0.105, 54.0, 80.0)
	var gap: float = bh * 0.24
	var bh2: float = bh * 0.82
	var y: float = vp.y * 0.60
	_title_btn_start.size = Vector2(bw, bh)
	_title_btn_start.position = Vector2((vp.x - bw) * 0.5, y)
	_title_btn_start.add_theme_font_size_override("font_size", int(clampf(bh * 0.50, 22.0, 40.0)))
	_title_btn_levels.size = Vector2(bw, bh2)
	_title_btn_levels.position = Vector2((vp.x - bw) * 0.5, y + bh + gap)
	_title_btn_levels.add_theme_font_size_override("font_size", int(clampf(bh2 * 0.48, 18.0, 30.0)))
	var fs_hint: int = int(clampf(vp.x / 62.0, 12.0, 20.0))
	_title_hint.add_theme_font_size_override("font_size", fs_hint)
	_title_hint.position = Vector2(0, y + bh + gap + bh2 + gap * 0.9)
	_title_hint.size = Vector2(vp.x, int(fs_hint * 1.6))
	_title_ver.position = Vector2(22, vp.y - 30)
	_title_ver.size = Vector2(320, 20)
	# 选择关卡面板
	if _title_ls_panel != null:
		var pw: float = clampf(vp.x * 0.42, 300.0, 520.0)
		var pad: float = 24.0
		var pw2: float = pw - pad * 2.0
		var yy: float = 54.0
		for b in _title_ls_btns:
			var bb: Button = b
			bb.position = Vector2(pad, yy)
			bb.size = Vector2(pw2, bb.size.y)
			yy += bb.size.y + 8.0
		if _title_ls_note != null:
			_title_ls_note.position = Vector2(pad + 4, yy + 2.0)
			_title_ls_note.size = Vector2(pw2, 20.0)
		yy += 28.0
		if _title_ls_back != null:
			_title_ls_back.position = Vector2(pad, yy)
			_title_ls_back.size = Vector2(pw2, _title_ls_back.size.y)
			yy += _title_ls_back.size.y + 18.0
		_title_ls_panel.size = Vector2(pw, yy)
		_title_ls_panel.position = Vector2((vp.x - pw) * 0.5, (vp.y - yy) * 0.5)

## 手绘化主标题：6 个字各一个 Label，逐字微旋转 + 上下错落 + 字距收紧（0.93）
func _layout_title_hand(vp: Vector2, fs_big: int, top: float) -> void:
	if _title_hand == null or _title_chars.size() == 0:
		return
	var overlap: float = TITLE_OVERLAP
	var ws: Array = []
	var total: float = 0.0
	for i in TITLE_CN.length():
		var w: float = _font_title.get_string_size(TITLE_CN.substr(i, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs_big).x
		ws.append(w)
		total += w * overlap
	var x: float = (vp.x - total) * 0.5 - fs_big * 0.12
	var k: float = fs_big / 130.0
	var ol: int = int(clampf(fs_big * 0.17, 6.0, 22.0)) + 2
	for i in _title_chars.size():
		var l: Label = _title_chars[i]
		l.add_theme_font_size_override("font_size", fs_big)
		l.add_theme_constant_override("outline_size", ol)
		l.add_theme_constant_override("shadow_offset_y", int(round(8.0 * k)))
		var w: float = ws[i] if i < ws.size() else fs_big
		l.size = Vector2(w + fs_big * 0.6, fs_big * 1.4)
		l.position = Vector2(x - fs_big * 0.3, top + float(TITLE_DYS[i % TITLE_DYS.size()]) * k)
		l.pivot_offset = l.size * 0.5
		l.rotation_degrees = float(TITLE_ROTS[i % TITLE_ROTS.size()])
		x += w * overlap

func _show_title() -> void:
	title_open = true
	title_ls_open = false
	tips_open = false
	help_open = false
	if pause_open:
		pause_open = false
		settings_open = false
	InputState.reset()
	for key in chars:
		var c = chars[key]
		c.active = false
		c.velocity = Vector3.ZERO
		c.in_wind = false
		c.in_water = false
	_toast_show = false
	if _toast_bg != null:
		_toast_bg.visible = false
	if _toast_lbl != null:
		_toast_lbl.visible = false
	if _hud_layer != null:
		_hud_layer.visible = false
	if _touch != null:
		_touch.visible = false
	if _win_layer != null:
		_win_layer.visible = false
	if _pause_layer != null:
		_pause_layer.visible = false
	if _title_layer != null:
		_title_layer.visible = true
	if _title_ls_panel != null:
		_title_ls_panel.visible = false
	# 背景：关卡场景里低机位 3/4 全景，镜头左右慢慢摇
	_title_t = 0.0
	if cam_rig != null:
		cam_rig.set_home(Vector3(-0.1, 1.05, 0.5), 28.0, 15.5)
		cam_rig.yaw_desired = 0.0
		cam_rig.locked = true
	if audio != null:
		audio.set_gliding(false)
	_layout_hud()

func _hide_title() -> void:
	if not title_open:
		return
	title_open = false
	title_ls_open = false
	if _title_layer != null:
		_title_layer.visible = false
	if _hud_layer != null:
		_hud_layer.visible = true
	if _touch != null:
		_touch.visible = true
	if _pause_layer != null:
		_pause_layer.visible = true
	if cam_rig != null:
		cam_rig.locked = false
	if _role_bar != null:
		_role_bar.visible = not touch_mode
	if _key_hints != null:
		_key_hints.visible = not touch_mode

func _title_start() -> void:
	if not title_open:
		return
	if audio != null:
		audio.play("switch", 1.0, -4.0)
	_hide_title()
	goto_level(unlocked_level)

func _open_level_select() -> void:
	if not title_open:
		return
	title_ls_open = true
	for i in _title_ls_btns.size():
		var b: Button = _title_ls_btns[i]
		var un: bool = (i + 1) <= unlocked_level
		b.disabled = not un
		b.text = TITLE_LEVELS[i] if un else TITLE_LEVELS[i] + "（未解锁）"
	if _title_ls_panel != null:
		_title_ls_panel.visible = true

func _close_level_select() -> void:
	title_ls_open = false
	if _title_ls_panel != null:
		_title_ls_panel.visible = false

func _title_pick_level(n: int) -> void:
	if not title_open or n < 1 or n > unlocked_level:
		return
	if audio != null:
		audio.play("switch", 1.0, -4.0)
	_hide_title()
	goto_level(n)

func _menu_go_title() -> void:
	if pause_open:
		toggle_pause()
	goto_level(1)
	_show_title()

# ---------- 存档（存玩家本机：user://save.json）----------
const SAVE_PATH := "user://save.json"
const PROGRESS_PATH := "user://progress.json"      # 通关进度：unlocked = 已解锁到第几关（1..3）

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func _save_dict() -> Dictionary:
	var pos := {}
	for key in [1, 2, 3]:
		if chars.has(key):
			var p: Vector3 = chars[key].position
			pos[str(key)] = [p.x, p.y, p.z]
	var bpos := []
	for b in _l3_blocks:
		var bn: Node3D = b["node"]
		if bn != null:
			bpos.append([bn.position.x, bn.position.z])
	return {
		"v": 1,
		"level": level,
		"active": active_kind,
		"l1": {"latch_open": latch_open, "vine_grown": vine_grown, "gate_open": gate_open, "gate_propped": gate_propped},
		"l2": {"drawer_open": drawer_open, "battery_in": battery_in, "plugged": plugged, "desk_vine": desk_vine},
		"l3": {"pump_on": pump_on, "board_dock": board_dock, "screen_state": screen_state, "window_open": window_open, "blocks": bpos},
		"pos": pos,
	}

func save_game() -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(_save_dict()))
	f.close()
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(d) != TYPE_DICTIONARY:
		return false
	var lv: int = int(d.get("level", 1))
	if lv < 1 or lv > 3:
		lv = 1
	goto_level(lv)                      # 先把这一关复原（机关/角色都回初始），再把存档里的进度摆回去
	_apply_saved_state(d)
	return true

## 把存档里的进度「摆回」刚重建好的关卡（只动状态与对应外观，不播音效、不弹提示）
func _apply_saved_state(d: Dictionary) -> void:
	var l1: Dictionary = d.get("l1", {})
	var l2: Dictionary = d.get("l2", {})
	if level == 1:
		if bool(l1.get("latch_open", false)):
			latch_open = true
			if _latch != null:
				_latch.visible = false
			if _latch_fallen != null:
				_latch_fallen.visible = true
		if bool(l1.get("vine_grown", false)):
			vine_grown = true
			if _vine_root != null:
				_vine_root.visible = true
				_vine_root.scale = Vector3.ONE
		if bool(l1.get("gate_propped", false)):
			gate_propped = true
			latch_open = true
		if bool(l1.get("gate_open", false)):
			gate_open = true
			if _hinge != null:
				_hinge.rotation.z = deg_to_rad(GATE_OPEN_DEG)
	elif level == 2:
		if bool(l2.get("drawer_open", false)):
			drawer_open = true
			if _drawer != null:
				_drawer.position.z = 0.75
			if _drawer_tray != null:
				_drawer_tray.visible = true
			if _battery != null:
				_battery.visible = true
		if bool(l2.get("battery_in", false)):
			battery_in = true
			if _battery != null:
				_battery.visible = false
			if _gap_spark != null:
				_gap_spark.visible = true
		_set_plugged(bool(l2.get("plugged", true)))
		if bool(l2.get("desk_vine", false)):
			desk_vine = true
			if _desk_vine != null:
				_desk_vine.visible = true
				_desk_vine.scale = Vector3.ONE
	else:
		var l3: Dictionary = d.get("l3", {})
		if not bool(l3.get("pump_on", true)):
			pump_on = false
			if _bubbles != null:
				_bubbles.emitting = false
		var bd: String = String(l3.get("board_dock", "B"))
		if bd != "A" and bd != "B":
			bd = "B"
		if bd == "A" or bd == "B":
			board_dock = bd
			if _board != null:
				_board.position.z = L3_BOARD_Z_A if bd == "A" else L3_BOARD_Z_B
		var ss: String = String(l3.get("screen_state", "on"))
		if ss == "fallen" and _screen != null:
			screen_state = "fallen"
			_screen.position = Vector3(10.55, -0.12, 4.75)
			_screen.rotation_degrees.z = 74.0
			if _l3_moon_light != null:
				_l3_moon_light.light_energy = 2.3
		if bool(l3.get("window_open", false)) and _win_sash != null:
			window_open = true
			_win_sash.position.z += 0.62
		var bl: Array = l3.get("blocks", [])
		if bl.size() == _l3_blocks.size():
			for bi in range(_l3_blocks.size()):
				var bn2: Node3D = _l3_blocks[bi]["node"]
				var bp: Array = bl[bi]
				if bn2 != null and bp.size() == 2:
					bn2.position.x = float(bp[0])
					bn2.position.z = float(bp[1])
	var pos: Dictionary = d.get("pos", {})
	for key in [1, 2, 3]:
		if not chars.has(key):
			continue
		var arr = pos.get(str(key), null)
		if typeof(arr) == TYPE_ARRAY and arr.size() == 3:
			chars[key].position = Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
			chars[key].velocity = Vector3.ZERO
			chars[key].in_wind = false
	var act: int = int(d.get("active", 1))
	if chars.has(act):
		set_active(act, true)

func _menu_save() -> void:
	var ok: bool = save_game()
	if pause_open:
		toggle_pause()
	if ok:
		_toast("已保存进度（保存在这台设备上）")
	else:
		_toast("保存失败：写不了存档")

func _menu_load() -> void:
	if not has_save():
		if pause_open:
			toggle_pause()
		_toast("还没有存档——先「保存游戏」")
		return
	if pause_open:
		toggle_pause()
	if load_game():
		_toast("已载入存档")
	else:
		_toast("读档失败：存档损坏了")

func _menu_quit() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.close()")            # 浏览器一般只允许脚本关自己开的页；关不掉就给个提示
		if pause_open:
			toggle_pause()
		_toast("如果页面没关掉：可以直接关标签页。下次记得先「保存游戏」")
	else:
		get_tree().quit()

# ---------- 进游戏自动全屏（横屏）----------
## 浏览器要求「全屏」必须由用户手势触发：加载完先试一次（多数会被拦），拦了就等第一次点击/按键/触摸再进。
func _web_auto_fullscreen() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
	(function(){
		window.__pwAutoFs = true;
		function lock(){
			try {
				if (screen.orientation && screen.orientation.lock) { screen.orientation.lock('landscape').catch(function(){}); }
			} catch(e){}
		}
		function go(){
			try {
				var el = document.documentElement;
				if (document.fullscreenElement || document.webkitFullscreenElement) { lock(); return true; }
				if (el.requestFullscreen) { el.requestFullscreen().then(lock).catch(function(){}); }
				else if (el.webkitRequestFullscreen) { el.webkitRequestFullscreen(); lock(); }
			} catch(e){}
			return false;
		}
		window.__pwGo = go;
		go();   // 加载后先试一次（多数浏览器会拒绝，需要手势）
		// 首次触摸 / 点击 / 按键（capture 阶段，抢在引擎 consume 之前）→ 进全屏 + 锁横屏；真进去了才撤监听
		var evs = ['pointerdown', 'touchstart', 'touchend', 'pointerup', 'click', 'keydown'];
		var opts = {capture: true, passive: true};
		function cleanup(){ for (var i = 0; i < evs.length; i++) window.removeEventListener(evs[i], onGesture, opts); }
		function onGesture(){ try { go(); } catch(e){} if (document.fullscreenElement || document.webkitFullscreenElement) cleanup(); }
		for (var i = 0; i < evs.length; i++) window.addEventListener(evs[i], onGesture, opts);
		document.addEventListener('fullscreenchange', function(){ if (document.fullscreenElement) { lock(); cleanup(); } });
		document.addEventListener('webkitfullscreenchange', function(){ if (document.webkitFullscreenElement) { lock(); cleanup(); } });
	})();
	""")

# ---------- 全屏（设置里那个勾）----------
func is_fullscreen() -> bool:
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("!!(document.fullscreenElement)")
		return bool(r) if r != null else false
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

func _menu_fullscreen(on: bool) -> void:
	if OS.has_feature("web"):
		if on:
			JavaScriptBridge.eval("document.documentElement.requestFullscreen && document.documentElement.requestFullscreen().catch(function(){})")
		else:
			JavaScriptBridge.eval("if (document.fullscreenElement && document.exitFullscreen) document.exitFullscreen()")
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)

# ---------- 触屏模式 / HUD 重排（不同宽高比下都贴边）----------
func set_touch_mode(on: bool) -> void:
	touch_mode = on
	if _pause_layer != null and _pause_touch_built != on:
		_build_pause_panel(_pause_layer)          # 触屏：菜单字号更大、全屏显示那一行最大
	if _title_layer != null and _title_touch_built != on:
		_build_title()
	if _role_bar != null:
		_role_bar.visible = not on
	if _key_hints != null:
		_key_hints.visible = not on
	if _hud_help != null and on:
		_hud_help.visible = false
	if _tip_close_btn != null:
		_tip_close_btn.visible = on
	if _tip_esc_lbl != null:
		_tip_esc_lbl.visible = not on
	if tips_open:
		_refresh_tips()
	_layout_hud()

func _layout_hud() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if _toast_show:
		_layout_toast()
	if _key_hints != null:
		_key_hints.position = Vector2(24.0, vp.y - _key_hints.size.y - 18.0)
		if _hud_help != null and help_open:
			_hud_help.position = Vector2(24.0, vp.y - _key_hints.size.y - 18.0 - 58.0)
	if _tip_panel != null:
		if touch_mode:
			_tip_panel.position = Vector2((vp.x - _tip_panel.size.x) * 0.5, (vp.y - _tip_panel.size.y) * 0.5)
		else:
			_tip_panel.position = Vector2(minf(752.0, vp.x - _tip_panel.size.x - 22.0), minf(296.0, vp.y - _tip_panel.size.y - 22.0))
	if _pause_panel != null:
		_pause_panel.position = Vector2((vp.x - _pause_panel.size.x) * 0.5, (vp.y - _pause_panel.size.y) * 0.5)
	if _settings_panel != null:
		_settings_panel.position = Vector2((vp.x - _settings_panel.size.x) * 0.5, (vp.y - _settings_panel.size.y) * 0.5)
	if _keys_panel != null:
		_keys_panel.position = Vector2((vp.x - _keys_panel.size.x) * 0.5, (vp.y - _keys_panel.size.y) * 0.5)
	if _win_bg != null:
		_win_bg.size = vp
	if _win_title != null:
		_win_title.position = Vector2(0.0, vp.y * 0.34)
		_win_title.size = Vector2(vp.x, 100.0)
	if _win_sub != null:
		_win_sub.position = Vector2(0.0, vp.y * 0.34 + 128.0)
		_win_sub.size = Vector2(vp.x, 50.0)
	_layout_title()

# ---------- 提示（💡）：按 H（或触屏右上灯泡）展开，一层一条逐步解锁 ----------
func toggle_tips() -> void:
	if not tips_open:
		tips_open = true
		tips_unlocked = maxi(tips_unlocked, 1)
		_refresh_tips()
		return
	unlock_next_tip()

func unlock_next_tip() -> void:
	if not tips_open:
		toggle_tips()
		return
	if tips_unlocked < TIP_TOTAL:
		tips_unlocked += 1
		_refresh_tips()
	else:
		_close_tips()

func _close_tips() -> void:
	tips_open = false
	if _tip_panel != null:
		_tip_panel.visible = false

func _refresh_tips() -> void:
	if _tip_panel == null:
		return
	var layers: Array = _tip_layers()
	var n: int = clampi(tips_unlocked, 1, layers.size())
	# 一次只显示一条：新解锁的那条整块盖掉上一条（不再把看过的都堆在一起）
	var txt: String = String(layers[n - 1])
	_tip_text.text = txt
	var tw: float = 496.0
	var th: float = 26.0
	if _font != null:
		th = _font.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, tw, 17).y
	th = maxf(th, 26.0)
	_tip_text.position = Vector2(16.0, 16.0)
	_tip_text.size = Vector2(tw, th)
	_tip_text.size = Vector2(tw, th)          # 同上：autowrap Label 要连设两次 size 才稳定
	var ch: float = th + 34.0
	if _tip_card != null:
		_tip_card.position = Vector2(16.0, 46.0)
		_tip_card.size = Vector2(528.0, ch)
	var foot_y: float = 46.0 + ch + 10.0
	_tip_count.text = "第 %d / %d 条" % [n, layers.size()]
	_tip_more.text = ("再看一条" if touch_mode else "再看一条  H") if n < layers.size() else ("收起" if touch_mode else "收起  H")
	if _tip_more.text.begins_with("收起") and touch_mode and _tip_close_btn != null:
		_tip_more.visible = false        # 触屏：右上角已经有「收起」，底下这个就不重复了
	else:
		_tip_more.visible = true
	_tip_count.position = Vector2(22.0, foot_y + 10.0)
	_tip_more.position = Vector2(_tip_panel.size.x - 22.0 - 180.0, foot_y)
	if _tip_esc_lbl != null:
		_tip_esc_lbl.position = Vector2(22.0, foot_y + 46.0)
	if _tip_close_btn != null:
		_tip_close_btn.position = Vector2(_tip_panel.size.x - 22.0 - 96.0, 10.0)
	var ph: float = foot_y + 44.0 + 16.0
	_tip_panel.size = Vector2(_tip_panel.size.x, ph)
	if touch_mode:
		_layout_hud()
	_tip_panel.visible = tips_open

## 四层提示：目标 → 观察 → 天性 → 下一步（只有最后一层才说做法）
func _tip_layers() -> Array:
	if level == 3:
		return [
			"目标：逃出这个房间——门打不开，三只都得翻出窗户、落到窗外的雨棚上。",
			"观察：房门把手太高、门底塞死了；夜里屋里只有鱼缸的灯亮着。窗边柜台上嵌着一口很长的鱼缸，水是满的，缸底有个滤筒还在转、冒着泡，水面上漂着一块小小的泡沫板；窗上还吸着一层纱窗。地上散着三块高低不同的积木；柜子前还有一摞绘本和一只矮脚凳——柜台面很高，得一级一级垫上去。",
			"三只的天性：纸人最轻，但一沾水就软；木人会浮在水面上；金属人最重，沉得下去，也推得动地上的积木——而且他是铁做的，会被磁铁吸住。鱼缸的边沿又窄又滑，别想从边沿绕过去。",
			"下一步：" + _tip_next_step(),
		]
	if level == 2:
		return [
			"目标：从书桌下去——三只都要落到桌沿外那块椅子坐垫上。",
			"观察：桌后的搁板上是上一关的玩具箱；桌上有一盏插着电的台灯，电线横过桌面（带电，碰不得）；一台小风扇的线断了；右边有个小盆栽；抽屉留着一道缝。",
			"三只的天性：纸人最薄，钻得过缝；纸人会滑翔但太轻，要有风才飘得远；木人是绝缘的，碰电没事；金属人导电，电从他身上过。",
			"下一步：" + _tip_next_step(),
		]
	return [
		"目标：逃出玩具箱——三只都要走到远处那块橙色地毯上。",
		"观察：这扇门从外面被锁着；门底下有一道缝。箱里还有一撮土、一块黄色的板。",
		"三只的天性：纸人最薄，钻得过缝；木人能在土里长藤；金属人最重，压得住板。",
		"下一步：" + _tip_next_step(),
	]

func _tip_next_step() -> String:
	if level == 3:
		var wood_at_b: bool = _in_zone_xy(chars[2].position, L3_B_DOCK, 1.6) and chars[2].position.y > -1.2
		if pump_on:
			if not _l3_stairs_built():
				return "先上柜台面：切金属人（3）→ 把地上那三块积木推到柜子跟前，排成从低到高的台阶（矮的在外、高的靠里）→ 再上绘本摞、矮脚凳、柜台面。"
			return "切金属人（3）→ 从柜台面跳进缸里，沉到缸底走到滤筒旁按 F 把水泵关掉（水静了，泡沫板才推得动）。"
		if not _paper_on_board() and board_dock == "B":
			return "切木人（2）→ 走下水、浮在水面上（你浮得起来）→ 靠近漂在 B 那头的泡沫板按 F，把它推到 A 码头这边来。"
		if board_dock == "A" and not _paper_on_board():
			return "切纸人（1）→ 走到 A 码头 → 踩上靠在这边的泡沫板（只有你最轻，板不沉）。"
		if board_dock == "A":
			return "切木人（2）→ 在水里靠近泡沫板按 F：连板带纸人一起渡到对岸（B 码头）。"
		if not wood_at_b:
			return "纸人已经过了：木人从水里游到 B 这头爬上来；金属人沿着缸里的两级台阶爬出缸。三只都到 B 码头。"
		if screen_state == "on":
			return "窗台还差半级：B 码头边有个小箱子 → 踩着它跳上窗台。切金属人（3）→ 靠近纱窗，他会被磁条吸住。"
		if screen_state == "attached":
			return "切木人（2）→ 走到被吸住的金属人旁边按 F，把他拉下来——整片纱窗会跟着塌掉。"
		if not window_open:
			return "切金属人（3）→ 对着玻璃窗扇按 F 把窗推开（窗轨涩，只有他推得动）。"
		return "窗开了：三只都翻出去，落到雨棚上那块橙色垫子上。"
	if level == 2:
		if not drawer_open:
			return "切纸人（1）→ 走到桌沿那道抽屉缝前 → 按 F 趴下钻进去，从里面把抽屉顶开（她怕电，跨不过带电的电线）。"
		if not battery_in:
			return "抽屉开了：走到桌沿、对着拉开的托盘按 F，把电池装进桌上的电池盒。"
		if not circuit_on:
			return "切金属人（3）→ 站在电池盒右边那两个断开的线头中间 → 按 F 把电接上（风扇就转了）。"
		if chars[1].position.y > -0.5:
			return "切纸人（1）→ 走进风扇前那片风里 → 跳到空中按住%s张开滑翔，让风把纸人送到椅子上。" % ("跳/滑翔键" if touch_mode else _kname("jump"))
		if not desk_vine:
			return "切木人（2）→ 跨过带电电线（你绝缘，没事）到右边的盆栽 → 按 F 让藤翻过桌沿垂到椅面；顺手在插线板那儿按 F 拔掉插头。"
		return "木人、金属人走到盆栽旁的藤边按 F，顺着藤滑到椅子上（金属人得等断电后才行）。"
	if not latch_open and _in_box(chars[1].position):
		return "切纸人（1）→ 走到右侧小门底下的门缝前 → 按 F 趴下钻出去。"
	if not latch_open:
		return "纸人已经出来了：绕到门外侧、门板靠下处有一根小插销 → 靠近按 F 把它拔掉。"
	if not vine_grown:
		return "切木人（2）→ 走到门内侧墙根的土堆 → 按 F 长出藤（藤会爬上并缠住门轴）。"
	if not gate_propped:
		return "切金属人（3）→ 站上后角那块黄色压力板：门板会翻下来、被藤扣住；三只再一起走出去。"
	return "门已经开了：三只都走出箱子 → 走上远处的橙色地毯。"

# ---------- 输入 ----------
## 触屏：通关后点一下屏幕 → 下一站（放 _input 而不是 _unhandled_input：camera_rig 会先吃掉 ScreenTouch）
func _input(event: InputEvent) -> void:
	if title_open:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if _rebind_action != "":
				# 改键中：这一下按键就当作新键（Esc = 取消）
				if k.keycode == KEY_ESCAPE:
					_keys_hint_lbl.text = "已取消，键位没变"
				else:
					Keybinds.set_key(_rebind_action, k.keycode)
					_keys_hint_lbl.text = "「%s」→ %s（已保存）" % [Keybinds.action_name(_rebind_action), Keybinds.key_name(k.keycode)]
				_rebind_action = ""
				_refresh_key_btns()
				_update_hud()
				get_viewport().set_input_as_handled()
				return
			if _is_gameplay_key(k.keycode):
				_toast_dismiss()
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and won and level < 3 and not pause_open:
			goto_level(level + 1)
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var kc: int = ke.keycode
	if title_open:
		if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
			if title_ls_open:
				_close_level_select()
			else:
				_title_start()
		elif kc == KEY_ESCAPE and title_ls_open:
			_close_level_select()
		return
	if _rebind_action != "":
		return                                    # 正在等新键：由 _input 收走
	if _keys_open:
		if kc == KEY_ESCAPE:
			_close_keys_panel()                   # 改键面板开着：Esc 回菜单，别触发游戏动作
		return
	if kc == Keybinds.key("char1"):
		set_active(1)
	elif kc == Keybinds.key("char2"):
		set_active(2)
	elif kc == Keybinds.key("char3"):
		set_active(3)
	elif kc == Keybinds.key("interact"):
		try_interact()
	elif kc == Keybinds.key("jump"):
		if won and level < 3:
			goto_level(level + 1)
	elif kc == Keybinds.key("reset"):
		reset_room()
	elif kc == Keybinds.key("tips"):
		toggle_tips()
	elif kc == Keybinds.key("camera"):
		if cam_rig != null:
			cam_rig.toggle_mode()
			_update_hud()
	elif kc == KEY_M:
		audio.toggle_mute()
		_update_hud()
	elif kc == KEY_F1:
		help_open = not help_open
		_update_hud()
	elif kc == KEY_ESCAPE:
		if tips_open:
			_close_tips()
		elif settings_open:
			_close_settings()
		else:
			toggle_pause()

# ---------- 角色切换 ----------
## 鼠标点左上角色卡 = 按 1/2/3
func _on_role_picked(k: int) -> void:
	set_active(k)

func set_active(k: int, force: bool = false) -> void:
	if not chars.has(k):
		return
	if not force and (won or busy):
		return
	var changed: bool = (k != active_kind)
	active_kind = k
	if changed and not force:
		audio.play("switch", float(AudioScript.CHAR_PITCH.get(k, 1.0)), -6.0)
	for key in chars:
		var c = chars[key]
		c.active = (key == k)
		var ring: Node = c.get_node_or_null("Ring")
		if ring != null:
			ring.set("visible", key == k)
		var arr: Node = c.get_node_or_null("Arrow")
		if arr != null:
			arr.set("visible", key == k)
	_update_hud()

# ---------- 每帧 ----------
func _process(delta: float) -> void:
	if title_open:
		_title_t += delta
		if cam_rig != null:
			cam_rig.yaw_desired = sin(_title_t * 0.30) * 26.0
		return
	_rattle_cd = maxf(0.0, _rattle_cd - delta)
	_light_cd = maxf(0.0, _light_cd - delta)
	for sk in _shock_cd:
		_shock_cd[sk] = maxf(0.0, float(_shock_cd.get(sk, 0.0)) - delta)
	_toast_tick(delta)
	if not won:
		if level == 1:
			if not busy:
				_check_plate()
		elif level == 2:
			_check_l2(delta)
		else:
			_check_l3(delta)
		_check_win()
	# 把相机朝向喂给三只角色（WASD 变成「相机相对」的移动方向）；跟随镜头要知道跟谁
	var cy: float = cam_rig.yaw_rad() if cam_rig != null else 0.0
	for key in chars:
		chars[key].cam_yaw = cy
	if cam_rig != null:
		cam_rig.follow = chars.get(active_kind)
	_update_hud()
	_update_interact_glow(delta)

func _in_box(p: Vector3) -> bool:
	return p.x > BOX_X0 - 0.05 and p.x < BOX_X1 + 0.05 and p.z > BOX_Z0 - 0.05 and p.z < BOX_Z1 + 0.05 and p.y < 2.4

func _metal_on_plate() -> bool:
	var m = chars.get(3)
	if m == null:
		return false
	return absf(m.position.x - PLATE_POS.x) < 0.55 and absf(m.position.z - PLATE_POS.z) < 0.55 and m.position.y < 0.9

func _check_plate() -> void:
	var on: bool = _metal_on_plate()
	# 错误反馈：纸人/木人站上去，板只沉一点点
	for k in [1, 2]:
		var lc = chars.get(k)
		if lc == null:
			continue
		var onp: bool = absf(lc.position.x - PLATE_POS.x) < 0.55 and absf(lc.position.z - PLATE_POS.z) < 0.55 and lc.position.y < 0.9
		if onp and not bool(_light_prev.get(k, false)) and _light_cd <= 0.0:
			_light_cd = 2.0
			audio.play("plate", 1.35, -12.0)
			_dip_plate()
			_toast("%s太轻了——压力板只沉了一点点" % ("纸人" if k == 1 else "木人"))
		_light_prev[k] = onp
	if on != plate_pressed:
		plate_pressed = on
		_set_plate_sunk(on)
	if on:
		if not latch_open:
			_gate_rattle()
			return
		if not gate_open:
			_open_gate()
	elif gate_open and not gate_propped:
		_close_gate()

func _set_plate_sunk(on: bool) -> void:
	if _plate == null:
		return
	var t := create_tween()
	t.set_trans(Tween.TRANS_SINE)
	t.tween_property(_plate, "position:y", _plate_home.y - (0.035 if on else 0.0), 0.16)

func _dip_plate() -> void:
	if _plate == null:
		return
	var t := create_tween()
	t.set_trans(Tween.TRANS_SINE)
	t.tween_property(_plate, "position:y", _plate_home.y - 0.012, 0.08)
	t.tween_property(_plate, "position:y", _plate_home.y, 0.14)

func _gate_to(deg: float, dur: float) -> void:
	if _gate_tweak != null and _gate_tweak.is_valid():
		_gate_tweak.kill()
	_gate_tweak = create_tween()
	_gate_tweak.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_gate_tweak.tween_property(_hinge, "rotation:z", deg_to_rad(deg), dur)

func _open_gate() -> void:
	if gate_open:
		return
	gate_open = true
	audio.play("plate", 1.0, -2.0)
	get_tree().create_timer(0.2).timeout.connect(_on_gate_thud)
	_gate_to(GATE_OPEN_DEG, 0.75)
	if vine_grown and not gate_propped:
		gate_propped = true
		_toast("藤蔓缠住了门轴——门板落下去就不再弹回")

func _close_gate() -> void:
	if not gate_open:
		return
	gate_open = false
	audio.play("gate", 1.0, 0.0)
	_gate_to(0.0, 0.3)
	_toast("一松脚，门板就弹回去了")

func _gate_rattle() -> void:
	if gate_open or _rattle_cd > 0.0:
		return
	if _gate_tweak != null and _gate_tweak.is_valid():
		return
	_rattle_cd = 1.8
	audio.play("gate", 0.75, -10.0)
	_gate_tweak = create_tween()
	_gate_tweak.tween_property(_hinge, "rotation:z", deg_to_rad(-7.0), 0.08)
	_gate_tweak.tween_property(_hinge, "rotation:z", 0.0, 0.12)
	if not _latch_warned:
		_latch_warned = true
		_toast("门板只颤了一下——像是从门外被什么卡住了")

## 屏幕底部的反馈牌：**只按「玩家的下一个动作」淡出**（方向/跳/互动/切人/重置；转镜头键不算）——
## 不计时、没有兜底上限（原来那套 secs 秒数 + max(secs×4, 10) 的安全上限已删）。
## 文案底线：只描述现象，不说解法。
func _toast(text: String) -> void:
	last_toast = text
	if _toast_lbl == null:
		return
	_toast_show = true
	_toast_fade = 0.0
	_toast_hold = 0.30
	_toast_prev_move = InputState.move.length() > 0.25 or InputState.jump_held
	_toast_poke_seen = InputState.poke_seq
	_toast_raw = text
	_toast_lbl.modulate.a = 1.0
	_toast_bg.modulate.a = 1.0
	_toast_lbl.visible = true
	_toast_bg.visible = true
	_layout_toast()

## 按当前文字排出提示牌：宽度跟着字长（单行够就单行，太长手动折行到 760 宽），牌子不超出屏幕。
## 折行是自己在代码里按字宽算的 —— Godot 的 Label 自动换行 + 动态 size 会在文字刚变的那一帧把高度撑成几千像素。
func _wrap_text(s: String, maxw: float, fs: int) -> String:
	if _font == null:
		return s
	var out: Array = []
	var line := ""
	for i in s.length():
		var ch: String = s.substr(i, 1)
		if ch == "\n":
			out.append(line)
			line = ""
			continue
		var cand: String = line + ch
		if line != "" and _font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > maxw:
			out.append(line)
			line = ch
		else:
			line = cand
	if line != "":
		out.append(line)
	return "\n".join(out)

func _layout_toast() -> void:
	if _toast_lbl == null or _toast_bg == null or not _toast_show:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var fs: int = 30 if touch_mode else 26
	var maxw: float = minf(760.0, vp.x - 150.0)
	var raw: String = _toast_raw if _toast_raw != "" else _toast_lbl.text
	_toast_lbl.add_theme_font_size_override("font_size", fs)
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	var wrapped: String = _wrap_text(raw, maxw, fs)
	_toast_lbl.text = wrapped
	var line_h: float = float(fs) * 1.45
	var max_line_w: float = 0.0
	var lines: Array = wrapped.split("\n")
	if _font != null:
		line_h = _font.get_height(fs)
		for ln in lines:
			max_line_w = maxf(max_line_w, _font.get_string_size(String(ln), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	else:
		for ln in lines:
			max_line_w = maxf(max_line_w, float(String(ln).length()) * float(fs) * 0.6)
	var th: float = float(lines.size()) * line_h
	var bw: float = clampf(max_line_w + 68.0, 250.0, vp.x - 60.0)
	var bh: float = th + 34.0
	var bottom_gap: float = 30.0 if touch_mode else 24.0
	var x: float = (vp.x - bw) * 0.5
	var y: float = vp.y - bh - bottom_gap
	_toast_bg.position = Vector2(x, y)
	_toast_bg.size = Vector2(bw, bh)
	_toast_lbl.position = Vector2((vp.x - maxw) * 0.5, y + 15.0)
	_toast_lbl.size = Vector2(maxw, th + 6.0)

func _toast_dismiss() -> void:
	if _toast_show and _toast_hold <= 0.0 and _toast_fade <= 0.0:
		_toast_fade = TOAST_FADE

func _toast_tick(delta: float) -> void:
	if not _toast_show:
		return
	_toast_hold = maxf(0.0, _toast_hold - delta)
	if _toast_fade <= 0.0 and _toast_hold <= 0.0:
		# 玩家的下一个动作：触屏点了按钮/切了人（poke_seq）或摇杆/跳从「没按」变成「按下」
		var mv: bool = InputState.move.length() > 0.25 or InputState.jump_held
		var poked: bool = InputState.poke_seq != _toast_poke_seen
		var fresh_move: bool = mv and not _toast_prev_move
		_toast_prev_move = mv
		if poked or fresh_move:
			_toast_fade = TOAST_FADE
	if _toast_fade > 0.0:
		_toast_fade -= delta
		var a: float = clampf(_toast_fade / TOAST_FADE, 0.0, 1.0)
		if _toast_lbl != null:
			_toast_lbl.modulate.a = a
		if _toast_bg != null:
			_toast_bg.modulate.a = a
		if _toast_fade <= 0.0:
			_toast_show = false
			if _toast_lbl != null:
				_toast_lbl.visible = false
			if _toast_bg != null:
				_toast_bg.visible = false

func _check_win() -> void:
	if won or busy:
		return
	var lo: Vector2 = EXIT_MIN if level == 1 else (L2_EXIT_MIN if level == 2 else L3_EXIT_MIN)
	var hi: Vector2 = EXIT_MAX if level == 1 else (L2_EXIT_MAX if level == 2 else L3_EXIT_MAX)
	for key in chars:
		var c = chars[key]
		if c.position.x < lo.x or c.position.x > hi.x or c.position.z < lo.y or c.position.z > hi.y:
			return
		if level == 1 and c.position.y > 1.5:
			return
		if level == 2 and c.position.y > -0.5:
			return
		if level == 3 and c.position.y > 0.3:
			return
	won = true
	_mark_cleared(level)
	audio.set_gliding(false)
	audio.set_fan(false)
	audio.play("win", 1.0, 0.0)
	for key in chars:
		var c = chars[key]
		c.active = false
		c.in_wind = false
		c.in_water = false
		c.velocity = Vector3.ZERO
	if _win_title != null:
		_win_title.text = ["逃出玩具箱！", "逃出书桌！", "逃出房间！"][clampi(level - 1, 0, 2)]
	if _win_sub != null:
		if level < 3:
			if touch_mode:
				_win_sub.text = "点一下屏幕 → 下一站：书桌（2）" if level == 1 else "点一下屏幕 → 下一站：屋里（3）"
			else:
				_win_sub.text = "按 %s → 下一站：%s　·　%s 重开本关" % [_kname("jump"), "书桌（2）" if level == 1 else "屋里（3）", _kname("reset")]
		elif touch_mode:
			_win_sub.text = "下一站：屋外（待续）　·　菜单里可重玩本关"
		else:
			_win_sub.text = "下一站：屋外（待续）　·　%s 重玩本关" % _kname("reset")
	_win_layer.visible = true

# ---------- 互动（F） ----------
func try_interact() -> void:
	if won or busy:
		return
	var c = chars[active_kind]
	if level == 2:
		_interact_l2(c)
		return
	if level == 3:
		_interact_l3(c)
		return
	match active_kind:
		1:
			_try_paper(c)
		2:
			_try_wood(c)
		3:
			_try_metal(c)

func _try_paper(c) -> void:
	if _in_box(c.position):
		var pxz := Vector2(c.position.x, c.position.z)
		if pxz.distance_to(GAP_ANCHOR) <= 1.5:
			if gate_open:
				_toast("门已经开着，直接走出去就行")
			else:
				_try_crawl(c)
		return
	# 箱外：门板外侧的小插销
	if not latch_open and Vector2(c.position.x, c.position.z).distance_to(LATCH_ANCHOR) <= 1.05:
		_pull_latch(c)

## 纸人溜缝：走到右侧小门底下 → 趴下（模型前倾 78° 贴地）→ 从门缝匍匐爬出去 → 站起。
func _try_crawl(c) -> void:
	if not _in_box(c.position):
		return
	if Vector2(c.position.x, c.position.z).distance_to(GAP_ANCHOR) > 1.5:
		return
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	c.scripted_pose = true                 # 别让 toy_char 的 _rest_pose 把趴姿抹掉
	c.facing = PI * 0.5                    # 面朝 +X（门的方向）
	var m: Node3D = c.model
	m.rotation = Vector3(0.0, c.facing, 0.0)
	audio.play("slip", 1.0, -3.0)
	_tween = create_tween()
	# 1) 走到门缝前
	_tween.tween_property(c, "position", CRAWL_IN, 0.22).set_trans(Tween.TRANS_SINE)
	# 2) 趴下（前倾贴地 + 抬高一点别陷进地板）
	_tween.set_parallel(true)
	_tween.tween_property(m, "rotation:x", deg_to_rad(78.0), 0.26)
	_tween.tween_property(m, "position:y", 0.16, 0.26)
	_tween.set_parallel(false)
	# 3) 匍匐：左右扭动的循环 tween + 位置推进（钻进缝 → 完全爬出、落到箱外地板）
	_wiggle = create_tween().set_loops(0)
	_wiggle.set_trans(Tween.TRANS_SINE)
	_wiggle.tween_property(m, "rotation:z", 0.14, 0.13)
	_wiggle.tween_property(m, "rotation:z", -0.14, 0.13)
	_tween.tween_property(c, "position", CRAWL_MID, 0.55).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(c, "position", CRAWL_OUT, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# 4) 站起
	_tween.set_parallel(true)
	_tween.tween_property(m, "rotation:x", 0.0, 0.24)
	_tween.tween_property(m, "position:y", 0.0, 0.24)
	_tween.tween_property(m, "rotation:z", 0.0, 0.12)
	_tween.set_parallel(false)
	_tween.finished.connect(_on_crawl_done.bind(c))

func _on_crawl_done(c) -> void:
	if _wiggle != null and _wiggle.is_valid():
		_wiggle.kill()
	if c.model != null:
		c.model.rotation = Vector3(0.0, c.facing, 0.0)
		c.model.position = Vector3.ZERO
	c.scripted_pose = false
	_on_action_done(c)

func _try_wood(c) -> void:
	if not _in_box(c.position):
		return
	var pxz := Vector2(c.position.x, c.position.z)
	if not vine_grown and pxz.distance_to(Vector2(SOIL_POS.x, SOIL_POS.z)) <= 1.35:
		_grow_vine()
		return
	if not gate_open and pxz.distance_to(GAP_ANCHOR) <= 1.5:
		_knock(c, "木人太厚了，钻不进这道门缝")

func _try_metal(c) -> void:
	if _in_box(c.position) and not gate_open:
		if Vector2(c.position.x, c.position.z).distance_to(GAP_ANCHOR) <= 1.5:
			_knock(c, "金属人太厚，塞不进这道门缝")

## 撞一下门板弹回来（错误反馈：这只钻不过去）
func _knock(c, msg: String) -> void:
	if busy:
		return
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	audio.play("land", float(AudioScript.CHAR_PITCH.get(c.kind, 1.0)), -4.0)
	_toast(msg)
	var from: Vector3 = c.position
	var to: Vector3 = from + Vector3(-0.22, 0.0, 0.0)
	_tween = create_tween()
	_tween.tween_property(c, "position", to, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(c, "position", from, 0.16).set_trans(Tween.TRANS_SINE)
	_tween.finished.connect(_on_action_done.bind(c))

## 纸人在箱外：把门板外侧的小插销拔掉（门的第一把锁）
func _pull_latch(c) -> void:
	if busy:
		return
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	c.facing = -PI * 0.5
	audio.play("gate", 1.3, -8.0)
	_tween = create_tween()
	_tween.tween_interval(0.12)
	_tween.tween_property(_latch, "position:z", _latch_home.z + 0.44, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_on_latch_out)
	_tween.tween_interval(0.35)
	_tween.finished.connect(_on_latch_done.bind(c))

func _on_latch_out() -> void:
	_latch.visible = false
	if _latch_fallen != null:
		_latch_fallen.visible = true
	audio.play("plate", 1.2, -10.0)

func _on_latch_done(c) -> void:
	latch_open = true
	_toast("插销拔掉了——门板不再被门框卡着")
	_on_action_done(c)

func _grow_vine() -> void:
	vine_grown = true
	audio.play("grow", 1.0, -3.0)
	_vine_root.visible = true
	_vine_root.scale = Vector3(1, 0.01, 1)
	_tween = create_tween()
	_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_tween.tween_property(_vine_root, "scale", Vector3.ONE, 0.7)
	_toast("藤顺着门框爬上去，缠住了门轴")
	if gate_open and not gate_propped:
		gate_propped = true
		_toast("藤蔓缠住了门轴——门板落下去就不再弹回")

func _on_action_done(c) -> void:
	c.frozen = false
	busy = false

# ---------- 音效回调 ----------
func _on_char_jumped(kind: int) -> void:
	audio.play("jump", float(AudioScript.CHAR_PITCH.get(kind, 1.0)), -5.0)

func _on_char_landed(kind: int) -> void:
	audio.play("land", float(AudioScript.CHAR_PITCH.get(kind, 1.0)), -9.0)

func _on_char_glide(kind: int, on: bool) -> void:
	audio.set_gliding(on and not won)

func _on_gate_thud() -> void:
	audio.play("gate", 1.0, -2.0)

# ---------- 重置 ----------
func reset_room() -> void:
	audio.play("reset", 1.0, -8.0)
	goto_level(level)

# ---------- HUD 刷新 ----------
func _update_hud() -> void:
	if _role_bar != null:
		_role_bar.set_active(active_kind)
		var bits: Array = []
		if cam_rig != null and cam_rig.mode == CameraRig.MODE_FOLLOW:
			bits.append("跟随镜头")
		if audio != null and audio.muted:
			bits.append("静音")
		_role_bar.set_status(" · ".join(bits))
	if _hud_help != null:
		var want: bool = help_open and not touch_mode
		_hud_help.visible = want
		_hud_help.text = _help_full_text() if want else ""
	if _key_hints != null:
		var sig: String = _key_hints_sig()
		if sig != _kh_sig:
			_kh_sig = sig
			_key_hints.set_tokens(_key_hints_tokens())
			_layout_hud()
		_key_hints.set_hot(interact_key() != "")          # 靠近可互动物 → 键帽条里的互动键发光
	if tips_open:
		_refresh_tips()

# ================== 第二关：书桌（电与风） ==================

func _tube(parent: Node, a: Vector3, b: Vector3, r: float, col: Color, nm: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = maxf(0.01, a.distance_to(b))
	cm.radial_segments = 8
	mi.mesh = cm
	mi.position = (a + b) * 0.5
	var dirv: Vector3 = (b - a).normalized()
	if dirv.length() > 0.001:
		var up := Vector3.UP if absf(dirv.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
		mi.quaternion = Quaternion(up, dirv)
	mi.material_override = _mat(col, 0.8)
	parent.add_child(mi)
	return mi

func _build_desk() -> void:
	var wood_dark := Color(0.55, 0.37, 0.22)
	# —— 桌面：x −6..6, z −1.6..1.6, 顶面 y=0 ——
	_add_box(_lvl, Vector3(0, -0.225, 0), Vector3(12.0, 0.45, 3.2), Color(1, 1, 1), true, "DeskTop", true, 0.0, 1.0, "tex_wood_floor", Vector2(2.2, 0.5))
	_add_box(_lvl, Vector3(0, -0.78, 1.68), Vector3(12.0, 0.66, 0.1), wood_dark, false, "DeskApron")
	_add_box(_lvl, Vector3(-5.5, -1.9, 1.1), Vector3(0.3, 2.4, 0.3), wood_dark, false, "DeskLegL")
	_add_box(_lvl, Vector3(5.5, -1.9, 1.1), Vector3(0.3, 2.4, 0.3), wood_dark, false, "DeskLegR")
	_add_box(_lvl, Vector3(0, -2.85, 3.5), Vector3(30, 0.3, 30), Color(0.50, 0.40, 0.31), false, "FloorFar")
	# 桌后的书墙：6 本书（视觉）+ 隐形边界（左 / 后 / 右；前面是桌沿，故意敞开）
	_add_box(_lvl, Vector3(0, 0.7, -1.78), Vector3(12.0, 1.4, 0.3), Color(0.6, 0.45, 0.3), true, "BookWallCollider", false)
	var bcols := [Color(0.72, 0.30, 0.26), Color(0.30, 0.45, 0.62), Color(0.80, 0.66, 0.30), Color(0.35, 0.52, 0.36), Color(0.62, 0.40, 0.58), Color(0.78, 0.55, 0.34)]
	for i in range(6):
		var hh: float = 0.86 + 0.09 * float((i * 3) % 4)
		var bk := _add_box(_lvl, Vector3(-5.15 + i * 1.04, hh * 0.5, -1.70), Vector3(0.92, hh, 0.34), bcols[i], false, "Book%d" % i)
		bk.rotation_degrees = Vector3(0, 0, 2.0 if i % 2 == 0 else -1.5)
	_add_box(_lvl, Vector3(-6.14, 1.0, 0), Vector3(0.3, 2.2, 3.4), wood_dark, true, "BoundDeskL", false)
	_add_box(_lvl, Vector3(6.14, 1.0, 0), Vector3(0.3, 2.2, 3.4), wood_dark, true, "BoundDeskR", false)

	# —— 椅子（出口）：座面 x −0.4..2.2, z 3.0..5.4, 顶面 y = −1.0 ——
	_add_box(_lvl, Vector3(0.9, -1.15, 8.4), Vector3(2.6, 0.3, 3.0), Color(0.85, 0.56, 0.40), true, "ChairSeat")
	# —— 目的地的标识（和第一关出口同款语言：橙垫子 + 奶白条纹 + 一面小旗）——
	_add_box(_lvl, Vector3(0.9, -0.985, 8.05), Vector3(2.3, 0.05, 1.6), Color(0.92, 0.42, 0.26), false, "ChairCushion")
	# 奶白边框（着陆垫的读法）
	var cream := Color(0.98, 0.88, 0.72)
	_add_box(_lvl, Vector3(0.9, -0.952, 7.30), Vector3(2.3, 0.016, 0.10), cream, false, "CushionEdgeF")
	_add_box(_lvl, Vector3(0.9, -0.952, 8.80), Vector3(2.3, 0.016, 0.10), cream, false, "CushionEdgeB")
	_add_box(_lvl, Vector3(-0.20, -0.952, 8.05), Vector3(0.10, 0.016, 1.6), cream, false, "CushionEdgeL")
	_add_box(_lvl, Vector3(2.00, -0.952, 8.05), Vector3(0.10, 0.016, 1.6), cream, false, "CushionEdgeR")
	# 中心靶心（奶白圆环 + 橙色圆心）
	for ring in [[0.52, cream], [0.34, Color(0.92, 0.42, 0.26)]]:
		var disc := MeshInstance3D.new()
		disc.name = "CushionDisc"
		var dm := CylinderMesh.new()
		dm.top_radius = float(ring[0])
		dm.bottom_radius = float(ring[0])
		dm.height = 0.014
		dm.radial_segments = 20
		disc.mesh = dm
		disc.position = Vector3(0.9, -0.951, 8.05)
		disc.material_override = _mat(ring[1], 0.9)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lvl.add_child(disc)
	# 一面小旗（木杆 + 橙红旗面，迎风飘）
	_add_box(_lvl, Vector3(1.95, -0.60, 7.45), Vector3(0.08, 0.76, 0.08), Color(0.45, 0.30, 0.20), false, "ChairFlagPole")
	var flag_pivot := Node3D.new()
	flag_pivot.name = "ChairFlagPivot"
	flag_pivot.position = Vector3(1.95, -0.30, 7.45)
	_lvl.add_child(flag_pivot)
	_add_box(flag_pivot, Vector3(0.30, 0.0, 0.0), Vector3(0.62, 0.38, 0.05), Color(0.95, 0.40, 0.28), false, "ChairFlag")
	var flag_tw := flag_pivot.create_tween().set_loops(0)
	flag_tw.set_trans(Tween.TRANS_SINE)
	flag_tw.tween_property(flag_pivot, "rotation:y", deg_to_rad(18.0), 0.85)
	flag_tw.tween_property(flag_pivot, "rotation:y", deg_to_rad(-14.0), 0.95)
	flag_tw.tween_property(flag_pivot, "rotation:y", 0.0, 0.85)
	# 坐垫上一点暖光（远处也好认）：呼吸
	var cglow := _quad(_lvl, Vector3(0.9, -0.95, 8.05), Vector2(2.8, 2.1), Vector3(-90, 0, 0), "tex_soft_dot", true, 0.30, "ChairGlow")
	var gmat: StandardMaterial3D = cglow.material_override
	var glow_tw := cglow.create_tween().set_loops(0)
	glow_tw.set_trans(Tween.TRANS_SINE)
	glow_tw.tween_property(gmat, "albedo_color", Color(1.0, 0.86, 0.66, 0.52), 1.3)
	glow_tw.tween_property(gmat, "albedo_color", Color(0.95, 0.78, 0.52, 0.22), 1.3)
	# 光柱（两片交叉加色面片）：从书桌那头一眼就能看到"那儿是终点"
	var beam_c := Vector3(0.9, 0.20, 8.05)
	var beam_a := _quad(_lvl, beam_c, Vector2(2.0, 2.6), Vector3(0, 0, 0), "tex_beam", true, 0.26, "ChairBeamA")
	var beam_b := _quad(_lvl, beam_c, Vector2(2.0, 2.6), Vector3(0, 90, 0), "tex_beam", true, 0.26, "ChairBeamB")
	for bmn in [beam_a, beam_b]:
		var bmat: StandardMaterial3D = bmn.material_override
		var btw: Tween = bmn.create_tween()
		btw.set_loops(0)
		btw.set_trans(Tween.TRANS_SINE)
		btw.tween_property(bmat, "albedo_color", Color(1.0, 0.88, 0.70, 0.40), 1.6)
		btw.tween_property(bmat, "albedo_color", Color(0.95, 0.80, 0.58, 0.18), 1.6)

	# —— 抽屉：桌裙上一块面板 + 顶边一道黑缝；纸人钻进去从里面顶开 ——
	_drawer = Node3D.new()
	_drawer.name = "Drawer"
	_lvl.add_child(_drawer)
	_add_box(_drawer, Vector3(-3.6, -0.86, 1.74), Vector3(1.9, 0.42, 0.1), Color(0.86, 0.64, 0.40), false, "DrawerPanel")
	_add_box(_drawer, Vector3(-3.6, -0.86, 1.80), Vector3(0.5, 0.09, 0.05), Color(0.45, 0.30, 0.17), false, "DrawerHandle")
	_add_box(_lvl, Vector3(-3.6, -0.60, 1.72), Vector3(1.86, 0.16, 0.04), Color(0.10, 0.075, 0.05), false, "DrawerSlit")
	_drawer_tray = Node3D.new()
	_drawer_tray.name = "DrawerTray"
	_drawer.add_child(_drawer_tray)
	_add_box(_drawer_tray, Vector3(-3.6, -0.66, 1.38), Vector3(1.76, 0.05, 0.78), Color(0.70, 0.52, 0.32), false, "TrayBottom")
	_add_box(_drawer_tray, Vector3(-3.6, -0.60, 1.02), Vector3(1.76, 0.16, 0.05), Color(0.62, 0.45, 0.28), false, "TrayBack")
	_add_box(_drawer_tray, Vector3(-4.46, -0.60, 1.40), Vector3(0.05, 0.16, 0.78), Color(0.62, 0.45, 0.28), false, "TraySideL")
	_add_box(_drawer_tray, Vector3(-2.74, -0.60, 1.40), Vector3(0.05, 0.16, 0.78), Color(0.62, 0.45, 0.28), false, "TraySideR")
	_drawer_tray.visible = false
	# 电池（藏在抽屉里）
	_battery = Node3D.new()
	_battery.name = "Battery"
	_battery.position = Vector3(-3.78, -0.565, 1.30)
	_drawer.add_child(_battery)
	var bcyl := MeshInstance3D.new()
	bcyl.name = "BatteryBody"
	var bm := CylinderMesh.new()
	bm.top_radius = 0.085
	bm.bottom_radius = 0.085
	bm.height = 0.34
	bm.radial_segments = 12
	bcyl.mesh = bm
	bcyl.rotation_degrees = Vector3(0, 0, 90)
	bcyl.material_override = _mat(Color(0.22, 0.44, 0.32), 0.45, 0.2)
	_battery.add_child(bcyl)
	_add_box(_battery, Vector3(0.19, 0, 0), Vector3(0.05, 0.11, 0.11), Color(0.86, 0.68, 0.30), false, "BatteryCap")
	_battery.visible = false

	# —— 电池盒 + 到风扇的线（中间断了一截，只有导体能接上）——
	_add_box(_lvl, Vector3(L2_BATTERY_BOX_POS.x, 0.05, L2_BATTERY_BOX_POS.z), Vector3(0.62, 0.1, 0.34), Color(0.30, 0.31, 0.34), false, "BatteryBox")
	_add_box(_lvl, Vector3(L2_BATTERY_BOX_POS.x - 0.14, 0.105, L2_BATTERY_BOX_POS.z), Vector3(0.05, 0.03, 0.2), Color(0.10, 0.10, 0.12), false, "BatterySlot")
	_add_box(_lvl, Vector3(L2_BATTERY_BOX_POS.x + 0.28, 0.10, L2_BATTERY_BOX_POS.z), Vector3(0.06, 0.06, 0.06), Color(0.82, 0.62, 0.28), false, "BoxTerminal")
	var wire_c := Color(0.13, 0.12, 0.11)
	_tube(_lvl, Vector3(-1.60, 0.05, -0.92), Vector3(-0.92, 0.05, -1.02), 0.03, wire_c, "WireA")
	_tube(_lvl, Vector3(-0.42, 0.05, -1.06), Vector3(0.34, 0.06, -1.18), 0.03, wire_c, "WireB")
	_add_box(_lvl, Vector3(-0.92, 0.055, -1.02), Vector3(0.07, 0.07, 0.07), Color(0.88, 0.60, 0.26), false, "GapEndA")
	_add_box(_lvl, Vector3(-0.42, 0.055, -1.06), Vector3(0.07, 0.07, 0.07), Color(0.88, 0.60, 0.26), false, "GapEndB")
	_gap_spark = _quad(_lvl, Vector3(-0.67, 0.12, -1.04), Vector2(0.55, 0.55), Vector3(-90, 0, 0), "tex_soft_dot", true, 0.7, "GapSpark")
	_gap_spark.visible = false

	# —— 小风扇（朝 +z 吹）——
	_add_box(_lvl, Vector3(0.6, 0.04, -1.25), Vector3(0.56, 0.08, 0.56), Color(0.86, 0.86, 0.82), false, "FanBase")
	_add_box(_lvl, Vector3(0.6, 0.30, -1.25), Vector3(0.09, 0.44, 0.09), Color(0.80, 0.80, 0.76), false, "FanPole")
	var head := MeshInstance3D.new()
	head.name = "FanHead"
	var hm := CylinderMesh.new()
	hm.top_radius = 0.34
	hm.bottom_radius = 0.34
	hm.height = 0.1
	hm.radial_segments = 16
	head.mesh = hm
	head.position = Vector3(0.6, 0.78, -1.22)
	head.rotation_degrees = Vector3(90, 0, 0)
	head.material_override = _mat(Color(0.92, 0.92, 0.88), 0.6)
	_lvl.add_child(head)
	_fan_blades = Node3D.new()
	_fan_blades.name = "FanBlades"
	_fan_blades.position = Vector3(0.6, 0.78, -1.15)
	_lvl.add_child(_fan_blades)
	for i in range(3):
		var bl := _add_box(_fan_blades, Vector3.ZERO, Vector3(0.56, 0.13, 0.03), Color(0.45, 0.66, 0.80), false, "Blade%d" % i)
		bl.rotation_degrees = Vector3(0, 0, 120.0 * i)
	# 风的可视化：加色气带 + 飘的小白点
	_wind_beam = _quad(_lvl, Vector3(0.6, 0.85, 0.9), Vector2(1.7, 2.6), Vector3(-90, 0, 0), "tex_beam", true, 0.22, "WindBeam")
	_wind_beam.visible = false
	_fan_dust = CPUParticles3D.new()
	_fan_dust.name = "WindDust"
	_fan_dust.position = Vector3(0.6, 0.78, -0.95)
	_fan_dust.amount = 46
	_fan_dust.lifetime = 1.5
	_fan_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fan_dust.emission_box_extents = Vector3(1.0, 0.32, 0.08)
	_fan_dust.direction = Vector3(0, 0, 1)
	_fan_dust.spread = 8.0
	_fan_dust.gravity = Vector3(0, 0.2, 0)
	_fan_dust.initial_velocity_min = 2.2
	_fan_dust.initial_velocity_max = 2.8
	_fan_dust.scale_amount_min = 0.5
	_fan_dust.scale_amount_max = 1.3
	_fan_dust.color = Color(0.92, 0.97, 1.0, 0.75)
	var wq := QuadMesh.new()
	wq.size = Vector2(0.07, 0.07)
	var wm := StandardMaterial3D.new()
	wm.albedo_texture = load("res://assets/tex/tex_soft_dot.png")
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	wm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	wm.vertex_color_use_as_albedo = true
	wm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	wq.material = wm
	_fan_dust.mesh = wq
	_fan_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fan_dust.emitting = false
	_lvl.add_child(_fan_dust)

	# —— 台灯（插着电就亮；拔了插头就灭）——
	_add_box(_lvl, Vector3(4.9, 0.04, -1.15), Vector3(0.52, 0.08, 0.52), Color(0.30, 0.32, 0.36), false, "LampBase")
	_add_box(_lvl, Vector3(4.9, 0.55, -1.15), Vector3(0.09, 1.0, 0.09), Color(0.36, 0.38, 0.42), false, "LampPole")
	var shade := _add_box(_lvl, Vector3(4.62, 1.12, -1.0), Vector3(0.6, 0.32, 0.6), Color(0.95, 0.80, 0.42), false, "LampShade")
	shade.rotation_degrees = Vector3(0, 0, 22)
	_lamp_light = OmniLight3D.new()
	_lamp_light.name = "LampLight"
	_lamp_light.position = Vector3(4.4, 0.95, -0.85)
	_lamp_light.omni_range = 6.5
	_lamp_light.light_energy = 1.35
	_lamp_light.light_color = Color(1.0, 0.86, 0.62)
	_lvl.add_child(_lamp_light)

	# —— 插线板 + 插头（只有木人敢拔）——
	_add_box(_lvl, Vector3(5.3, 0.04, 1.05), Vector3(1.0, 0.08, 0.44), Color(0.93, 0.93, 0.89), false, "PowerStrip")
	_add_box(_lvl, Vector3(5.0, 0.085, 1.05), Vector3(0.16, 0.01, 0.28), Color(0.2, 0.2, 0.22), false, "StripSocket")
	_plug = _add_box(_lvl, Vector3(5.24, 0.16, 1.06), Vector3(0.22, 0.16, 0.26), Color(0.22, 0.22, 0.26), false, "Plug")
	_plug_home = _plug.position

	# —— 台灯的电线：灯座 → 横过桌面（带电，挡路）→ 翻下桌沿垂到椅面 → 绕回来插进插线板 ——
	var cord := Color(0.16, 0.15, 0.14)
	var pts: Array = [
		Vector3(4.9, 0.06, -1.15), Vector3(L2_CORD_X, 0.05, -1.28), Vector3(L2_CORD_X, 0.05, 1.45),
		Vector3(3.68, -0.16, 1.72), Vector3(3.95, -0.78, 1.86), Vector3(4.45, -0.55, 1.80),
		Vector3(4.90, 0.02, 1.58), Vector3(5.12, 0.09, 1.12),
	]
	for i in range(pts.size() - 1):
		_tube(_lvl, pts[i], pts[i + 1], 0.035, cord, "Cord%d" % i)
	# 破皮处（两小段露铜）+ 小电弧
	_add_box(_lvl, Vector3(L2_CORD_X, 0.06, 0.26), Vector3(0.09, 0.05, 0.16), Color(0.88, 0.58, 0.24), false, "CordBare")
	_arc = _quad(_lvl, Vector3(L2_CORD_X, 0.16, 0.34), Vector2(0.5, 0.5), Vector3(-90, 0, 0), "tex_soft_dot", true, 0.75, "CordArc")

	# —— 背景：书桌上方那层搁板 = 第一关的舞台（玩具箱、小垫子、蜡笔画、皮球，两头的书当"墙"）——
	var bg_card := Color(0.80, 0.60, 0.35)
	_add_box(_lvl, Vector3(0, 1.49, -1.80), Vector3(12.4, 0.22, 1.2), wood_dark, true, "ShelfBoard")
	_add_box(_lvl, Vector3(-4.8, 1.10, -2.25), Vector3(0.18, 0.62, 0.9), wood_dark, false, "ShelfBracketL")
	_add_box(_lvl, Vector3(4.8, 1.10, -2.25), Vector3(0.18, 0.62, 0.9), wood_dark, false, "ShelfBracketR")
	_add_box(_lvl, Vector3(-2.4, 2.30, -1.95), Vector3(3.2, 1.4, 0.8), bg_card, false, "BgBoxBody")
	var bg_lid := _add_box(_lvl, Vector3(-2.95, 3.06, -1.95), Vector3(3.4, 0.16, 0.9), Color(0.87, 0.69, 0.42), false, "BgBoxLid", true, 0.0, 0.6)
	bg_lid.rotation_degrees = Vector3(0, 0, 2.5)
	for cn in [Vector2(-3.94, -1.60), Vector2(-0.86, -1.60), Vector2(-3.94, -2.30), Vector2(-0.86, -2.30)]:
		_add_box(_lvl, Vector3(cn.x, 2.30, cn.y), Vector3(0.09, 1.44, 0.09), bg_card.darkened(0.12), false, "BgBoxPost")
	# 第一关的出口小垫子 + 蜡笔画 + 皮球
	_add_box(_lvl, Vector3(0.75, 1.615, -1.72), Vector3(1.7, 0.03, 0.78), Color(0.95, 0.62, 0.40), false, "BgMat")
	_add_box(_lvl, Vector3(0.75, 1.632, -1.86), Vector3(1.5, 0.012, 0.30), Color(0.98, 0.84, 0.66), false, "BgMatStripe")
	_quad(_lvl, Vector3(2.45, 1.612, -1.86), Vector2(1.15, 0.86), Vector3(-90, 8, 0), "tex_crayon", false, 1.0, "BgCrayon")
	var bg_ball := MeshInstance3D.new()
	bg_ball.name = "BgBall"
	var bgs := SphereMesh.new()
	bgs.radius = 0.16
	bgs.height = 0.32
	bg_ball.mesh = bgs
	bg_ball.position = Vector3(3.35, 1.76, -2.05)
	bg_ball.material_override = _mat(Color(0.95, 0.55, 0.35), 0.55)
	_lvl.add_child(bg_ball)
	# 两头立着的书（第一关的"墙"）
	var bcols2 := [Color(0.30, 0.45, 0.62), Color(0.80, 0.66, 0.30), Color(0.35, 0.52, 0.36), Color(0.62, 0.40, 0.58)]
	for i in range(4):
		var bx: float = [-5.6, -4.9, 4.6, 5.3][i]
		var bh: float = [1.30, 1.05, 1.20, 1.38][i]
		_add_box(_lvl, Vector3(bx, 1.60 + bh * 0.5, -1.85), Vector3(0.5, bh, 1.05), bcols2[i], false, "BgShelfBook%d" % i)
	# 搁板的隐形边界（别从后面/两头掉下去）
	_add_box(_lvl, Vector3(0, 2.6, -2.52), Vector3(12.4, 1.8, 0.2), Color(0.6, 0.45, 0.3), true, "ShelfBoundBack", false)
	_add_box(_lvl, Vector3(-6.14, 2.3, -1.85), Vector3(0.3, 1.6, 1.4), wood_dark, true, "ShelfBoundL", false)
	_add_box(_lvl, Vector3(6.14, 2.3, -1.85), Vector3(0.3, 1.6, 1.4), wood_dark, true, "ShelfBoundR", false)

	# —— 桌上的小盆栽（在带电电线右侧）：木人在这儿长藤，藤翻过桌沿垂到椅面当梯子 ——
	_add_box(_lvl, Vector3(L2_POT_POS.x, 0.15, L2_POT_POS.z), Vector3(0.46, 0.3, 0.46), Color(0.72, 0.40, 0.28), false, "DeskPot")
	_add_box(_lvl, Vector3(L2_POT_POS.x, 0.31, L2_POT_POS.z), Vector3(0.38, 0.04, 0.38), Color(0.30, 0.22, 0.14), false, "DeskPotSoil")
	_add_box(_lvl, Vector3(L2_POT_POS.x + 0.06, 0.42, L2_POT_POS.z - 0.04), Vector3(0.06, 0.2, 0.06), Color(0.36, 0.62, 0.28), false, "DeskSprout")
	_desk_vine = Node3D.new()
	_desk_vine.name = "DeskVine"
	_desk_vine.position = L2_POT_POS + Vector3(0, 0.31, 0)
	_lvl.add_child(_desk_vine)
	var vpts: Array = [
		Vector3(0, 0, 0), Vector3(0.05, 0.22, 0.10), Vector3(0.06, 0.12, 0.36),
		Vector3(0.0, -0.12, 0.56), Vector3(-0.30, -0.62, 1.45), Vector3(-1.00, -1.00, 3.55),
		Vector3(-1.62, -1.22, 5.30), Vector3(-2.05, -1.31, 6.30),
	]
	for i in range(vpts.size() - 1):
		_tube(_desk_vine, vpts[i], vpts[i + 1], 0.05 if i < 2 else 0.04, Color(0.36, 0.62, 0.28), "DeskVineSeg%d" % i)
	var dl1 := _add_box(_desk_vine, Vector3(0.70, 0.0, 0.55), Vector3(0.22, 0.03, 0.14), Color(0.44, 0.70, 0.32), false, "DeskVineLeafA")
	dl1.rotation_degrees = Vector3(0, 26, 16)
	var dl2 := _add_box(_desk_vine, Vector3(0.35, -0.80, 2.6), Vector3(0.20, 0.03, 0.13), Color(0.44, 0.70, 0.32), false, "DeskVineLeafB")
	dl2.rotation_degrees = Vector3(0, -30, -12)
	_desk_vine.visible = false

	# —— 男孩的痕迹：桌上摊开的涂鸦本 + 铅笔 + 橡皮 ——
	_add_box(_lvl, Vector3(-2.2, 0.03, -0.4), Vector3(1.9, 0.05, 1.25), Color(0.96, 0.93, 0.84), false, "Notebook")
	_quad(_lvl, Vector3(-2.2, 0.062, -0.4), Vector2(1.7, 1.1), Vector3(-90, 0, 0), "tex_crayon", false, 1.0, "NotebookArt")
	var pen := _add_box(_lvl, Vector3(-5.0, 0.06, -0.75), Vector3(1.3, 0.09, 0.09), Color(0.92, 0.72, 0.22), false, "Pencil")
	pen.rotation_degrees = Vector3(0, 24, 0)
	_add_box(_lvl, Vector3(-1.0, 0.05, 0.9), Vector3(0.34, 0.12, 0.2), Color(0.94, 0.70, 0.74), false, "Eraser").rotation_degrees = Vector3(0, -18, 0)

func _in_wind(p: Vector3) -> bool:
	return p.x > L2_WIND_MIN.x and p.x < L2_WIND_MAX.x and p.y > L2_WIND_MIN.y and p.y < L2_WIND_MAX.y and p.z > L2_WIND_MIN.z and p.z < L2_WIND_MAX.z

func _in_box_xed(p: Vector3) -> bool:
	return p.y > -0.2 and p.y < 0.8 and absf(p.x - L2_CORD_X) < 0.30 and p.z > -1.45 and p.z < 1.55

func _check_l2(delta: float) -> void:
	# 风扇叶转 + 风的可视化
	if fan_on and _fan_blades != null:
		_fan_blades.rotation.z -= 17.0 * delta
	# 纸人在风区 → 喂给 toy_char（张开滑翔会被托起、往前送）
	var paper = chars.get(1)
	if paper != null:
		paper.in_wind = fan_on and _in_wind(paper.position) and not won
	# 带电电线：跨过去的人会触电
	if plugged:
		for k in [1, 2, 3]:
			var c = chars.get(k)
			if c == null or busy:
				continue
			if not _in_box_xed(c.position):
				continue
			if k == 2:
				continue                                  # 木人绝缘：走过去没事
			if float(_shock_cd.get(k, 0.0)) > 0.0:
				continue
			_shock_cd[k] = 2.4
			if k == 1:
				_shock_paper(c, "纸人一碰电就弹开了")
			else:
				_shock_metal(c, "电顺着电线爬到金属人身上了")
	# 木人 / 金属人 站进风里：托不起来
	for k in [2, 3]:
		var c2 = chars.get(k)
		if c2 == null:
			continue
		var inz: bool = fan_on and _in_wind(c2.position)
		if inz and not bool(_wind_prev.get(k, false)):
			_toast("%s太重了，风托不起来" % c2.char_name)
		_wind_prev[k] = inz
	# 掉出桌子 / 掉下椅子之外 → 回到出生点（无罚）
	if not busy:
		for k in [1, 2, 3]:
			var c3 = chars.get(k)
			if c3 == null:
				continue
			if c3.position.y < -1.25:
				c3.position = _spawn_of(k)
				c3.velocity = Vector3.ZERO
				c3.in_wind = false
				_toast("%s掉下去了——回到桌上" % c3.char_name)

# ---------- 第二关：互动 ----------
## 「此刻离当前角色最近、能按 F 的那一个机关」：返回 drawer/take/gap/plug/pot/vine 或 ""。
## 判定半径都是锚点距离；供 _interact_l2 与触屏「互动」按钮（context_action）共用同一套。
func _l2_action_key(c) -> String:
	var p: Vector3 = c.position
	var pxz := Vector2(p.x, p.z)
	if p.y > 0.6:
		return ""                                 # 还在搁板上（第一关那层）
	var best: String = ""
	var best_d: float = 999.0
	var d: float = pxz.distance_to(L2_DRAWER_ANCHOR)
	if d <= 1.15 and d < best_d and not drawer_open:
		best = "drawer"; best_d = d
	d = pxz.distance_to(L2_TAKE_ANCHOR)
	if d <= 0.95 and d < best_d and drawer_open and not battery_in:
		best = "take"; best_d = d
	d = pxz.distance_to(Vector2(L2_GAP_POS.x, L2_GAP_POS.z))
	if d <= 1.05 and d < best_d:
		best = "gap"; best_d = d
	d = pxz.distance_to(L2_PLUG_POS)
	if d <= 1.0 and d < best_d:
		best = "plug"; best_d = d
	d = pxz.distance_to(Vector2(L2_POT_POS.x, L2_POT_POS.z))
	if d <= 1.05 and d < best_d and not desk_vine:
		best = "pot"; best_d = d
	d = pxz.distance_to(L2_VINE_ANCHOR)
	if d <= 0.9 and d < best_d and desk_vine:
		best = "vine"; best_d = d
	return best

func _interact_l2(c) -> void:
	match _l2_action_key(c):
		"drawer":
			if c.kind == 1:
				_crawl_drawer(c)
			else:
				_knock(c, "%s太厚了，钻不进这道抽屉缝" % c.char_name)
		"take":
			_take_battery(c)
		"gap":
			if not battery_in:
				_toast("线头凉凉的——什么反应都没有")
			else:
				_gap_action(c)
		"plug":
			_plug_action(c)
		"pot":
			if c.kind == 2:
				_grow_desk_vine()
			else:
				_toast("土没反应")
		"vine":
			_vine_action(c)

## 此刻当前角色按 F 会做/会尝试的那件事的 key（"": 没有可互动的）。
## 三关共用这一套：_interact_* 用它决定做什么，context_action() 用它出文案，
## 轮廓高亮（_update_interact_glow）用它的 key 找要描边的物件——三处永远一致。
func interact_key() -> String:
	if won or busy:
		return ""
	if not chars.has(active_kind):
		return ""
	var c = chars[active_kind]
	if level == 2:
		return _l2_action_key(c)
	if level == 3:
		return _l3_action_key(c)
	return _l1_action_key(c)

## 第一关（玩具箱）：crawl 钻门缝 / latch 拔插销 / vine 长藤
func _l1_action_key(c) -> String:
	var pxz := Vector2(c.position.x, c.position.z)
	if active_kind == 1:
		if _in_box(c.position):
			if pxz.distance_to(GAP_ANCHOR) <= 1.5:
				return "crawl"
		elif not latch_open and pxz.distance_to(LATCH_ANCHOR) <= 1.05:
			return "latch"
	elif active_kind == 2:
		if _in_box(c.position):
			if not vine_grown and pxz.distance_to(Vector2(SOIL_POS.x, SOIL_POS.z)) <= 1.35:
				return "vine"
			if not gate_open and pxz.distance_to(GAP_ANCHOR) <= 1.5:
				return "crawl"
	elif active_kind == 3:
		if _in_box(c.position) and not gate_open and pxz.distance_to(GAP_ANCHOR) <= 1.5:
			return "crawl"
	return ""

## 触屏「互动」按钮的文案：当前角色此刻按 F 会尝试的那件事（空串 = 没得互动 → 按钮变灰）。
## 只描述「能试试什么」，不剧透结果；按错了仍然由原来的 toast 反馈（太厚/太轻/没反应）。
func context_action() -> String:
	if won or busy:
		return ""
	var key: String = interact_key()
	if key == "":
		return ""
	if level == 2:
		match key:
			"drawer":
				return "钻抽屉"
			"take":
				return "取电池"
			"gap":
				return "接电"
			"plug":
				return "拔插头" if plugged else "插插头"
			"pot":
				return "让藤长出来"
			"vine":
				return "顺藤滑下"
		return ""
	if level == 3:
		match key:
			"door":
				return "推门"
			"pump":
				return "按水泵开关"
			"board":
				return "推板过缸" if _paper_on_board() else "推板"
			"screen_pull":
				return "拉金属人一把"
			"window":
				return "推窗"
		return ""
	match key:
		"crawl":
			return "钻门缝"
		"latch":
			return "拔插销"
		"vine":
			return "长藤"
	return ""

# ---------- 互动提示：靠近可互动的东西 → 轮廓高亮 + 互动键发光 ----------
## 这个 key 对应的「该被描边的物件」。返回里可以有空（没有就跳过）。
func _hl_targets(key: String) -> Array:
	if key == "" or _lvl == null:
		return []
	var out: Array = []
	if level == 1:
		match key:
			"crawl":
				out = [_hinge]
			"latch":
				out = [_latch]
			"vine":
				out = [_lvl.get_node_or_null("Soil")]
	elif level == 2:
		match key:
			"drawer":
				out = [_drawer]
			"take":
				out = [_battery]
			"gap":
				out = [_lvl.get_node_or_null("GapEndA"), _lvl.get_node_or_null("GapEndB")]
			"plug":
				out = [_plug]
			"pot":
				out = [_lvl.get_node_or_null("DeskPot"), _lvl.get_node_or_null("DeskSprout")]
			"vine":
				out = [_desk_vine]
	else:
		match key:
			"door":
				out = [_lvl.get_node_or_null("Door3")]
			"pump":
				out = [_pump]
			"board":
				out = [_board]
			"screen_pull":
				out = [_screen]
			"window":
				out = [_win_sash]
	return out

## 轮廓外扩多少：小东西细一点，大东西粗一点才看得出来
func _hl_grow(key: String) -> float:
	match key:
		"door":
			return 0.14
		"crawl":
			return 0.095
		"drawer":
			return 0.085
		"screen_pull":
			return 0.08
		"window":
			return 0.08
		"board":
			return 0.075
		"vine":
			return 0.065
		"pot":
			return 0.055
		"pump":
			return 0.05
		"gap":
			return 0.045
		"plug":
			return 0.04
		"latch":
			return 0.04
		"take":
			return 0.035
	return 0.06

func _hl_reset() -> void:
	InteractGlow.clear(_hl_meshes)
	_hl_mat = null
	_hl_key = ""
	_hl_time = 0.0

func _update_interact_glow(delta: float) -> void:
	var key: String = "" if (touch_mode or tips_open or pause_open) else interact_key()
	if key != _hl_key:
		InteractGlow.clear(_hl_meshes)
		_hl_mat = null
		_hl_key = key
		_hl_time = 0.0
		if key != "":
			_hl_mat = InteractGlow.make_mat(_hl_grow(key))
			for nd in _hl_targets(key):
				InteractGlow.apply(nd, _hl_mat, _hl_meshes)
	if _hl_mat != null and _hl_key != "":
		_hl_time += delta
		_hl_mat.set_shader_parameter("power", 0.65 + 0.35 * sin(_hl_time * 5.2))

## 木人让盆栽的藤翻过桌沿、垂到椅面（下桌的梯子）
func _grow_desk_vine() -> void:
	if desk_vine:
		return
	desk_vine = true
	audio.play("grow", 1.0, -3.0)
	_desk_vine.visible = true
	_desk_vine.scale = Vector3(0.02, 0.02, 0.02)
	_tween = create_tween()
	_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(_desk_vine, "scale", Vector3.ONE, 0.8)
	_toast("盆栽的藤翻过桌沿，垂到了椅面上")

func _vine_action(c) -> void:
	match c.kind:
		1:
			_toast("这么细的藤，纸人抓不住——她一跳就飘了")
		2:
			_slide_vine(c)
		_:
			_slide_vine(c)

func _slide_vine(c) -> void:
	if busy:
		return
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	c.scripted_pose = true
	c.facing = 0.0                       # 面朝 +z（滑下去的方向）
	c.model.rotation = Vector3(deg_to_rad(8.0), 0.0, 0.0)
	audio.play("climb", float(AudioScript.CHAR_PITCH.get(c.kind, 1.0)), -4.0)
	# 吊在藤上左右晃（代入感）
	_wiggle = create_tween().set_loops(0)
	_wiggle.set_trans(Tween.TRANS_SINE)
	_wiggle.tween_property(c.model, "rotation:z", 0.24, 0.24)
	_wiggle.tween_property(c.model, "rotation:z", -0.24, 0.48)
	_wiggle.tween_property(c.model, "rotation:z", 0.24, 0.24)
	_tween = create_tween()
	_tween.tween_property(c, "position", Vector3(4.02, -0.28, 1.78), 0.26).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(c, "position", Vector3(3.86, -0.78, 2.45), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(c, "position", Vector3(3.15, -1.08, 4.10), 0.52).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(c, "position", Vector3(2.45, -1.16, 6.10), 0.46).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(c, "position", L2_VINE_END, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.finished.connect(_on_vine_done.bind(c))

func _on_vine_done(c) -> void:
	if _wiggle != null and _wiggle.is_valid():
		_wiggle.kill()
	if c.model != null:
		c.model.rotation = Vector3(0.0, c.facing, 0.0)
	c.scripted_pose = false
	audio.play("land", float(AudioScript.CHAR_PITCH.get(c.kind, 1.0)), -8.0)
	_on_action_done(c)

func _crawl_drawer(c) -> void:
	if busy:
		return
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	c.scripted_pose = true
	c.facing = 0.0                       # 面朝 +z（桌沿 / 抽屉方向）
	var m: Node3D = c.model
	m.rotation = Vector3.ZERO
	audio.play("slip", 1.0, -3.0)
	_tween = create_tween()
	_tween.tween_property(c, "position", Vector3(-3.6, 0.0, 1.42), 0.24).set_trans(Tween.TRANS_SINE)
	_tween.set_parallel(true)
	_tween.tween_property(m, "rotation:x", deg_to_rad(80.0), 0.24)
	_tween.tween_property(m, "position:y", 0.14, 0.24)
	_tween.set_parallel(false)
	_tween.tween_property(c, "position", Vector3(-3.6, -0.38, 1.62), 0.45).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_open_drawer)
	_tween.tween_interval(0.5)
	_tween.tween_property(c, "position", Vector3(-3.6, 0.0, 1.32), 0.45).set_trans(Tween.TRANS_SINE)
	_tween.set_parallel(true)
	_tween.tween_property(m, "rotation:x", 0.0, 0.24)
	_tween.tween_property(m, "position:y", 0.0, 0.24)
	_tween.set_parallel(false)
	_tween.finished.connect(_on_crawl_done.bind(c))

func _open_drawer() -> void:
	if drawer_open:
		return
	drawer_open = true
	audio.play("gate", 1.5, -8.0)
	var t := create_tween()
	t.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_drawer, "position:z", 0.75, 0.42)
	if _drawer_tray != null:
		_drawer_tray.visible = true
	if _battery != null:
		_battery.visible = true
	_toast("抽屉被从里面顶开了——里面躺着一节电池")

func _take_battery(c) -> void:
	if busy:
		return
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	audio.play("plate", 1.15, -6.0)
	_toast("咔哒——电池装进了电池盒")
	_tween = create_tween()
	var target_local: Vector3 = L2_BATTERY_BOX_POS + Vector3(-0.14, 0.12, 0.0) - _drawer.position
	_tween.tween_property(_battery, "position", target_local, 0.5).set_trans(Tween.TRANS_SINE)
	_tween.finished.connect(_on_battery_in.bind(c))

func _on_battery_in(c) -> void:
	battery_in = true
	if _gap_spark != null:
		_gap_spark.visible = true
	_on_action_done(c)

func _gap_action(c) -> void:
	if circuit_on:
		if c.kind == 3:
			_release_metal(c)
		return
	match c.kind:
		3:
			_conduct_metal(c)
		2:
			_toast("木人拿着它也没用——电过不去")
		_:
			_shock_paper(c, "纸人一碰电就弹开了")

func _conduct_metal(c) -> void:
	circuit_on = true
	fan_on = true
	audio.play("shock", 0.9, -8.0)
	audio.set_fan(true)
	c.frozen = true
	c.velocity = Vector3.ZERO
	c.scripted_pose = true
	c.facing = 0.0
	c.model.rotation = Vector3(deg_to_rad(42.0), 0.0, 0.0)
	_wiggle = create_tween().set_loops(0)
	_wiggle.tween_property(c.model, "rotation:z", 0.07, 0.07)
	_wiggle.tween_property(c.model, "rotation:z", -0.07, 0.07)
	if _gap_spark != null:
		_gap_spark.visible = false
	if _fan_dust != null:
		_fan_dust.emitting = true
	if _wind_beam != null:
		_wind_beam.visible = true
	_toast("嗞啦——金属人把电接上了，风扇转起来了")

func _release_metal(c) -> void:
	circuit_on = false
	fan_on = false
	audio.set_fan(false)
	if _wiggle != null and _wiggle.is_valid():
		_wiggle.kill()
	if c.model != null:
		c.model.rotation = Vector3.ZERO
	c.scripted_pose = false
	c.frozen = false
	if _gap_spark != null and battery_in:
		_gap_spark.visible = true
	if _fan_dust != null:
		_fan_dust.emitting = false
	if _wind_beam != null:
		_wind_beam.visible = false
	_toast("金属人松开手——风扇转不动了")

func _plug_action(c) -> void:
	match c.kind:
		2:
			_set_plugged(not plugged)
			if plugged:
				audio.play("plate", 1.1, -6.0)
				_toast("插头插回去了——电线又带电了")
			else:
				audio.play("plate", 1.0, -4.0)
				_toast("咔哒——插头拔下来了，电线不烫了")
		1:
			if plugged:
				_shock_paper(c, "纸人一碰电就弹开了")
			else:
				_toast("插头太紧，纸人推不动")
		_:
			if plugged:
				_shock_metal(c, "电全跑到金属人身上了——他僵住了")
			else:
				_toast("没电——金属人碰它什么也不会发生")

func _set_plugged(v: bool) -> void:
	plugged = v
	if _lamp_light != null:
		_lamp_light.light_energy = 1.35 if v else 0.0
	if _arc != null:
		_arc.visible = v
	if _plug != null:
		_plug.position = _plug_home if v else _plug_home + Vector3(-0.12, 0.26, 0.42)

func _shock_paper(c, msg: String) -> void:
	if busy:
		return
	audio.play("shock", 1.35, -6.0)
	_toast(msg)
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	var from: Vector3 = c.position
	_tween = create_tween()
	_tween.tween_property(c, "position", from + Vector3(-0.45, 0.3, 0.0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(c, "position", from + Vector3(-0.62, 0.0, 0.0), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.finished.connect(_on_action_done.bind(c))

func _shock_metal(c, msg: String) -> void:
	if busy:
		return
	audio.play("shock", 0.8, -4.0)
	_toast(msg)
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	_wiggle = create_tween().set_loops(0)
	_wiggle.tween_property(c.model, "rotation:z", 0.12, 0.06)
	_wiggle.tween_property(c.model, "rotation:z", -0.12, 0.06)
	get_tree().create_timer(1.5).timeout.connect(_on_shock_done.bind(c))

func _on_shock_done(c) -> void:
	if _wiggle != null and _wiggle.is_valid():
		_wiggle.kill()
	if c.model != null:
		c.model.rotation.z = 0.0
	_on_action_done(c)


# ================== 第三关：男孩的房间（鱼缸 · 窗） ==================

func _in_zone_xy(p: Vector3, c: Vector3, r: float) -> bool:
	return Vector2(p.x, p.z).distance_to(Vector2(c.x, c.z)) <= r

## 在鱼缸的水里（缸口范围内、低于水面）
func _in_tank(p: Vector3) -> bool:
	return p.x > L3_TANK_X0 + 0.04 and p.x < L3_TANK_X1 - 0.04 and p.z > L3_TANK_Z0 + 0.04 and p.z < L3_TANK_Z1 - 0.04 and p.y < L3_CAB_TOP - 0.05

## 在缸的开口范围内（低于台面，不管有没有水）
func _in_tank_water(p: Vector3) -> bool:
	return p.x > L3_TANK_X0 and p.x < L3_TANK_X1 and p.z > L3_TANK_Z0 and p.z < L3_TANK_Z1 and p.y < L3_CAB_TOP - 0.05

func _at_dock(c) -> bool:
	return _in_zone_xy(c.position, L3_A_DOCK, 1.35) or _in_zone_xy(c.position, L3_B_DOCK, 1.35)

func _paper_on_board() -> bool:
	var p = chars.get(1)
	if p == null or _board == null:
		return false
	return absf(p.position.x - _board.position.x) < L3_BOARD_HX + 0.17 and absf(p.position.z - _board.position.z) < L3_BOARD_HZ + 0.14 and p.position.y > L3_WATER_Y - 0.32 and p.position.y < L3_WATER_Y + 0.25

func _build_room3() -> void:
	var wood := Color(0.62, 0.44, 0.28)
	var white := Color(0.93, 0.92, 0.88)
	var wallc := Color(0.79, 0.72, 0.62)
	# ---- 地板 ----
	_add_box(_lvl, Vector3(0, L3_FLOOR_Y - 0.15, 4.0), Vector3(22.0, 0.3, 12.0), Color(0.55, 0.42, 0.30), true, "Floor3", false)
	for i in range(7):
		var fz: float = -1.6 + i * 1.6
		_add_box(_lvl, Vector3(0, L3_FLOOR_Y + 0.006, fz), Vector3(22.0, 0.012, 1.6), Color(1, 1, 1), false, "Floor3Plank%d" % i,
			true, 0.0, 1.0, "tex_wood_floor", Vector2(3.2, 0.25), Vector2(0.13 * i, 0.25 * (i % 4)))
	# ---- 三面墙（右墙留窗洞：z 4.25..5.55 / y −0.1..1.25）----
	_add_box(_lvl, Vector3(0, -0.1, -2.15), Vector3(22.4, 5.2, 0.3), wallc, true, "WallBack3", false)
	_add_box(_lvl, Vector3(-11.15, -0.1, 4.0), Vector3(0.3, 5.2, 12.4), wallc, true, "WallLeft3", false)
	_add_box(_lvl, Vector3(11.15, -1.45, 4.0), Vector3(0.3, 2.5, 12.4), wallc, true, "WallRight3Low", false)
	_add_box(_lvl, Vector3(11.15, 1.15, 0.975), Vector3(0.3, 2.7, 6.05), wallc, true, "WallRight3A", false)
	_add_box(_lvl, Vector3(11.15, 1.15, 8.1), Vector3(0.3, 2.7, 4.2), wallc, true, "WallRight3B", false)
	_add_box(_lvl, Vector3(11.15, 1.875, 5.0), Vector3(0.3, 1.25, 2.0), wallc, true, "WallRight3Top", false)
	# 踢脚线（视觉）
	_add_box(_lvl, Vector3(0, L3_FLOOR_Y + 0.18, -1.96), Vector3(22.0, 0.36, 0.1), white, false, "Skirt3B")
	_add_box(_lvl, Vector3(-10.96, L3_FLOOR_Y + 0.18, 4.0), Vector3(0.1, 0.36, 12.0), white, false, "Skirt3L")
	# ---- 房门（左墙）：把手离地 3.6、门底塞着门垫 —— 打不开 ----
	_add_box(_lvl, Vector3(-10.94, -1.0, 3.2), Vector3(0.14, 3.4, 2.2), Color(0.87, 0.82, 0.72), false, "Door3")
	_add_box(_lvl, Vector3(-10.86, -1.0, 3.2), Vector3(0.04, 3.2, 2.0), Color(0.78, 0.72, 0.62), false, "Door3Panel")
	var handle := MeshInstance3D.new()
	handle.name = "Door3Handle"
	var hm := SphereMesh.new()
	hm.radius = 0.14
	hm.height = 0.28
	handle.mesh = hm
	handle.position = Vector3(-10.80, 0.88, 2.5)
	handle.material_override = _mat(Color(0.82, 0.70, 0.40), 0.3, 0.85)
	_lvl.add_child(handle)
	_add_box(_lvl, Vector3(-10.68, L3_FLOOR_Y + 0.05, 3.2), Vector3(0.46, 0.1, 2.2), Color(0.34, 0.30, 0.26), true, "DoorMat3")
	# ---- 背景：书桌（第二关那张，桌面 y=0）+ 书墙 + 蜡笔画 ----
	_add_box(_lvl, Vector3(0, -0.225, 0), Vector3(12.0, 0.45, 3.2), Color(1, 1, 1), true, "DeskTop3", true, 0.0, 1.0, "tex_wood_floor", Vector2(2.2, 0.5))
	_add_box(_lvl, Vector3(0, -0.78, 1.68), Vector3(12.0, 0.66, 0.1), wood, false, "DeskApron3")
	_add_box(_lvl, Vector3(-5.5, -1.9, 1.1), Vector3(0.3, 2.4, 0.3), wood, false, "DeskLeg3L")
	_add_box(_lvl, Vector3(5.5, -1.9, 0.85), Vector3(0.3, 2.4, 0.3), wood, false, "DeskLeg3R")
	_add_box(_lvl, Vector3(0, 0.7, -1.78), Vector3(12.0, 1.4, 0.3), Color(0.6, 0.45, 0.3), false, "BookWall3")
	var bcols := [Color(0.72, 0.30, 0.26), Color(0.30, 0.45, 0.62), Color(0.80, 0.66, 0.30), Color(0.35, 0.52, 0.36), Color(0.62, 0.40, 0.58), Color(0.78, 0.55, 0.34)]
	for i in range(6):
		var hh: float = 0.86 + 0.09 * float((i * 3) % 4)
		var bk := _add_box(_lvl, Vector3(-5.15 + i * 1.04, hh * 0.5, -1.62), Vector3(0.92, hh, 0.34), bcols[i], false, "Book3_%d" % i)
		bk.rotation_degrees = Vector3(0, 0, 2.0 if i % 2 == 0 else -1.5)
	_quad(_lvl, Vector3(1.05, 1.61, -1.86), Vector2(1.35, 1.0), Vector3(-90, 14, 0), "tex_crayon", false, 1.0, "BgCrayon3")
	# ---- 椅子（起点；座面顶 y=−1.0）----
	_add_box(_lvl, Vector3(0.9, -1.15, 8.4), Vector3(2.6, 0.3, 3.0), Color(0.85, 0.56, 0.40), true, "Chair3Seat")
	_add_box(_lvl, Vector3(0.9, -0.32, 9.86), Vector3(2.6, 1.36, 0.16), Color(0.80, 0.52, 0.36), true, "Chair3Back")
	for lx in [-0.3, 2.1]:
		_add_box(_lvl, Vector3(float(lx), -2.0, 7.1), Vector3(0.22, 1.4, 0.22), wood, false, "Chair3LegF%d" % int(lx * 10))
		_add_box(_lvl, Vector3(float(lx), -2.0, 9.6), Vector3(0.22, 1.4, 0.22), wood, false, "Chair3LegB%d" % int(lx * 10))
	# ---- 地毯 + 地上的玩具（纯地形 / 氛围）----
	_add_box(_lvl, Vector3(1.2, L3_FLOOR_Y + 0.02, 4.6), Vector3(7.6, 0.04, 4.6), Color(0.90, 0.56, 0.38), false, "Rug3")
	_add_box(_lvl, Vector3(1.2, L3_FLOOR_Y + 0.045, 3.5), Vector3(7.2, 0.012, 0.5), Color(0.97, 0.84, 0.66), false, "Rug3Stripe1")
	_add_box(_lvl, Vector3(1.2, L3_FLOOR_Y + 0.045, 4.9), Vector3(7.2, 0.012, 0.5), Color(0.97, 0.84, 0.66), false, "Rug3Stripe2")
	_add_box(_lvl, Vector3(-4.6, L3_FLOOR_Y + 0.75, 2.6), Vector3(2.4, 1.5, 2.4), Color(0.62, 0.48, 0.34), true, "ToyBox3")
	_add_box(_lvl, Vector3(-4.6, L3_FLOOR_Y + 1.52, 2.6), Vector3(2.6, 0.08, 2.6), Color(0.86, 0.74, 0.52), false, "ToyBox3Lid")
	_add_box(_lvl, Vector3(3.3, L3_FLOOR_Y + 0.25, 1.3), Vector3(0.5, 0.5, 0.5), Color(0.78, 0.42, 0.30), true, "Ball3", false)
	var ball := MeshInstance3D.new()
	ball.name = "Ball3Mesh"
	var bsm := SphereMesh.new()
	bsm.radius = 0.26
	bsm.height = 0.52
	ball.mesh = bsm
	ball.position = Vector3(3.3, L3_FLOOR_Y + 0.26, 1.3)
	ball.material_override = _mat(Color(0.88, 0.52, 0.32), 0.7)
	_lvl.add_child(ball)
	_add_box(_lvl, Vector3(2.4, L3_FLOOR_Y + 0.08, 3.1), Vector3(0.86, 0.16, 0.36), Color(0.42, 0.46, 0.56), true, "Slipper3A")
	_add_box(_lvl, Vector3(1.5, L3_FLOOR_Y + 0.08, 2.8), Vector3(0.86, 0.16, 0.36), Color(0.42, 0.46, 0.56), true, "Slipper3B")
	_add_box(_lvl, Vector3(5.0, L3_FLOOR_Y + 0.05, 4.9), Vector3(1.0, 0.1, 0.8), Color(0.86, 0.72, 0.42), true, "PictureBook3")
	# ---- 上柜台阶（每级 0.30）：地上推来的三块积木（第 1-3 级）→ 绘本摞（第 4 级）→ 矮脚凳（第 5 级）→ 柜台面 ----
	_add_box(_lvl, Vector3(L3_BOOKS_POS.x, (L3_BOOKS_POS.y + L3_FLOOR_Y) * 0.5, L3_BOOKS_POS.z), Vector3(0.48, L3_BOOKS_POS.y - L3_FLOOR_Y, 1.05), Color(0.42, 0.52, 0.68), true, "BookStack3")
	for i in range(4):
		_add_box(_lvl, Vector3(L3_BOOKS_POS.x, L3_BOOKS_POS.y - 0.03 - 0.30 * float(i), L3_BOOKS_POS.z + 0.02 * float(i) - 0.03), Vector3(0.44, 0.05, 1.0), Color(0.93, 0.90, 0.82), false, "BookStack3Sec%d" % i)
	_add_box(_lvl, Vector3(L3_STOOL_POS.x, (L3_STOOL_POS.y + L3_FLOOR_Y) * 0.5, L3_STOOL_POS.z), Vector3(0.52, L3_STOOL_POS.y - L3_FLOOR_Y, 1.2), Color(0.74, 0.54, 0.36), true, "StepStool3")
	_add_box(_lvl, Vector3(L3_STOOL_POS.x, L3_STOOL_POS.y + 0.03, L3_STOOL_POS.z), Vector3(0.48, 0.06, 1.14), Color(0.90, 0.46, 0.36), false, "StepStool3Cushion")
	# ---- 地上散落的三块积木（高低不同；只有金属人推得动 → 推到柜前排成头三级台阶）----
	_l3_blocks = []
	var bcols3 := [Color(0.86, 0.36, 0.32), Color(0.35, 0.55, 0.72), Color(0.93, 0.76, 0.30)]
	var bhome3 := [Vector3(6.9, 0.0, 3.4), Vector3(4.3, 0.0, 3.6), Vector3(2.4, 0.0, 2.2)]
	for i in range(3):
		var bh: float = float(L3_BLOCK_H[i])
		var bpos := Vector3(bhome3[i].x, L3_FLOOR_Y + bh * 0.5, bhome3[i].z)
		var bnd: Node3D = _add_box(_lvl, bpos, Vector3(0.62, bh, 0.62), bcols3[i], true, "PushBlock3%d" % i)
		_l3_blocks.append({"node": bnd, "h": bh, "half": L3_BLOCK_HALF})
	# ---- 鱼缸柜（沿右墙；台面 y=−0.9）----
	var cabc := Color(0.55, 0.62, 0.58)
	_add_box(_lvl, Vector3(9.8, -2.225, 1.85), Vector3(1.6, 0.95, 7.5), Color(0.46, 0.40, 0.31), true, "CabBody3Low")    # 从地板到缸底 −1.75（z −1.9..5.6）
	_add_box(_lvl, Vector3(9.8, -1.325, -1.25), Vector3(1.6, 0.85, 1.3), cabc, true, "CabDockA3")                     # A 码头（z −1.9..−0.6）
	_add_box(_lvl, Vector3(9.8, -1.325, 5.1), Vector3(1.6, 0.85, 1.0), cabc, true, "CabDockB3")                       # B 码头（z 4.6..5.6）
	_add_box(_lvl, Vector3(9.05, -1.325, 2.0), Vector3(0.1, 0.85, 5.2), cabc, true, "TankWall3F", false)
	_add_box(_lvl, Vector3(10.55, -1.325, 2.0), Vector3(0.1, 0.85, 5.2), cabc, true, "TankWall3B", false)
	_add_glass(_lvl, Vector3(9.02, -1.325, 2.0), Vector3(0.06, 0.8, 5.14), "TankGlass3F", 0.24)
	_add_glass(_lvl, Vector3(10.52, -1.325, 2.0), Vector3(0.06, 0.8, 5.14), "TankGlass3B", 0.24)
	_add_box(_lvl, Vector3(10.9, -1.8, 1.85), Vector3(0.2, 1.8, 7.5), Color(0.43, 0.37, 0.29), true, "CabGap3")         # 柜与墙之间填实（只留 0.2 窄台）
	_add_box(_lvl, Vector3(10.7, -1.8, 1.85), Vector3(0.2, 1.8, 7.5), Color(0.50, 0.55, 0.50), true, "CabBackFill3")    # 再填一块：把柜后那条窄台收窄到 0.2
	_add_box(_lvl, Vector3(10.75, -0.55, 5.0), Vector3(0.5, 0.7, 2.1), Color(0.90, 0.87, 0.80), true, "WindowSill3")
	_add_box(_lvl, L3_SILLBOX_POS, Vector3(0.55, 0.35, 0.5), Color(0.78, 0.62, 0.44), true, "SillBox3")                  # B 码头 → 窗台 的半级（顶 −0.55）
	# 缸内：砂 / 水 / 水面 / 沉木 / 水草 / 出水台阶 / 滤筒 / 气泡 / 鱼
	_add_box(_lvl, Vector3(9.8, -1.72, 2.0), Vector3(1.34, 0.06, 5.1), Color(0.88, 0.82, 0.66), false, "TankSand3")
	_add_box(_lvl, Vector3(9.8, -1.40, 2.0), Vector3(1.38, 0.68, 5.14), Color(0.34, 0.70, 0.86), false, "TankWater3", true, 0.0, 0.28)
	_water_surf = _add_box(_lvl, Vector3(9.8, L3_WATER_Y - 0.02, 2.0), Vector3(1.38, 0.03, 5.14), Color(0.62, 0.90, 0.98), false, "TankSurface3", true, 0.0, 0.52)
	_add_box(_lvl, Vector3(9.45, -1.60, 1.30), Vector3(1.0, 0.26, 0.28), Color(0.40, 0.29, 0.20), false, "TankDriftwood3")
	for i in range(3):
		_add_box(_lvl, Vector3(10.30, -1.52, 2.55 + float(i) * 0.22), Vector3(0.06, 0.5 + 0.06 * float(i), 0.06), Color(0.32, 0.58, 0.34), false, "TankWeed3_%d" % i)
	_add_box(_lvl, Vector3(10.10, -1.60, 4.12), Vector3(0.70, 0.30, 0.26), Color(0.60, 0.60, 0.56), true, "TankStep3A")    # 出水台阶①（顶 −1.45；在金属人泳道那侧）
	_add_box(_lvl, Vector3(10.10, -1.45, 4.42), Vector3(0.70, 0.60, 0.24), Color(0.60, 0.60, 0.56), true, "TankStep3B")   # 出水台阶②（顶 −1.15）
	_pump = _add_box(_lvl, L3_PUMP_POS, Vector3(0.34, 0.32, 0.34), Color(0.22, 0.24, 0.28), false, "Pump3")
	_add_box(_pump, Vector3(0.0, 0.2, 0.0), Vector3(0.12, 0.08, 0.12), Color(0.95, 0.80, 0.30), false, "PumpSwitch3")
	_bubbles = CPUParticles3D.new()
	_bubbles.name = "TankBubbles3"
	_bubbles.position = Vector3(L3_PUMP_POS.x, -1.52, L3_PUMP_POS.z)
	_bubbles.amount = 16
	_bubbles.lifetime = 1.5
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_bubbles.emission_sphere_radius = 0.07
	_bubbles.direction = Vector3(0, 1, 0)
	_bubbles.spread = 10.0
	_bubbles.gravity = Vector3(0, 0.5, 0)
	_bubbles.initial_velocity_min = 0.5
	_bubbles.initial_velocity_max = 0.8
	_bubbles.scale_amount_min = 0.035
	_bubbles.scale_amount_max = 0.07
	var bq := QuadMesh.new()
	bq.size = Vector2(1.0, 1.0)
	_bubbles.mesh = bq
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.86, 0.96, 1.0, 0.8)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_bubbles.material_override = bmat
	_lvl.add_child(_bubbles)
	# 两条小鱼（摆尾）
	_fish = []
	for fi in range(2):
		var fm := MeshInstance3D.new()
		fm.name = "Fish3_%d" % fi
		var fsm := SphereMesh.new()
		fsm.radius = 0.09
		fsm.height = 0.2
		fsm.radial_segments = 10
		fsm.rings = 6
		fm.mesh = fsm
		fm.scale = Vector3(1.0, 1.0, 2.2)
		fm.material_override = _mat(Color(0.95, 0.55, 0.24) if fi == 0 else Color(0.93, 0.86, 0.60), 0.6)
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fbase := Vector3(9.62 + 0.30 * float(fi), -1.38 - 0.11 * float(fi), 1.05 + 0.85 * float(fi))
		fm.position = fbase
		_lvl.add_child(fm)
		_fish.append({"node": fm, "base": fbase, "ph": 1.6 * float(fi) + 0.4})
	# 鱼缸灯（夹在 A 码头柜沿，冷蓝绿 —— 夜里屋里唯一亮源）
	_add_box(_lvl, Vector3(9.9, -0.70, -0.86), Vector3(0.06, 0.06, 0.5), Color(0.24, 0.26, 0.30), false, "TankLampArm3")
	var head := _add_box(_lvl, Vector3(9.9, -0.66, -0.54), Vector3(1.0, 0.07, 0.26), Color(0.20, 0.22, 0.26), false, "TankLampHead3")
	var l3l := OmniLight3D.new()
	l3l.name = "TankLight3"
	l3l.position = Vector3(9.9, -0.52, 1.4)
	l3l.light_color = Color(0.42, 0.86, 1.0)
	l3l.light_energy = 2.6
	l3l.omni_range = 9.5
	l3l.omni_attenuation = 1.4
	_lvl.add_child(l3l)
	_l3_room_light = l3l
	# 泡沫板（浮在水面；推 A / B 码头）—— 板面 y=−1.04
	_board = _add_box(_lvl, Vector3(L3_BOARD_X, L3_WATER_Y - 0.04, L3_BOARD_Z_B), Vector3(L3_BOARD_HX * 2.0, 0.08, L3_BOARD_HZ * 2.0), Color(0.95, 0.94, 0.88), true, "FloatBoard3")
	_board_from = _board.position
	for bz in [-1.0, 1.0]:
		_add_box(_board, Vector3(0.0, 0.045, 0.12 * float(bz)), Vector3(0.12, 0.02, 0.14), Color(0.78, 0.76, 0.68), false, "BoardPad3_%d" % int(bz))
	# ---- 窗：白框 + 两扇推拉玻璃（前扇可滑开）+ 室内侧磁吸纱窗 ----
	_add_box(_lvl, Vector3(11.08, 0.575, 3.96), Vector3(0.18, 1.46, 0.09), white, false, "WinFrame3A")
	_add_box(_lvl, Vector3(11.08, 0.575, 6.04), Vector3(0.18, 1.46, 0.09), white, false, "WinFrame3B")
	_add_box(_lvl, Vector3(11.08, 1.29, 5.0), Vector3(0.18, 0.09, 2.08), white, false, "WinFrame3T")
	_add_box(_lvl, Vector3(11.08, -0.16, 5.0), Vector3(0.18, 0.09, 2.08), white, false, "WinFrame3Bot")
	_win_sash = _add_box(_lvl, Vector3(11.05, 0.575, L3_WIN_SASH_Z), Vector3(0.05, 1.35, 0.90), Color(0.74, 0.90, 0.98), true, "WinSash3A")
	_set_mesh_mat(_win_sash, _glass_mat(0.42, Color(0.72, 0.86, 0.98)))
	# 窗扇的白边（跟着窗扇一起滑，滑开时一眼看得出）
	_add_box(_win_sash, Vector3(0.0, 0.675, 0.0), Vector3(0.08, 0.07, 0.92), white, false, "WinSash3AFrameT")
	_add_box(_win_sash, Vector3(0.0, -0.675, 0.0), Vector3(0.08, 0.07, 0.92), white, false, "WinSash3AFrameB")
	_add_box(_win_sash, Vector3(0.0, 0.0, 0.45), Vector3(0.08, 1.35, 0.07), white, false, "WinSash3AFrameZ0")
	_add_box(_win_sash, Vector3(0.0, 0.0, -0.45), Vector3(0.08, 1.35, 0.07), white, false, "WinSash3AFrameZ1")
	_add_box(_lvl, Vector3(11.06, 0.575, L3_WIN_FIX_Z), Vector3(0.05, 1.35, 0.90), Color(0.74, 0.90, 0.98), true, "WinSash3B", false)
	_add_box(_lvl, Vector3(11.02, 0.575, L3_WIN_FIX_Z), Vector3(0.03, 1.33, 0.86), Color(0.74, 0.90, 0.98), false, "WinSash3BGlass", true, 0.0, 0.42)
	_add_box(_lvl, Vector3(11.0, 1.215, L3_WIN_FIX_Z), Vector3(0.06, 0.07, 0.92), white, false, "WinSash3BFrameT")
	_add_box(_lvl, Vector3(11.0, -0.065, L3_WIN_FIX_Z), Vector3(0.06, 0.07, 0.92), white, false, "WinSash3BFrameB")
	# 纱窗（整片：网 + 四边磁条）
	_screen = Node3D.new()
	_screen.name = "Screen3"
	_screen.position = L3_SCREEN_POS
	_lvl.add_child(_screen)
	_add_box(_screen, Vector3.ZERO, Vector3(0.02, 1.36, 2.02), Color(0.82, 0.84, 0.88), false, "ScreenMesh3", true, 0.0, 0.42)
	var magc := Color(0.24, 0.26, 0.30)
	_add_box(_screen, Vector3(0.02, 0.70, 0.0), Vector3(0.05, 0.08, 2.04), magc, false, "ScreenMagT")
	_add_box(_screen, Vector3(0.02, -0.70, 0.0), Vector3(0.05, 0.08, 2.04), magc, false, "ScreenMagB")
	_add_box(_screen, Vector3(0.02, 0.0, 1.02), Vector3(0.05, 1.36, 0.08), magc, false, "ScreenMagZ0")
	_add_box(_screen, Vector3(0.02, 0.0, -1.02), Vector3(0.05, 1.36, 0.08), magc, false, "ScreenMagZ1")
	for mi in range(4):
		_add_box(_screen, Vector3(0.045, 0.70, -0.72 + float(mi) * 0.48), Vector3(0.03, 0.1, 0.16), Color(0.12, 0.13, 0.15), false, "ScreenMagBoltT%d" % mi)
		_add_box(_screen, Vector3(0.045, -0.70, -0.72 + float(mi) * 0.48), Vector3(0.03, 0.1, 0.16), Color(0.12, 0.13, 0.15), false, "ScreenMagBoltB%d" % mi)
	# 窗外月光（纱窗塌下来后变亮）
	var ml := OmniLight3D.new()
	ml.name = "MoonLight3"
	ml.position = Vector3(11.9, 0.7, 5.0)
	ml.light_color = Color(0.86, 0.92, 1.0)
	ml.light_energy = 0.55
	ml.omni_range = 6.5
	_lvl.add_child(ml)
	_l3_moon_light = ml
	# ---- 雨棚（出口）----
	_add_box(_lvl, Vector3(12.75, L3_AWNING_Y - 0.15, 5.1), Vector3(3.6, 0.3, 2.8), Color(0.52, 0.44, 0.36), true, "Awning3")
	_add_box(_lvl, Vector3(12.7, L3_AWNING_Y + 0.02, 5.05), Vector3(2.0, 0.03, 1.7), Color(0.92, 0.42, 0.26), false, "AwningPad3")
	var cream := Color(0.98, 0.88, 0.72)
	_add_box(_lvl, Vector3(12.7, L3_AWNING_Y + 0.045, 4.24), Vector3(2.0, 0.016, 0.1), cream, false, "AwnEdge3F")
	_add_box(_lvl, Vector3(12.7, L3_AWNING_Y + 0.045, 5.86), Vector3(2.0, 0.016, 0.1), cream, false, "AwnEdge3B")
	for ring in [[0.5, cream], [0.32, Color(0.92, 0.42, 0.26)]]:
		var disc := MeshInstance3D.new()
		disc.name = "AwnDisc3"
		var dm := CylinderMesh.new()
		dm.top_radius = float(ring[0])
		dm.bottom_radius = float(ring[0])
		dm.height = 0.014
		dm.radial_segments = 20
		disc.mesh = dm
		disc.position = Vector3(12.7, L3_AWNING_Y + 0.05, 5.05)
		disc.material_override = _mat(ring[1], 0.9)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lvl.add_child(disc)
	_add_box(_lvl, Vector3(13.4, L3_AWNING_Y + 0.42, 4.44), Vector3(0.08, 0.76, 0.08), Color(0.45, 0.30, 0.20), false, "AwnFlagPole3")
	_add_box(_lvl, Vector3(13.7, L3_AWNING_Y + 0.7, 4.44), Vector3(0.56, 0.34, 0.05), Color(0.95, 0.40, 0.28), false, "AwnFlag3")
	var beam_c := Vector3(12.7, L3_AWNING_Y + 0.9, 5.05)
	_quad(_lvl, beam_c, Vector2(2.0, 2.6), Vector3(0, 0, 0), "tex_beam", true, 0.24, "AwnBeam3A")
	_quad(_lvl, beam_c, Vector2(2.0, 2.6), Vector3(0, 90, 0), "tex_beam", true, 0.24, "AwnBeam3B")
	# 雨棚三面挡板（别掉下去）
	_add_box(_lvl, Vector3(14.6, L3_AWNING_Y + 1.0, 5.1), Vector3(0.2, 2.4, 2.9), Color(0.5, 0.5, 0.5), true, "AwnBound3X", false)
	_add_box(_lvl, Vector3(12.75, L3_AWNING_Y + 1.0, 3.66), Vector3(3.6, 2.4, 0.2), Color(0.5, 0.5, 0.5), true, "AwnBound3Z0", false)
	_add_box(_lvl, Vector3(12.75, L3_AWNING_Y + 1.0, 6.54), Vector3(3.6, 2.4, 0.2), Color(0.5, 0.5, 0.5), true, "AwnBound3Z1", false)

## 第三关每帧：水的三种反应 / 湿 / 掉下去
func _check_l3(delta: float) -> void:
	var tt: float = float(Time.get_ticks_msec()) * 0.001
	if _water_surf != null:
		_water_surf.position.y = L3_WATER_Y - 0.02 + 0.008 * sin(tt * 2.2)
	for f in _fish:
		var node: Node3D = f["node"]
		var base: Vector3 = f["base"]
		node.position = Vector3(base.x + 0.30 * sin(tt * 0.8 + float(f["ph"])), base.y + 0.05 * sin(tt * 2.6 + float(f["ph"])), base.z + 0.5 * sin(tt * 0.55 + float(f["ph"])))
		node.rotation.y = 0.5 * sin(tt * 0.55 + float(f["ph"]) + 1.2)
	if _paper_wet_cd > 0.0:
		_paper_wet_cd = maxf(0.0, _paper_wet_cd - delta)
	if busy:
		return
	_l3_push_blocks(delta)
	if _ledge_snd_cd > 0.0:
		_ledge_snd_cd -= delta
	var metal = chars.get(3)
	for k in [1, 2, 3]:
		var c = chars.get(k)
		if c == null:
			continue
		var below: bool = _in_tank_water(c.position)
		var in_wet: bool = below and c.position.y < L3_WATER_Y - 0.12
		if k == 1:
			c.in_water = false
			if in_wet and _paper_wet_cd <= 0.0 and not won:
				_paper_wet_cd = 2.0
				_l3_paper_wet(c)
		elif k == 2:
			# 站在缸里台阶上 / 缸底就不算「浮着」（否则会被 water_y 拽下去）
			if below and c.velocity.y <= 0.05 and not c.is_on_floor():
				c.in_water = true
				c.water_y = L3_WATER_Y - 0.42
			else:
				c.in_water = false
		else:
			# 金属人：沉底（water_y < −900 是「不浮、自己沉」的暗号；这样缸里的台阶能接住他）
			if below and c.velocity.y <= 0.05 and not c.is_on_floor():
				c.in_water = true
				c.water_y = -1000.0
			else:
				c.in_water = false
		if c.position.y < -3.6:
			c.position = _spawn_of(k)
			c.velocity = Vector3.ZERO
			c.in_water = false
			_toast("%s掉下去了——回到椅子上" % c.char_name)
		# 鱼缸边沿太窄：站上去就打滑，一点点被推下水（想从边沿「绕过鱼缸」很容易掉进水里）
		var ldir: float = _l3_ledge_dir(c.position)
		if ldir == 0.0:
			_ledge_t[k] = 0.0
		else:
			_ledge_t[k] = float(_ledge_t.get(k, 0.0)) + delta
			if float(_ledge_t[k]) >= 0.20:
				_ledge_t[k] = 0.0
				c.position.x += ldir * 0.16
				if _ledge_snd_cd <= 0.0:
					_ledge_snd_cd = 0.45
					audio.play("slip", 1.15, -10.0)
					_toast("鱼缸边沿太窄了，站不稳")
	# 记下纸人「上一次站稳的干地方」：一沾水就送回这儿（绝不会送过对岸）
	var pp = chars.get(1)
	if pp != null and not pp.frozen and pp.is_on_floor() and _l3_safe_dry(pp.position) and pp.position.y > L3_FLOOR_Y + 0.02:
		_paper_dry_pos = pp.position
	# 金属人一靠近还吸着的纱窗 → 被吸住
	if screen_state == "on" and metal != null and not won and not metal.frozen:
		if metal.position.y > L3_SILL_Y - 0.2 and metal.position.x > 10.3 and _in_zone_xy(metal.position, L3_SCREEN_POS, 0.95):
			_l3_snap_metal(metal)

## 纸人落水：湿了 → 送回「起跳点」（上一次站稳的干地方，绝不是对岸）
func _l3_paper_wet(c) -> void:
	audio.play("slip", 1.25, -4.0)
	c.position = _paper_dry_pos
	c.velocity = Vector3.ZERO
	c.in_water = false
	_toast("纸人一沾水就软了")

# ---------- 第三关：可推积木 / 鱼缸薄边沿 ----------
## 站在鱼缸窄边沿上？返回该往哪边滑（+1 往 +x 掉进缸里，−1 往 −x 掉进缸里，0 = 不在边沿上）
func _l3_ledge_dir(p: Vector3) -> float:
	if p.y < -1.04 or p.y > -0.76:
		return 0.0
	if p.x > 8.97 and p.x < 9.34 and p.z > L3_TANK_Z0 + 0.02 and p.z < L3_TANK_Z1 - 0.02:      # 缸前那条 0.1 宽的薄沿（含踩在沿边外探的部分）
		return 1.0
	if p.x > 10.64 and p.x < 11.02 and p.z > L3_CAB_Z0 + 0.05 and p.z < L3_TANK_Z1 - 0.40:    # 缸后靠墙那条 0.2 宽的窄台
		return -1.0
	return 0.0

## 纸人站着的地方是不是「稳当的干地」（不在缸口 / 薄边沿 / 缸后窄台那一带）
func _l3_safe_dry(p: Vector3) -> bool:
	if _l3_ledge_dir(p) != 0.0:
		return false
	if p.x > 8.97 and p.x < 11.02 and p.z > L3_TANK_Z0 - 0.02 and p.z < L3_TANK_Z1 + 0.02:
		return false
	return true

## 积木能不能挪到 np（别出房间、别撞进别的东西里）
func _l3_block_free(np: Vector3, half: float, self_node: Node3D) -> bool:
	if np.x - half < -10.4 or np.x + half > 8.97 or np.z - half < -1.85 or np.z + half > 9.5:
		return false
	var r: Rect2 = Rect2(np.x - half, np.z - half, half * 2.0, half * 2.0)
	for sr in L3_BLOCK_SOLIDS:
		if r.intersects(sr):
			return false
	for b in _l3_blocks:
		var nd: Node3D = b["node"]
		if nd == self_node or nd == null:
			continue
		var h2: float = float(b["half"])
		if r.intersects(Rect2(nd.position.x - h2, nd.position.z - h2, h2 * 2.0, h2 * 2.0)):
			return false
	return true

## 推积木：只有金属人推得动（纸人/木人撞上去只提示「推不动」）
func _l3_push_blocks(delta: float) -> void:
	if _l3_push_hint_cd > 0.0:
		_l3_push_hint_cd = maxf(0.0, _l3_push_hint_cd - delta)
	if _l3_blocks.is_empty():
		return
	for k in [1, 2]:
		var c = chars.get(k)
		if c == null or c.frozen:
			continue
		var v0: Vector3 = c.move_dir
		if v0.length() < 0.2 or absf(c.position.y - L3_FLOOR_Y) > 0.15:
			continue
		for b in _l3_blocks:
			var nd0: Node3D = b["node"]
			var h0: float = float(b["half"])
			var to0 := Vector3(nd0.position.x - c.position.x, 0.0, nd0.position.z - c.position.z)
			if to0.length() > 0.30 + h0 + 0.14:
				continue
			if to0.normalized().dot(v0.normalized()) < 0.55:
				continue
			if _l3_push_hint_cd <= 0.0:
				_l3_push_hint_cd = 4.0
				_toast("积木纹丝不动")
			break
	var metal = chars.get(3)
	if metal == null or metal.frozen:
		return
	var mv: Vector3 = metal.move_dir
	if mv.length() < 0.2 or absf(metal.position.y - L3_FLOOR_Y) > 0.15:
		return
	var mdir: Vector3 = mv.normalized()
	for b in _l3_blocks:
		var node: Node3D = b["node"]
		var half: float = float(b["half"])
		var to_b := Vector3(node.position.x - metal.position.x, 0.0, node.position.z - metal.position.z)
		if to_b.length() > 0.34 + half + 0.14:
			continue
		if to_b.normalized().dot(mdir) < 0.55:
			continue
		var step: Vector3 = mdir * metal.move_speed * delta
		var np: Vector3 = node.position + step
		if _l3_block_free(np, half, node):
			node.position.x = np.x
			node.position.z = np.z

## 三级积木台阶是不是已经搭到了柜前（给提示用；宽松判定：三块都落在柜前那一带）
func _l3_stairs_built() -> bool:
	if _l3_blocks.size() < 3:
		return false
	for b in _l3_blocks:
		var nd: Node3D = b["node"]
		if nd == null:
			return false
		if nd.position.x < 5.6 or nd.position.x > 8.4 or nd.position.z < L3_STAIR_Z - 0.7 or nd.position.z > L3_STAIR_Z + 0.7:
			return false
	return true

## 金属人被纱窗的磁条吸住
func _l3_snap_metal(c) -> void:
	if busy:
		return
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	c.facing = -PI * 0.5
	audio.play("plate", 1.3, -4.0)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position", L3_METAL_STUCK, 0.28)
	tw.tween_callback(_l3_on_metal_stuck.bind(c))

func _l3_on_metal_stuck(c) -> void:
	screen_state = "attached"
	busy = false                                  # 他被吸住动不了（frozen），但玩家可以切人去拉他
	_toast("金属人被纱窗的磁条吸住了")

## 木人把被吸住的金属人拉下来 → 磁条脱开 → 纱窗整片塌掉
func _l3_pull_metal(c) -> void:
	if busy:
		return
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	var metal = chars[3]
	c.facing = atan2(metal.position.x - c.position.x, metal.position.z - c.position.z)
	audio.play("grow", 0.9, -4.0)
	var tw := create_tween()
	for i in 3:
		tw.tween_property(c.model, "rotation:x", 0.24, 0.11)
		tw.tween_property(metal.model, "rotation:z", 0.18, 0.11)
		tw.tween_property(c.model, "rotation:x", 0.04, 0.11)
		tw.tween_property(metal.model, "rotation:z", -0.14, 0.11)
	tw.tween_callback(_l3_screen_fall.bind(c))

func _l3_screen_fall(c) -> void:
	screen_state = "fallen"
	var metal = chars[3]
	if c.model != null:
		c.model.rotation.x = 0.0
	if metal.model != null:
		metal.model.rotation.z = 0.0
	audio.play("gate", 0.85, -2.0)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _screen != null:
		tw.tween_property(_screen, "position", Vector3(10.55, -0.12, 4.75), 0.45)
		tw.parallel().tween_property(_screen, "rotation_degrees:z", 74.0, 0.45)
	tw.parallel().tween_property(metal, "position", Vector3(10.74, L3_SILL_Y, 4.9), 0.32)
	if _l3_moon_light != null:
		tw.parallel().tween_property(_l3_moon_light, "light_energy", 2.3, 0.5)
	tw.tween_callback(_l3_on_screen_fall.bind(c))

func _l3_on_screen_fall(c) -> void:
	_toast("整片纱窗塌了下来——月光照进来了")
	_on_action_done(c)
	chars[3].frozen = false

## 金属人推开涩的玻璃窗扇
func _l3_push_window(c) -> void:
	if window_open or _win_sash == null:
		return
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	c.facing = PI * 0.5
	audio.play("plate", 1.0, -4.0)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_win_sash, "position:z", L3_WIN_SASH_OPEN_Z, 0.45)
	tw.tween_callback(_l3_on_window_open.bind(c))

func _l3_on_window_open(c) -> void:
	window_open = true
	audio.play("gate", 0.9, -4.0)
	_toast("窗扇滑开了")
	_on_action_done(c)

## 金属人在缸底按停水泵
func _l3_pump_off(c) -> void:
	if not pump_on:
		return
	pump_on = false
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	if _bubbles != null:
		_bubbles.emitting = false
	audio.play("plate", 0.85, -6.0)
	_toast("水泵停了，水面静下来了")
	get_tree().create_timer(0.25).timeout.connect(_on_action_done.bind(c))

## 木人在水里推泡沫板：推一下 → 板滑到另一头的码头（带不带纸人都一样；来回都能推，不会卡死）
func _l3_board_action(c) -> void:
	if pump_on:
		_toast("水流太急，板被顶住了")
		return
	var to_dock: String = "A" if board_dock == "B" else "B"
	var tz: float = L3_BOARD_Z_A if to_dock == "A" else L3_BOARD_Z_B
	var dz: float = tz - float(_board.position.z)
	var paper = chars.get(1)
	var carrying: bool = _paper_on_board()
	busy = true
	c.frozen = true
	c.velocity = Vector3.ZERO
	if carrying and paper != null:
		paper.frozen = true
		paper.velocity = Vector3.ZERO
	audio.play("slip", 0.9, -8.0)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_board, "position:z", tz, 0.85)
	if carrying and paper != null:
		tw.parallel().tween_property(paper, "position:z", paper.position.z + dz, 0.85)
	tw.tween_callback(_l3_board_docked.bind(c, to_dock, carrying))

func _l3_board_docked(c, dock: String, carrying: bool) -> void:
	board_dock = dock
	if carrying:
		_toast("渡过去了——板靠到 %s 码头了" % dock)
	else:
		_toast("泡沫板滑到 %s 码头了" % dock)
	_on_action_done(c)
	var paper = chars.get(1)
	if paper != null:
		paper.frozen = false

## 第三关此刻离当前角色最近、能按 F 的机关
func _l3_action_key(c) -> String:
	var p: Vector3 = c.position
	var best: String = ""
	var best_d: float = 999.0
	var d: float = Vector2(p.x, p.z).distance_to(L3_DOOR_ANCHOR)
	if p.y < -1.5 and d <= 1.35 and d < best_d:
		best = "door"
		best_d = d
	if pump_on and p.y < -1.5:
		d = Vector2(p.x, p.z).distance_to(Vector2(L3_PUMP_POS.x, L3_PUMP_POS.z))
		if d <= 0.95 and d < best_d:
			best = "pump"
			best_d = d
	if _board != null and p.y < -1.0:
		d = Vector2(p.x, p.z).distance_to(Vector2(_board.position.x, _board.position.z))
		if d <= 1.15 and d < best_d:
			best = "board"
			best_d = d
	if screen_state == "attached" and p.y > -0.7:
		d = Vector2(p.x, p.z).distance_to(Vector2(L3_SCREEN_POS.x, L3_SCREEN_POS.z))
		if d <= 1.6 and d < best_d and c.kind != 3:
			best = "screen_pull"
			best_d = d
	if screen_state == "fallen" and not window_open and p.y > -0.7:
		d = Vector2(p.x, p.z).distance_to(Vector2(L3_SCREEN_POS.x, L3_SCREEN_POS.z))
		if d <= 1.6 and d < best_d:
			best = "window"
			best_d = d
	return best

func _interact_l3(c) -> void:
	match _l3_action_key(c):
		"door":
			audio.play("gate", 0.7, -10.0)
			_toast("把手太高，拧不动")
		"pump":
			if c.kind == 3:
				_l3_pump_off(c)
			else:
				_toast("够不着")
		"board":
			if c.kind != 2:
				if c.kind == 1:
					_toast("纸人推不动")
				else:
					_toast("够不着——板在水面上")
			else:
				_l3_board_action(c)
		"screen_pull":
			if c.kind == 2:
				_l3_pull_metal(c)
			elif c.kind == 1:
				_toast("拉不动——力气太小")
		"window":
			if c.kind == 3:
				_l3_push_window(c)
			else:
				_toast("窗轨太涩了，推不动")
