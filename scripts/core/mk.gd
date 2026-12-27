extends Node
## Pabrik mesh & material (Technical Art). Semua ukuran dalam meter.
var _tex := {}
var _mat := {}
var _model := {}
var _icon := {}
var _mesh := {}
var food_shader: Shader

func _ready() -> void:
	food_shader = load("res://shaders/food.gdshader")

func bytes(p: String) -> PackedByteArray: return FileAccess.get_file_as_bytes("res://assets/" + p)

func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		var im := Image.new()
		im.load_jpg_from_buffer(bytes(n + ".jpg"))
		if G.quality() == 0: im.resize(512, 512, Image.INTERPOLATE_BILINEAR)
		im.generate_mipmaps()
		_tex[n] = ImageTexture.create_from_image(im)
	return _tex[n]

func icon(n: String, sz := 48) -> Texture2D:
	var k := n + str(sz)
	if not _icon.has(k):
		var svg := FileAccess.get_file_as_string("res://assets/icons/" + n + ".svg").replace("currentColor", "#ffffff")
		if n == "star": svg = svg.replace("fill=\"none\"", "fill=\"#ffffff\"")
		var im := Image.new()
		im.load_svg_from_string(svg, sz / 24.0)
		_icon[k] = ImageTexture.create_from_image(im)
	return _icon[k]

