extends SceneTree
## 探查三只 GLB 的包围盒 / 节点 / 材质（不入库的临时探针）

func _collect(n: Node, xf: Transform3D, acc: Array) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			acc.append(xf * mi.get_aabb())
	for c in n.get_children():
		var cxf := xf
		if c is Node3D:
			cxf = xf * (c as Node3D).transform
		_collect(c, cxf, acc)

func _init() -> void:
	for p in ["res://assets/models/ch_paper.glb", "res://assets/models/ch_wood.glb", "res://assets/models/ch_metal.glb"]:
		var ps: PackedScene = load(p)
		if ps == null:
			print(p, " -> LOAD FAIL")
			continue
		var inst := ps.instantiate()
		var acc: Array = []
		_collect(inst, Transform3D.IDENTITY, acc)
		var total := AABB()
		for i in acc.size():
			if i == 0:
				total = acc[i]
			else:
				total = total.merge(acc[i])
		print("=== ", p)
		print("  root: ", inst.get_class(), " name=", inst.name, " children=", inst.get_child_count())
		print("  mesh parts: ", acc.size(), "  aabb pos=", total.position, " size=", total.size)
		for c in inst.get_children():
			print("    child: ", c.get_class(), " ", c.name)
		# 材质信息
		var stack: Array = [inst]
		var seen := 0
		while stack.size() > 0 and seen < 3:
			var cur: Node = stack.pop_back()
			if cur is MeshInstance3D:
				var mi := cur as MeshInstance3D
				var surf := mi.mesh.get_surface_count() if mi.mesh != null else 0
				print("  MI ", cur.name, " surfaces=", surf, " mat=", mi.get_active_material(0))
				seen += 1
			for cc in cur.get_children():
				stack.append(cc)
		inst.free()
	quit()
