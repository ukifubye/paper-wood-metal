extends Node3D
## M0 灰盒切片：玩具箱房间
## 三只玩具人（纸/木/金属）轮流操控：纸人溜缝+滑翔，木人生长+攀藤，金属人压重开门。
## 目标：三只都走进右侧的出口地毯 → 通关。

const ToyChar = preload("res://src/toy_char.gd")
const CameraRig = preload("res://src/camera_rig.gd")
const AudioScript = preload("res://src/audio.gd")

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
const SOIL_POS := Vector3(-2.0, 0.30, -1.9)    # 土堆
const VINE_POS := Vector3(-1.36, 0.30, 0.95)   # 藤梯底部
const PLATE_POS := Vector3(-4.3, 0.30, -1.95)  # 压力板
const WOOD_CLIMB_TOP := Vector3(-1.36, 2.55, 0.95)
const WOOD_OUT_POS := Vector3(0.45, 0.0, 0.95)

const EXIT_MIN := Vector2(3.4, 0.3)
const EXIT_MAX := Vector2(6.6, 2.9)

const CHAR_DEFS := {
	1: {"name": "纸人", "speed": 5.2, "jump": 5.4, "radius": 0.26, "height": 0.92,
		"color": Color(0.99, 0.97, 0.92), "spawn": Vector3(-4.2, 0.3, 0.6)},
	2: {"name": "木人", "speed": 4.1, "jump": 4.9, "radius": 0.30, "height": 1.02,
		"color": Color(0.55, 0.32, 0.12), "spawn": Vector3(-3.0, 0.3, -0.4)},
	3: {"name": "金属人", "speed": 2.9, "jump": 2.4, "radius": 0.34, "height": 1.12,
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
var plate_pressed: bool = false

var _tween: Tween
var _wiggle: Tween
var _hinge: Node3D
var _vine_root: Node3D
var _hud_status: Label
var _hud_help: Label
var _hud_hint: Label
var _win_layer: CanvasLayer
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
	_build_room()
	_build_toybox()
	_build_vine()
	_build_props()
	_build_atmosphere()
	_build_chars()
	_build_hud()
	set_active(1, true)
	_update_hud()

# ---------- 字体（Web 必须用嵌入字体，否则中文成豆腐块） ----------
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

	# 天光补光（冷、无影）：跟暖主光做冷暖对比，暗部不死黑
	var sky_fill := DirectionalLight3D.new()
	sky_fill.name = "SkyFill"
	sky_fill.rotation_degrees = Vector3(-26, 128, 0)
	sky_fill.light_color = Color(0.74, 0.84, 1.0)
	sky_fill.light_energy = 0.36
	sky_fill.shadow_enabled = false
	add_child(sky_fill)

	# 轨道相机 rig（Q/E 旋转、拖动/右键拖动、滚轮/双指缩放、C 切全局/跟随镜头、V 复位；见 src/camera_rig.gd）
	cam_rig = CameraRig.new()
	cam_rig.name = "CamRig"
	add_child(cam_rig)

# ---------- 房间 ----------
func _build_room() -> void:
	# 地板：碰撞用一整块隐形板；可见的是 8 条木地板条（贴 tex_wood_floor，每条板取贴图 1/4 高 = 一块板）
	_add_box(self, Vector3(0, -0.25, 0), Vector3(18, 0.5, 12), Color(0.78, 0.62, 0.45), true, "Floor", false)
	for i in range(8):
		var z: float = -6.0 + 0.75 + i * 1.5
		_add_box(self, Vector3(0, -0.155, z), Vector3(18, 0.31, 1.5), Color(1, 1, 1), false, "FloorPlank%d" % i,
			true, 0.0, 1.0, "tex_wood_floor", Vector2(3.0, 0.25), Vector2(0.13 * i, 0.25 * (i % 4)))
	# 墙裙（踢脚线）：贴着边界内侧一圈，把地板「框」成一块微缩景底座（不参与碰撞，藏在边界碰撞体内）
	var skirt := Color(0.93, 0.88, 0.80)
	_add_box(self, Vector3(-9.06, 0.18, 0), Vector3(0.12, 0.36, 12.0), skirt, false, "SkirtL")
	_add_box(self, Vector3(9.06, 0.18, 0), Vector3(0.12, 0.36, 12.0), skirt, false, "SkirtR")
	_add_box(self, Vector3(0, 0.18, -6.06), Vector3(18.0, 0.36, 0.12), skirt, false, "SkirtB")
	_add_box(self, Vector3(0, 0.18, 6.06), Vector3(18.0, 0.36, 0.12), skirt, false, "SkirtF")
	# 隐形边界墙
	_add_box(self, Vector3(-9.25, 2.0, 0), Vector3(0.5, 4.0, 12.5), Color(0.5, 0.5, 0.5), true, "BoundL", false)
	_add_box(self, Vector3(9.25, 2.0, 0), Vector3(0.5, 4.0, 12.5), Color(0.5, 0.5, 0.5), true, "BoundR", false)
	_add_box(self, Vector3(0, 2.0, -6.25), Vector3(18.5, 4.0, 0.5), Color(0.5, 0.5, 0.5), true, "BoundB", false)
	_add_box(self, Vector3(0, 2.0, 6.25), Vector3(18.5, 4.0, 0.5), Color(0.5, 0.5, 0.5), true, "BoundF", false)

# ---------- 玩具箱 ----------
func _build_toybox() -> void:
	var card := Color(0.80, 0.60, 0.35)
	var lid_col := Color(0.87, 0.69, 0.42)
	# 箱底（顶面 y=0.3）
	_add_box(self, Vector3(-3.0, 0.15, -0.5), Vector3(4.0, 0.3, 4.0), Color(1, 1, 1), true, "BoxFloor", true, 0.0, 1.0, "tex_cardboard", Vector2(1.6, 0.9))
	# 四面墙 = 微缩景剖面（diorama cutaway）：可见的是矮唇（0.36 高）+ 四角细立柱撑住箱盖，
	# 碰撞仍是 2.2 高的隐形墙 → 镜头转 90°/180°/-90° 后也能看清箱内（可旋转视角的前提）
	var lip_h := 0.36
	_add_box(self, Vector3(-3.0, 1.4, -2.625), Vector3(4.5, WALL_H, 0.25), card, true, "WallBackCollider", false)
	_add_box(self, Vector3(-3.0, 0.48, -2.625), Vector3(4.5, lip_h, 0.25), card, false, "WallBackLip", true, 0.0, 1.0, "tex_cardboard", Vector2(2.0, 0.6))
	_add_box(self, Vector3(-5.125, 1.4, -0.5), Vector3(0.25, WALL_H, 4.5), card, true, "WallLeftCollider", false)
	_add_box(self, Vector3(-5.125, 0.48, -0.5), Vector3(0.25, lip_h, 4.5), card, false, "WallLeftLip", true, 0.0, 1.0, "tex_cardboard", Vector2(2.0, 0.6))
	# 右墙分两段，中间留给“右侧小门”（z -1.2 .. 0.2）
	_add_box(self, Vector3(-0.875, 1.4, -1.9125), Vector3(0.25, WALL_H, 1.425), card, true, "WallRightBackCollider", false)
	_add_box(self, Vector3(-0.875, 0.48, -1.9125), Vector3(0.25, lip_h, 1.425), card, false, "WallRightBackLip", true, 0.0, 1.0, "tex_cardboard", Vector2(2.0, 0.6))
	_add_box(self, Vector3(-0.875, 1.4, 0.9125), Vector3(0.25, WALL_H, 1.425), card, true, "WallRightFrontCollider", false)
	_add_box(self, Vector3(-0.875, 0.48, 0.9125), Vector3(0.25, lip_h, 1.425), card, false, "WallRightFrontLip", true, 0.0, 1.0, "tex_cardboard", Vector2(2.0, 0.6))
	_add_box(self, Vector3(-3.0, 1.4, 1.625), Vector3(4.5, WALL_H, 0.25), card, true, "WallFrontCollider", false)
	_add_box(self, Vector3(-3.0, 0.48, 1.625), Vector3(4.5, lip_h, 0.25), card, false, "WallFrontLip", true, 0.0, 1.0, "tex_cardboard", Vector2(2.0, 0.6))
	# 四角细立柱（撑住箱盖的“展示盒框架”，不参与碰撞）
	for cn in [Vector2(-4.97, -2.47), Vector2(-1.03, -2.47), Vector2(-4.97, 1.47), Vector2(-1.03, 1.47)]:
		_add_box(self, Vector3(cn.x, 1.46, cn.y), Vector3(0.1, 2.32, 0.1), card.darkened(0.12), false, "BoxPost")
	# 箱盖：盖住 x -5.8 .. -1.6，右边留 0.6 宽的缝（x -1.6 .. -1.0）
	# 半透明（alpha 0.32），让俯视镜头能看见箱内三只（灰盒可读性）
	_add_box(self, Vector3(-3.7, 2.61, -0.5), Vector3(4.2, 0.22, 4.2), lid_col, true, "Lid", true, 0.0, 0.32)

	# 右侧小门（铰链在底边）：一开始关着，金属人踩压力板后向外翻下变成斜坡（绕 Z 轴）
	_hinge = Node3D.new()
	_hinge.name = "GateHinge"
	_hinge.position = Vector3(-0.88, 0.2, -0.5)
	add_child(_hinge)
	# 门板底边在 y=0.56（比箱底 0.30 高 0.26）→ 底下一道「门缝」，只有纸人能趴下钻过去
	_add_box(_hinge, Vector3(0, 1.28, 0), Vector3(0.22, 1.84, 1.4), Color(1, 1, 1), true, "GatePanel", true, 0.0, 1.0, "tex_wood_floor", Vector2(0.5, 1.0))
	_add_box(_hinge, Vector3(0.13, 1.28, 0.45), Vector3(0.08, 0.16, 0.16), Color(0.35, 0.25, 0.14), false, "GateKnob")

	# 箱内补光：俯视镜头下让箱里三只看得清（不然阴影里全糊成一片棕）
	var box_light := OmniLight3D.new()
	box_light.name = "BoxLight"
	box_light.position = Vector3(-3.0, 2.15, 0.2)
	box_light.omni_range = 6.0
	box_light.light_energy = 1.8
	box_light.light_color = Color(1.0, 0.95, 0.85)
	add_child(box_light)

# ---------- 藤梯（初始隐藏） ----------
func _build_vine() -> void:
	_vine_root = Node3D.new()
	_vine_root.name = "Vine"
	_vine_root.position = VINE_POS
	add_child(_vine_root)
	var green := Color(0.36, 0.62, 0.28)
	# 两根立杆
	_add_box(_vine_root, Vector3(0, 1.15, 0.26), Vector3(0.08, 2.3, 0.08), green, false, "VinePoleA")
	_add_box(_vine_root, Vector3(0, 1.15, -0.26), Vector3(0.08, 2.3, 0.08), green, false, "VinePoleB")
	# 横档
	for i in range(7):
		_add_box(_vine_root, Vector3(0, 0.3 + i * 0.33, 0), Vector3(0.55, 0.07, 0.12), green, false, "VineRung%d" % i)
	_vine_root.visible = false

# ---------- 道具：土堆 / 压力板 / 出口地毯 ----------
func _build_props() -> void:
	_add_box(self, Vector3(SOIL_POS.x, 0.33, SOIL_POS.z), Vector3(0.9, 0.06, 0.9), Color(0.35, 0.25, 0.15), false, "Soil")
	_add_box(self, Vector3(PLATE_POS.x, 0.33, PLATE_POS.z), Vector3(0.95, 0.06, 0.95), Color(0.95, 0.78, 0.3), false, "Plate")
	_add_box(self, Vector3(5.0, 0.015, 1.6), Vector3(3.2, 0.03, 2.6), Color(0.95, 0.62, 0.4), false, "ExitRug")
	# 出口标记：一根小旗杆 + 旗面
	_add_box(self, Vector3(5.0, 0.5, 0.35), Vector3(0.06, 1.0, 0.06), Color(0.45, 0.3, 0.2), false, "FlagPole")
	_add_box(self, Vector3(5.22, 0.85, 0.35), Vector3(0.4, 0.26, 0.04), Color(0.95, 0.42, 0.3), false, "Flag")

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
	_quad(self, beam_c, Vector2(1.7, 2.9), Vector3(-6, 0, -12), "tex_beam", true, 0.28, "BeamA")
	_quad(self, beam_c, Vector2(1.7, 2.9), Vector3(-6, 90, -12), "tex_beam", true, 0.28, "BeamB")
	# 地面光斑
	_quad(self, Vector3(-1.25, 0.322, -0.35), Vector2(1.9, 1.9), Vector3(-90, 0, 0), "tex_soft_dot", true, 0.32, "BeamPool")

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
	add_child(dust)

	# 门缝微光（提示这儿的缝能钻）：竖直加色面片，贴在门缝内侧
	_quad(self, Vector3(-1.0, 0.43, -0.5), Vector2(1.25, 0.3), Vector3(0, 90, 0), "tex_soft_dot", true, 0.55, "GapGlow")
	# 男孩的痕迹：地上的蜡笔画（三只小人 + 太阳 + 箭头指着箱子）
	_quad(self, Vector3(1.05, 0.008, -1.55), Vector2(1.35, 1.0), Vector3(-90, 14, 0), "tex_crayon", false, 1.0, "CrayonSheet")
	# 「TOYS」手写标签（箱前唇外侧）+ 打包胶带（箱盖边缘 / 前唇顶面）
	_quad(self, Vector3(-3.75, 0.5, 1.756), Vector2(0.62, 0.36), Vector3(0, 0, -2.5), "tex_label", false, 1.0, "ToysLabel")
	_quad(self, Vector3(-3.1, 0.668, 1.625), Vector2(1.6, 0.2), Vector3(-90, 0, 0), "tex_tape", false, 0.85, "TapeFront")
	_quad(self, Vector3(-3.0, 0.668, -2.625), Vector2(1.2, 0.2), Vector3(-90, 0, 0), "tex_tape", false, 0.85, "TapeBack")
	# 星星贴纸（箱壁外侧 + 门板外侧）
	_quad(self, Vector3(-4.15, 0.52, -2.752), Vector2(0.34, 0.34), Vector3(0, 180, -8), "tex_sticker_star", false, 1.0, "StickerBack1")
	_quad(self, Vector3(-3.05, 0.5, -2.752), Vector2(0.28, 0.28), Vector3(0, 180, 12), "tex_sticker_star", false, 1.0, "StickerBack2")
	_quad(self, Vector3(-2.1, 0.5, 1.752), Vector2(0.3, 0.3), Vector3(0, 0, 6), "tex_sticker_star", false, 1.0, "StickerFront")

	# 小摆件（纯视觉）：箱内积木 / 纸团，屋外小皮球
	_add_box(self, Vector3(-4.25, 0.41, -0.62), Vector3(0.24, 0.24, 0.24), Color(0.82, 0.30, 0.26), false, "ToyBlockRed").rotation_degrees = Vector3(0, 18, 0)
	_add_box(self, Vector3(-3.9, 0.4, -1.15), Vector3(0.24, 0.24, 0.24), Color(0.28, 0.48, 0.78), false, "ToyBlockBlue").rotation_degrees = Vector3(0, -24, 0)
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
	add_child(ball)
	var bball := MeshInstance3D.new()
	bball.name = "Ball"
	var bm := SphereMesh.new()
	bm.radius = 0.17
	bm.height = 0.34
	bball.mesh = bm
	bball.position = Vector3(1.9, 0.17, 2.4)
	bball.material_override = _mat(Color(0.95, 0.55, 0.35), 0.55)
	add_child(bball)

	# 地毯条纹（让出口更像一块毯子）
	_add_box(self, Vector3(5.0, 0.034, 1.05), Vector3(3.0, 0.012, 0.42), Color(0.98, 0.84, 0.66), false, "RugStripe1")
	_add_box(self, Vector3(5.0, 0.034, 2.15), Vector3(3.0, 0.012, 0.42), Color(0.98, 0.84, 0.66), false, "RugStripe2")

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
		var rm := CylinderMesh.new()
		rm.top_radius = radius * 1.75
		rm.bottom_radius = radius * 1.75
		rm.height = 0.04
		ring.mesh = rm
		ring.position = Vector3(0, 0.02, 0)
		ring.material_override = _mat(Color(1.0, 0.82, 0.28), 0.5)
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
		arrow.material_override = _mat(Color(1.0, 0.8, 0.25), 0.4)
		arrow.name = "Arrow"
		arrow.visible = false
		c.add_child(arrow)
		add_child(c)
		chars[k] = c
		c.jumped.connect(_on_char_jumped)
		c.landed.connect(_on_char_landed)
		c.glide_changed.connect(_on_char_glide)

# ---------- HUD ----------
func _make_label(parent: Node, fsize: int, color: Color = Color(0.22, 0.15, 0.08)) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_hud_status = _make_label(layer, 22)
	_hud_status.position = Vector2(24, 14)
	_hud_status.text = ""

	_hud_help = _make_label(layer, 16, Color(0.42, 0.32, 0.2))
	_hud_help.position = Vector2(24, 50)
	_hud_help.text = "WASD 移动 · 空格 跳（纸人长按滑翔）· F 互动 · 1/2/3 切换 · R 重置\n视角：长按 Q/E 旋转 · 左键拖动 转/俯仰 · 右键拖动平移 · 滚轮/双指 缩放 · Z/X 俯仰 · C 镜头模式 · V 复位 · M 静音"

	_hud_hint = _make_label(layer, 30)
	_hud_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_hint.position = Vector2(340, 610)
	_hud_hint.size = Vector2(600, 60)

	_win_layer = CanvasLayer.new()
	_win_layer.visible = false
	add_child(_win_layer)
	var win_bg := ColorRect.new()
	win_bg.color = Color(0.12, 0.08, 0.04, 0.72)
	win_bg.position = Vector2(0, 0)
	win_bg.size = Vector2(1280, 720)
	_win_layer.add_child(win_bg)
	var wl := _make_label(_win_layer, 64, Color(1.0, 0.93, 0.72))
	wl.text = "逃出玩具箱！"
	wl.position = Vector2(0, 255)
	wl.size = Vector2(1280, 100)
	wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var wl2 := _make_label(_win_layer, 26, Color(1.0, 0.93, 0.72))
	wl2.text = "玩具箱通关 · 按 R 重开"
	wl2.position = Vector2(0, 380)
	wl2.size = Vector2(1280, 50)
	wl2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# ---------- 输入 ----------
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		match ke.keycode:
			KEY_1:
				set_active(1)
			KEY_2:
				set_active(2)
			KEY_3:
				set_active(3)
			KEY_F:
				try_interact()
			KEY_R:
				reset_room()
			KEY_M:
				audio.toggle_mute()
				_update_hud()

# ---------- 角色切换 ----------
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
func _process(_delta: float) -> void:
	if not won:
		_check_plate()
		_check_win()
	# 把相机朝向喂给三只角色（WASD 变成「相机相对」的移动方向）；跟随镜头要知道跟谁
	var cy: float = cam_rig.yaw_rad() if cam_rig != null else 0.0
	for key in chars:
		chars[key].cam_yaw = cy
	if cam_rig != null:
		cam_rig.follow = chars.get(active_kind)
	_update_hud()

func _in_box(p: Vector3) -> bool:
	return p.x > BOX_X0 - 0.05 and p.x < BOX_X1 + 0.05 and p.z > BOX_Z0 - 0.05 and p.z < BOX_Z1 + 0.05 and p.y < 2.4

func _check_plate() -> void:
	if plate_pressed:
		return
	var m = chars.get(3)
	if m == null:
		return
	if absf(m.position.x - PLATE_POS.x) < 0.55 and absf(m.position.z - PLATE_POS.z) < 0.55 and m.position.y < 0.9:
		plate_pressed = true
		gate_open = true
		audio.play("plate", 1.0, -2.0)
		get_tree().create_timer(0.22).timeout.connect(_on_gate_thud)
		_tween = create_tween()
		_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_tween.tween_property(_hinge, "rotation:z", deg_to_rad(-95.0), 0.9)

func _check_win() -> void:
	if won or busy:
		return
	for key in chars:
		var c = chars[key]
		if c.position.x < EXIT_MIN.x or c.position.x > EXIT_MAX.x or c.position.z < EXIT_MIN.y or c.position.z > EXIT_MAX.y or c.position.y > 1.5:
			return
	won = true
	audio.set_gliding(false)
	audio.play("win", 1.0, 0.0)
	for key in chars:
		var c = chars[key]
		c.active = false
		c.velocity = Vector3.ZERO
	_win_layer.visible = true

# ---------- 互动 ----------
func try_interact() -> void:
	if won or busy:
		return
	var c = chars[active_kind]
	match active_kind:
		1:
			_try_crawl(c)
		2:
			_try_wood(c)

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
	if not vine_grown:
		if Vector2(c.position.x, c.position.z).distance_to(Vector2(SOIL_POS.x, SOIL_POS.z)) <= 1.35:
			_grow_vine()
		return
	if Vector2(c.position.x, c.position.z).distance_to(Vector2(VINE_POS.x, VINE_POS.z)) <= 1.35:
		_climb_wood(c)

func _grow_vine() -> void:
	vine_grown = true
	audio.play("grow", 1.0, -3.0)
	_vine_root.visible = true
	_vine_root.scale = Vector3(1, 0.01, 1)
	_tween = create_tween()
	_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_tween.tween_property(_vine_root, "scale", Vector3.ONE, 0.7)

func _climb_wood(c) -> void:
	busy = true
	c.frozen = true
	audio.play("climb", 1.0, -3.0)
	_tween = create_tween()
	_tween.tween_property(c, "position", WOOD_CLIMB_TOP, 0.9).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(c, "position", WOOD_OUT_POS, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.finished.connect(_on_action_done.bind(c))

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
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _wiggle != null and _wiggle.is_valid():
		_wiggle.kill()
	busy = false
	won = false
	audio.set_gliding(false)
	audio.play("reset", 1.0, -8.0)
	_win_layer.visible = false
	vine_grown = false
	_vine_root.visible = false
	_vine_root.scale = Vector3.ONE
	plate_pressed = false
	gate_open = false
	if _hinge != null:
		_hinge.rotation = Vector3.ZERO
	for key in chars:
		var c = chars[key]
		c.frozen = false
		c.scripted_pose = false
		c.velocity = Vector3.ZERO
		c.scale = Vector3.ONE
		c.position = CHAR_DEFS[key]["spawn"]
		c.reset_anim()
	cam_rig.reset_view()
	set_active(1, true)
	_update_hud()

# ---------- HUD 刷新 ----------
func _update_hud() -> void:
	if _hud_status == null:
		return
	var nm: String = String(CHAR_DEFS[active_kind]["name"])
	_hud_status.text = "当前：%s      1 纸人 · 2 木人 · 3 金属人" % nm + ("      ·  跟随镜头" if cam_rig != null and cam_rig.mode == CameraRig.MODE_FOLLOW else "") + ("      ·  静音" if audio != null and audio.muted else "")
	var hint := ""
	if not won and not busy:
		var c = chars[active_kind]
		var pxz := Vector2(c.position.x, c.position.z)
		match active_kind:
			1:
				if _in_box(c.position):
					if pxz.distance_to(GAP_ANCHOR) <= 1.5:
						hint = "F：趴下钻缝（从门底下的缝爬出去）"
					else:
						hint = "纸人：右侧小门底下有条门缝，趴下就能钻过去"
				else:
					hint = "纸人出来了！空中长按空格 = 滑翔"
			2:
				if _in_box(c.position):
					if not vine_grown:
						if pxz.distance_to(Vector2(SOIL_POS.x, SOIL_POS.z)) <= 1.35:
							hint = "F：生长（在土里长出藤梯）"
						else:
							hint = "木人：箱底后角有撮土，去那儿"
					else:
						if pxz.distance_to(Vector2(VINE_POS.x, VINE_POS.z)) <= 1.35:
							hint = "F：攀藤出箱"
						else:
							hint = "藤梯长好了，走到右侧藤下"
			3:
				if _in_box(c.position):
					if not plate_pressed:
						if pxz.distance_to(Vector2(PLATE_POS.x, PLATE_POS.z)) <= 1.6:
							hint = "站上压力板（金属人够重）"
						else:
							hint = "金属人：太重爬不了藤——找箱里的压力板"
					else:
						hint = "右侧小门打开了 → 走出箱子"
	_hud_hint.text = hint