func mat(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var k := "%s%.2f%.2f" % [c.to_html(), rough, metal]
	if not _mat.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c; m.roughness = rough; m.metallic = metal
		if c.a < 0.99: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat[k] = m
	return _mat[k]

func tmat(n: String, scale := 1.0, rough := 0.5, tint := Color.WHITE, nor := "", world := true) -> StandardMaterial3D:
	var k := "%s%.2f%.2f%s%s" % [n, scale, rough, tint.to_html(), world]
	if not _mat.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex(n); m.albedo_color = tint; m.roughness = rough
		m.uv1_triplanar = true; m.uv1_world_triplanar = world; m.uv1_triplanar_sharpness = 8.0
		m.uv1_scale = Vector3.ONE * scale
		if nor != "": m.normal_enabled = true; m.normal_texture = tex(nor); m.normal_scale = 0.7
		_mat[k] = m
	return _mat[k]

func steel(r := 0.28) -> StandardMaterial3D: return mat(Color(0.78, 0.79, 0.8), r, 0.95)

func glass(c := Color(0.85, 0.93, 0.95, 0.16)) -> StandardMaterial3D:
	var k := "glass" + c.to_html()
	if not _mat.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c; m.roughness = 0.04; m.metallic = 0.0; m.metallic_specular = 0.9
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.rim_enabled = true; m.rim = 0.6; m.rim_tint = 0.2
		_mat[k] = m
	return _mat[k]

func emit(c: Color, e := 2.0) -> StandardMaterial3D:
	var k := "em%s%.1f" % [c.to_html(), e]
	if not _mat.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
		_mat[k] = m
	return _mat[k]

func food(c: Color, bump := 40.0, wet := 0.35, vari := 0.22, c2 := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var k := "f%s%.1f%.2f%.2f%s" % [c.to_html(), bump, wet, vari, c2.to_html()]
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		m.shader = food_shader
		m.set_shader_parameter("tint", c); m.set_shader_parameter("freq", bump)
		m.set_shader_parameter("wet", wet); m.set_shader_parameter("vari", vari)
		m.set_shader_parameter("tint2", c2)
		_mat[k] = m
	return _mat[k]

func put(par: Node, mesh: Mesh, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh; n.material_override = m; n.position = pos; n.rotation_degrees = rot
	if not shadow: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(n)
	return n

func model(n: String) -> Node3D:
	if not _model.has(n):
		var d := GLTFDocument.new(); var s := GLTFState.new()
		d.append_from_buffer(bytes(n + ".glb"), "", s)
		_model[n] = d.generate_scene(s)
	return _model[n].duplicate()

func grid_mesh(P: Array, closed_u := true) -> ArrayMesh:
	## P: baris-baris titik (Array of PackedVector3Array) -> permukaan halus
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := P.size(); var w: int = P[0].size()
	for y in h:
		for x in w:
			st.set_uv(Vector2(float(x) / (w - 1), float(y) / (h - 1)))
			st.set_smooth_group(0)
			st.add_vertex(P[y][x])
	for y in h - 1:
		for x in w - 1:
			var a := y * w + x; var b := a + 1; var c := a + w; var d := c + 1
			for i in [a, c, b, b, c, d]: st.add_index(i)
	st.generate_normals()
	var arr := st.commit_to_arrays()
	if closed_u:
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for y in h:
			var n2 := (nr[y * w] + nr[y * w + w - 1]).normalized()
			nr[y * w] = n2; nr[y * w + w - 1] = n2
		arr[Mesh.ARRAY_NORMAL] = nr
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am

func lathe(prof: Array, seg := 32, lobes := 0, amp := 0.0) -> ArrayMesh:
	## prof: [r,y, r,y, ...] dari bawah ke atas (luar)
	var P: Array = []
	for i in range(0, prof.size(), 2):
		var row := PackedVector3Array()
		for s in seg + 1:
			var a := TAU * s / seg
			var r: float = prof[i] * (1.0 + amp * cos(a * lobes))
			row.append(Vector3(cos(a) * r, prof[i + 1], sin(a) * r))
		P.append(row)
	return grid_mesh(P)

func loft(rings: Array, seg := 20) -> ArrayMesh:
	## rings: [pos:Vector3, rx, rz] penampang elips, tegak lurus arah jalur
	var P: Array = []; var n := rings.size()
	for i in n:
		var d: Vector3 = (rings[mini(i + 1, n - 1)][0] - rings[maxi(i - 1, 0)][0]).normalized()
		var ref := Vector3(0, 0, 1) if absf(d.z) < 0.9 else Vector3(0, 1, 0)
		var sx := ref.cross(d).normalized(); var sz := d.cross(sx)
		var row := PackedVector3Array()
		for s in seg + 1:
			var a := -TAU * s / seg
			row.append(rings[i][0] + sx * cos(a) * rings[i][1] + sz * -sin(a) * rings[i][2])
		P.append(row)
	return grid_mesh(P)

func blob(rx: float, ry: float, rz: float, noise := 0.12, sd := 1, seg := 20, sq := 1.0) -> ArrayMesh:
	var P: Array = []
	for y in seg / 2 + 1:
		var row := PackedVector3Array(); var v := PI * y / (seg / 2) - PI / 2
		for x in seg + 1:
			var a := TAU * (x % seg) / seg
			var d := Vector3(cos(v) * cos(a), sin(v), cos(v) * sin(a))
			var k := 1.0 + noise * (sin(d.x * 3.1 + sd) * cos(d.z * 2.7 + sd * 1.7) + 0.5 * sin(d.y * 5.0 + d.x * 4.0 + sd * 2.3))
			var q := Vector3(signf(d.x) * pow(absf(d.x), sq), signf(d.y) * pow(absf(d.y), sq), signf(d.z) * pow(absf(d.z), sq))
			row.append(Vector3(q.x * rx, q.y * ry, q.z * rz) * k)
		P.append(row)
	return grid_mesh(P)

func rbox(s: Vector3, r := 0.006) -> ArrayMesh:
	var k := "rb%.4f,%.4f,%.4f,%.4f" % [s.x, s.y, s.z, r]
	if _mesh.has(k): return _mesh[k]
	r = minf(r, minf(s.x, minf(s.y, s.z)) * 0.49)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hs := s / 2; var base := 0
	for f in 6:
		var ax := f / 2; var sg := 1.0 if f % 2 == 0 else -1.0
		var u := (ax + 1) % 3; var v := (ax + 2) % 3
		var gu := [-hs[u], -hs[u] + r * 0.4, -hs[u] + r, hs[u] - r, hs[u] - r * 0.4, hs[u]]
		var gv := [-hs[v], -hs[v] + r * 0.4, -hs[v] + r, hs[v] - r, hs[v] - r * 0.4, hs[v]]
		for i in 6:
			for j in 6:
				var p := Vector3.ZERO; p[ax] = hs[ax] * sg; p[u] = gu[i]; p[v] = gv[j]
				var c := p.clamp(-hs + Vector3.ONE * r, hs - Vector3.ONE * r)
				var n := (p - c).normalized()
				st.set_normal(n); st.set_uv(Vector2(i / 5.0, j / 5.0)); st.add_vertex(c + n * r)
		for i in 5:
			for j in 5:
				var a := base + i * 6 + j; var b := a + 6
				var q := [a, a + 1, b, b, a + 1, b + 1] if sg > 0 else [a, b, a + 1, a + 1, b, b + 1]
				for x in q: st.add_index(x)
		base += 36
	_mesh[k] = st.commit()
	return _mesh[k]

func box(par: Node, s: Vector3, m: Material, pos: Vector3, r := 0.004, rot := Vector3.ZERO) -> MeshInstance3D:
	return put(par, rbox(s, r), m, pos, rot)

func cyl(r1: float, r2: float, h: float, seg := 20) -> Mesh:
	var k := "cy%.4f,%.4f,%.4f,%d" % [r1, r2, h, seg]
	if not _mesh.has(k):
		var c := CylinderMesh.new(); c.top_radius = r1; c.bottom_radius = r2; c.height = h; c.radial_segments = seg; c.rings = 1
		_mesh[k] = c
	return _mesh[k]

func soft() -> Texture2D:
	if not _tex.has("soft"):
		var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.02)
		var gr := Gradient.new(); gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)]); gr.offsets = PackedFloat32Array([0, 0.4, 1])
		g.gradient = gr; g.width = 64; g.height = 64
		_tex["soft"] = g
	return _tex["soft"]

