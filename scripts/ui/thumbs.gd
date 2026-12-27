extends Node
## Membuat gambar kecil bahan & hidangan dari model 3D aslinya (satu per frame).
const Food := preload("res://scripts/ingredients/food.gd")
var vp: SubViewport; var root: Node3D; var cam: Camera3D
var cache := {}; var queue: Array = []; var cur := ""; var fr := 0

func _ready() -> void:
	vp = SubViewport.new(); vp.size = Vector2i(128, 128); vp.own_world_3d = true; vp.transparent_bg = true; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp)
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.near = .01; cam.far = 5; vp.add_child(cam)
	var e := Environment.new(); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(1, .98, .95); e.ambient_light_energy = .75; var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-50, -35, 0); l.light_energy = 1.1; vp.add_child(l); root = Node3D.new(); vp.add_child(root)

func rect(k: String, sz: int) -> TextureRect:
	## k: "i:id" bahan, "r:id" resep
	var t := TextureRect.new(); t.custom_minimum_size = Vector2(sz, sz); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cache.has(k): t.texture = cache[k]
	else:
		var f := false
		for q in queue: if q[0] == k: q[1].append(t); f = true
		if not f: queue.append([k, [t]])
	return t

func _process(_d: float) -> void:
	if DisplayServer.get_name() == "headless": return
	if cur == "":
		if queue.is_empty(): return
		var q: Array = queue[0]; cur = q[0]; fr = 0
		for c in root.get_children(): root.remove_child(c); c.queue_free()
		var id := cur.substr(2); var sz := .1
		if cur[0] == "i":
			var n: Node3D
			if Db.ing[id].shape in ["powder","noodle","ricebowl"]: n = Node3D.new(); Food.bowl(n, .05); var w := Food.whole(id); w.position.y = .008; n.add_child(w)
			else: n = Food.whole(id)
			root.add_child(n)
		else: root.add_child(dish(Db.recipe(id)))
		var ab := AABB(); var first := true
		for m in root.find_children("*", "MeshInstance3D", true, false):
			var tr := Transform3D.IDENTITY; var p: Node = m
			while p != root: tr = p.transform * tr; p = p.get_parent()
			var b: AABB = tr * m.mesh.get_aabb(); ab = b if first else ab.merge(b); first = false
		sz = maxf(ab.size.x, maxf(ab.size.y, ab.size.z * .9)); var c2 := ab.get_center(); cam.size = sz * 1.12; cam.look_at_from_position(c2 + Vector3(.25, .62, .8), c2); vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		fr += 1
		if fr < 2: return
		var im := vp.get_texture().get_image(); im.generate_mipmaps(); var t := ImageTexture.create_from_image(im); cache[cur] = t
		for r in queue[0][1]: if is_instance_valid(r): r.texture = t
		queue.pop_front(); cur = ""

static func dish(r: Dictionary) -> Node3D:
	var n := Node3D.new(); var soup: bool = r.get("cat", "") == "Sup" or r.get("id", "") == "ramen"
	if soup: Mk.put(n, Mk.lathe([0,0, .058,.0, .09,.022, .112,.052, .118,.069, .114,.066, .086,.026, 0,.011], 40), Mk.mat(Color("f5f3ee"), .16)); Mk.put(n, Mk.cyl(.104, .1, .002, 36), Food.liquid_mat(Color("d99a34")), Vector3(0, .05, 0))
	else: Mk.put(n, Mk.lathe([0,0, .08,0, .125,.017, .1435,.0225, .122,.0195, .09,.0085, 0,.007], 44), Mk.mat(Color("f5f3ee"), .16))
	if r.get("id", "") == "burger": var b := Food.bun(); b.scale = Vector3.ONE * 1.6; n.add_child(b); return n
	var L: Array = []
	for x in r.get("ing", []): if not Db.ing[x[0]].k in ["q","o","l","w"] and not Db.ing[x[0]].id in ["tepung","panko"]: L.append(x)
	L.sort_custom(func(a, b): return a[1] > b[1]); var i := 0
	for x in L.slice(0, 7):
		var f: String = x[2] if x.size() > 2 else ""; var d: Dictionary = Db.ing[x[0]]
		var bt := {"id":x[0],"f":f,"c":1.0,"b":.5 if d.k == "p" else .1,"d":d}; var a := i * 2.4
		var p := Food.pile(x[0], f, x[1], .085 if i == 0 else .036, bt); p.position = Vector3(cos(a) * .05, .012 + i * .004, sin(a) * .05) if i > 0 else Vector3(0, .008, 0)
		if i > 0: p.position.y += .022 if L[0][1] > 150 else .006
		if soup: p.position.y += .038
		n.add_child(p); i += 1
	return n
