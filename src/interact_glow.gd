extends RefCounted
## 可互动物体的「轮廓高亮」：给一个节点（它下面所有看得见的实体网格）挂一层
## 沿法线外扩的背面外壳（grow + cull_front），从外面看就是一圈发光的轮廓。
## 由 main 统一驱动：靠近时 apply，离开/换目标时 clear。
##   var mat := InteractGlow.make_mat(0.05)      # grow：外壳外扩多少（大物件给大一点）
##   InteractGlow.apply(node, mat, out_list)     # out_list 记住挂过哪些网格，方便 clear

const SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 glow_color : source_color = vec4(1.0, 0.84, 0.34, 1.0);
uniform float grow = 0.05;
uniform float power = 1.0;

void vertex() {
	VERTEX += NORMAL * grow * (0.72 + 0.28 * power);
}

void fragment() {
	ALBEDO = glow_color.rgb * (0.86 + 0.50 * power);
}
"""

static var _shader: Shader = null

static func _sh() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	return _shader

static func make_mat(grow: float, col: Color = Color(1.0, 0.84, 0.34)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _sh()
	m.set_shader_parameter("grow", grow)
	m.set_shader_parameter("glow_color", col)
	m.set_shader_parameter("power", 1.0)
	return m

static func apply(root: Node, mat: Material, out: Array) -> void:
	if root == null or not is_instance_valid(root):
		return
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if mi.visible and not _skip(mi):
			mi.material_overlay = mat
			out.append(mi)
	for ch in root.get_children():
		if ch is Node3D or ch is MeshInstance3D:
			apply(ch, mat, out)

## 半透明网格（玻璃、发光面片、水）不描边——描了会糊成一片
static func _skip(mi: MeshInstance3D) -> bool:
	var m: Material = mi.material_override
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return true
	return false

static func clear(out: Array) -> void:
	for mi in out:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_overlay = null
	out.clear()