func leaf(l: float, w: float, bend := 0.3, wave := 0.0) -> ArrayMesh:
	var k := "lf%.3f,%.3f,%.2f,%.2f" % [l, w, bend, wave]
	if _mesh.has(k): return _mesh[k]
	var P: Array = []
	for i in 9:
		var t := i / 8.0; var row := PackedVector3Array()
		var hw := w * 0.5 * pow(sin(PI * clampf(t * 0.94 + 0.03, 0, 1)), 0.75)
		for j in 5:
			var s := j / 2.0 - 1.0
			row.append(Vector3(s * hw, bend * l * t * t * -1.0 + absf(s) * hw * 0.35 + wave * w * sin(t * 14.0 + s * 2.0) * absf(s), t * l))
		P.append(row)
	_mesh[k] = grid_mesh(P, false)
	return _mesh[k]

func bake(root: Node3D, shadow := true) -> Node3D:
	## Gabungkan pohon mesh statis per material supaya draw call sedikit (penting untuk browser).
	var by := {}; var keep: Array = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var tr := Transform3D.IDENTITY; var p: Node = n
		while p != root and p is Node3D: tr = p.transform * tr; p = p.get_parent()
		for i in n.mesh.get_surface_count():
			var m = n.material_override if n.material_override else n.get_active_material(i)
			if not by.has(m): by[m] = SurfaceTool.new(); by[m].begin(Mesh.PRIMITIVE_TRIANGLES)
			if n.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR] != null: pass
			by[m].append_from(n.mesh, i, tr)
	for n in root.find_children("*", "MultiMeshInstance3D", true, false): keep.append(n)
	var out := Node3D.new(); out.transform = root.transform
	for m in by:
		var mi := MeshInstance3D.new(); mi.mesh = by[m].commit(); mi.material_override = m
		var tr_mat: bool = m is BaseMaterial3D and m.transparency != 0
		if not shadow or tr_mat: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(mi)
	for k in keep:
		var tr2 := Transform3D.IDENTITY; var q: Node = k
		while q != root: tr2 = q.transform * tr2; q = q.get_parent()
		k.get_parent().remove_child(k); out.add_child(k); k.transform = tr2
	root.free()
	return out

func clip(n: Node3D, x: float, sgn := 1.0, flesh := Color(.9, .85, .7)) -> void:
	## potong tampilan bahan pada bidang x (dunia); dipanggil lagi untuk menggeser bidang
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		var sm = m.get_meta("clip") if m.has_meta("clip") else null
		if sm == null:
			var o = m.material_override if m.material_override else (m.get_active_material(0) if m is MeshInstance3D else null)
			if o is ShaderMaterial: sm = o.duplicate()
			else:
				sm = ShaderMaterial.new(); sm.shader = food_shader; sm.set_shader_parameter("vari", .04); sm.set_shader_parameter("tint", Color.WHITE)
				if o is BaseMaterial3D: sm.set_shader_parameter("tint", o.albedo_color); if o.albedo_texture: sm.set_shader_parameter("tex", o.albedo_texture); sm.set_shader_parameter("use_tex", 1.0)
			sm.set_shader_parameter("clip_on", 1.0); sm.set_shader_parameter("flesh", flesh); m.material_override = sm; m.set_meta("clip", sm)
		sm.set_shader_parameter("clip_x", x); sm.set_shader_parameter("clip_sgn", sgn)
