extends Node3D
## Membangun dapur rumah modern atau dapur restoran profesional beserta titik interaksinya.
const Food := preload("res://scripts/ingredients/food.gd")
const TOP := 0.92
const BOARD := Vector3(-0.64, 0.945, -0.62)
const PAN := Vector3(0.1, 0.965, -0.60)
const POT := Vector3(0.54, 0.965, -0.74)
const PLATE := Vector3(1.12, 0.925, -0.60)
const SINK := Vector3(-1.78, 0.9, -0.68)
const OVEN := Vector3(0.32, 0.5, -0.36)
var pro := false
var spots: Array = []           # {t, id, p, r, n}
var bowls: Array = []
var fridge_door: Node3D
var oven_door: Node3D
var flames := {}
var knobs := {}
var water_jet: Node3D
var oven_glow: MeshInstance3D
var env: Environment
var wood: Material; var wood_d: Material; var top: Material; var metal: Material

func build(style: String) -> void:
	pro = style == "pro"
	wood = Mk.tmat("Wood050_C", 1.1, .5, Color(.74, .60, .48)); wood_d = Mk.tmat("Wood044_C", 1.0, .55, Color(.62, .5, .42))
	top = Mk.steel(.3) if pro else Mk.tmat("Marble001_C", 1.0, .2, Color(.80, .78, .75)); metal = Mk.steel(.25)
	var st := Node3D.new()
	_room(st); _counter(st); _shelves(st)
	add_child(Mk.bake(st))
	_stove(); _fridge(); _sink(); _items(); _decor(); _light()

func _room(r: Node3D) -> void:
	var wall: Material = Mk.tmat("Tiles025_C", 1.4, .22, Color(.93, .94, .95), "Tiles025_N") if pro else Mk.mat(Color("c9bfb0"), .85)
	var q := QuadMesh.new(); q.size = Vector2(6.4, 6.4)
	Mk.put(r, q, Mk.tmat("Tiles025_C", .9, .35, Color(.62, .63, .65)) if pro else Mk.tmat("WoodFloor005_C", .7, .42, Color(1.5, 1.35, 1.2)), Vector3(0, 0, 1.4), Vector3(-90, 0, 0))
	Mk.put(r, q, Mk.mat(Color("ece6dc"), .9), Vector3(0, 2.75, 1.4), Vector3(90, 0, 0))
	# dinding belakang dengan bukaan jendela di kiri (x -2.55..-1.35, y 1.2..2.3)
	var z := -1.12
	Mk.box(r, Vector3(4.2, 2.75, .06), wall, Vector3(.75, 1.375, z - .03), .001)
	Mk.box(r, Vector3(1.4, 1.2, .06), wall, Vector3(-2.05, .6, z - .03), .001); Mk.box(r, Vector3(1.4, .45, .06), wall, Vector3(-2.05, 2.525, z - .03), .001); Mk.box(r, Vector3(.35, 2.75, .06), wall, Vector3(-2.75, 1.375, z - .03), .001)
	Mk.box(r, Vector3(.06, 2.75, 6), wall, Vector3(2.95, 1.375, 1.5), .001); Mk.box(r, Vector3(6.2, 2.75, .06), wall, Vector3(0, 1.375, 4.3), .001)
	# dinding kiri: jendela besar
	Mk.box(r, Vector3(.06, .7, 5.6), wall, Vector3(-2.95, .35, 1.6), .001); Mk.box(r, Vector3(.06, .35, 5.6), wall, Vector3(-2.95, 2.58, 1.6), .001); Mk.box(r, Vector3(.06, 2.75, .5), wall, Vector3(-2.95, 1.375, -.9), .001); Mk.box(r, Vector3(.06, 2.75, 1.5), wall, Vector3(-2.95, 1.375, 3.6), .001)
	var fr := Mk.mat(Color("1f2226"), .4)
	for i in 5: Mk.box(r, Vector3(.05, 1.75, .04), fr, Vector3(-2.93, 1.55, -.62 + i * .87), .002)
	for y in [.72, 1.65, 2.4]: Mk.box(r, Vector3(.05, .04, 3.5), fr, Vector3(-2.93, y, 1.12), .002)
	for x in [-2.6, -2.05, -1.38]: Mk.box(r, Vector3(.035, 1.12, .05), fr, Vector3(x, 1.75, z), .002)
	for y in [1.2, 1.9, 2.3]: Mk.box(r, Vector3(1.25, .035, .05), fr, Vector3(-1.99, y, z), .002)
	var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/garden.gdshader")
	var g1 := QuadMesh.new(); g1.size = Vector2(2.6, 2.2); Mk.put(self, g1, gm, Vector3(-2.1, 1.7, z - .7), Vector3.ZERO, false)
	var g2 := QuadMesh.new(); g2.size = Vector2(6.5, 3.4); Mk.put(self, g2, gm, Vector3(-3.8, 1.5, 1.2), Vector3(0, 90, 0), false)
	# meja di belakang pemain
	if not pro:
		Mk.box(r, Vector3(1.9, .04, .85), wood, Vector3(.4, .74, 3.1), .01)
		for x in [-.45, 1.25]: for zz in [2.8, 3.4]: Mk.box(r, Vector3(.05, .73, .05), wood_d, Vector3(x, .36, zz))
	else:
		Mk.box(r, Vector3(2.2, .04, .75), Mk.steel(.35), Vector3(.4, .9, 3.0), .005); Mk.box(r, Vector3(2.2, .03, .7), Mk.steel(.4), Vector3(.4, .3, 3.0), .005)
		for x in [-.62, 1.42]: for zz in [2.7, 3.3]: Mk.put(r, Mk.cyl(.02, .02, .9), Mk.steel(.3), Vector3(x, .45, zz))

func _counter(r: Node3D) -> void:
	# permukaan meja: bagian kiri terpotong bak cuci
	var zc := -.735; var d := .77
	Mk.box(r, Vector3(3.0, .04, d), top, Vector3(0.0, TOP - .02, zc), .005)
	Mk.box(r, Vector3(.42, .04, d), top, Vector3(-2.31, TOP - .02, zc), .005); Mk.box(r, Vector3(.62, .04, .13), top, Vector3(-1.8, TOP - .02, -.41), .004); Mk.box(r, Vector3(.62, .04, .22), top, Vector3(-1.8, TOP - .02, -1.0), .004)
	var cab: Material = Mk.steel(.38) if pro else wood
	Mk.box(r, Vector3(4.0, .1, .62), Mk.mat(Color("222326"), .7), Vector3(-.5, .05, -.78), .002)
	var x := -2.5
	while x < 1.45:
		var w := .5
		if x > -.15 and x < .7:
			x += w; continue
		var sk := x < -1.4 and x > -2.4
		Mk.box(r, Vector3(w - .006, .76 if not sk else .52, .6 if not sk else .55), cab, Vector3(x + w / 2, .49 if not sk else .37, -.745), .004)
		Mk.box(r, Vector3(w - .012, .16, .02), cab, Vector3(x + w / 2, .775, -.44), .004); Mk.box(r, Vector3(w - .012, .56, .02), cab, Vector3(x + w / 2, .405, -.44), .004)
		var h := Mk.mat(Color("2a2a2c"), .35, .7) if not pro else Mk.steel(.2)
		Mk.box(r, Vector3(.2, .012, .018), h, Vector3(x + w / 2, .775, -.42), .004); Mk.box(r, Vector3(.2, .012, .018), h, Vector3(x + w / 2, .65, -.42), .004)
		x += w
	Mk.box(r, Vector3(.1, .78, .6), cab, Vector3(-.2, .49, -.745), .002); Mk.box(r, Vector3(.14, .78, .6), cab, Vector3(.82, .49, -.745), .002)
	# backsplash
	if not pro: Mk.box(r, Vector3(2.85, .38, .012), Mk.tmat("Marble001_C", 1.0, .2, Color(.93, .91, .88)), Vector3(.08, 1.11, -1.11), .002)

func _shelves(r: Node3D) -> void:
	var m: Material = Mk.steel(.35) if pro else wood; var back: Material = Mk.steel(.45) if pro else wood_d
	for bay in [[-1.27, -.02], [.02, 1.45]]:
		var w: float = bay[1] - bay[0]; var cx: float = (bay[0] + bay[1]) / 2
		Mk.box(r, Vector3(w, 1.12, .015), back, Vector3(cx, 1.86, -1.105), .002)
		for y in [1.32, 1.655, 1.99, 2.4]: Mk.box(r, Vector3(w, .028, .27), m, Vector3(cx, y - .014, -.97), .003)
		for x in bay: Mk.box(r, Vector3(.028, 1.1, .27), m, Vector3(x, 1.86, -.97), .003)
		if not pro: for y in [1.62, 1.955, 2.36]: Mk.box(r, Vector3(w - .06, .008, .012), Mk.emit(Color(1.0, .78, .48), 2.4), Vector3(cx, y, -1.07), .002)

func _stove() -> void:
	var r := Node3D.new(); var x := .32
	Mk.box(r, Vector3(.82, .018, .58), Mk.mat(Color("0d0e10"), .07, .1) if not pro else Mk.steel(.3), Vector3(x, TOP + .008, -.68), .006)
	var iron := Mk.mat(Color("17181a"), .6, .4)
	for b in [["pan", PAN, .15], ["pot", POT, .12]]:
		var p: Vector3 = b[1]; p.y = TOP + .018
		Mk.put(r, Mk.lathe([.03, 0, .046, 0, .05, .008, .046, .014, .02, .016, 0, .016], 28), Mk.steel(.4), p)
		Mk.put(r, Mk.cyl(.032, .034, .006, 24), iron, p + Vector3(0, .018, 0))
		for i in 4:
			var a := i * PI / 2 + PI / 4; var q := Vector3(cos(a), 0, sin(a))
			Mk.box(r, Vector3(.085, .009, .011), iron, p + q * .092 + Vector3(0, .027, 0), .003, Vector3(0, -rad_to_deg(a), 0)); Mk.box(r, Vector3(.011, .028, .011), iron, p + q * .13 + Vector3(0, .014, 0), .003, Vector3(0, -rad_to_deg(a), 0))
		var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/flame.gdshader"); fm.set_shader_parameter("power", 0.0)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Mk.lathe([.0055, 0, .0065, .008, .004, .02, .0004, .034], 8); mm.instance_count = 26
		for i in 26:
			var a2 := TAU * i / 26; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a2) * Basis(Vector3(0, 0, 1), -.75), Vector3(cos(a2) * .048, .008, sin(a2) * .048)))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = fm; mi.position = p; mi.cast_shadow = 0; add_child(mi); flames[b[0]] = fm
	# muka kompor + oven
	Mk.box(r, Vector3(.82, .1, .03), Mk.steel(.3), Vector3(x, .845, -.365), .004)
	Mk.box(r, Vector3(.8, .78, .02), Mk.mat(Color("101113"), .8), Vector3(x, .4, -.98), .002)
	for sx in [-.4, .4]: Mk.box(r, Vector3(.02, .74, .6), Mk.steel(.4), Vector3(x + sx, .42, -.68), .002)
	for y in [.13, .73]: Mk.box(r, Vector3(.8, .02, .6), Mk.steel(.4), Vector3(x, y, -.68), .002)
	Mk.box(r, Vector3(.74, .008, .5), Mk.steel(.35), Vector3(x, .4, -.68), .002)
	add_child(Mk.bake(r))
	for k in [["pan", .12], ["pot", .52], ["oven", .32]]:
		var kn := Node3D.new(); kn.position = Vector3(k[1], .845, -.345); kn.rotation_degrees.x = 90; add_child(kn)
		Mk.put(kn, Mk.cyl(.02, .023, .024, 28), Mk.steel(.22)); Mk.box(kn, Vector3(.006, .012, .034), Mk.mat(Color("1c1c1e"), .4), Vector3(0, .014, 0), .002)
		knobs[k[0]] = kn
	oven_glow = Mk.box(self, Vector3(.7, .01, .01), Mk.emit(Color(1, .35, .08), 3.0), Vector3(x, .7, -.93)); oven_glow.visible = false
	oven_door = Node3D.new(); oven_door.position = Vector3(x, .15, -.37); add_child(oven_door)
	Mk.box(oven_door, Vector3(.8, .1, .03), Mk.steel(.3), Vector3(0, .05, 0), .004); Mk.box(oven_door, Vector3(.8, .12, .03), Mk.steel(.3), Vector3(0, .54, 0), .004)
	for sx in [-.36, .36]: Mk.box(oven_door, Vector3(.08, .4, .03), Mk.steel(.3), Vector3(sx, .29, 0), .004)
	Mk.box(oven_door, Vector3(.66, .4, .012), Mk.glass(Color(.05, .05, .06, .62)), Vector3(0, .29, 0), .002)
	Mk.put(oven_door, Mk.cyl(.009, .009, .66, 12), Mk.steel(.15), Vector3(0, .56, .045), Vector3(0, 0, 90))
	spots.append({"t":"pan","p":PAN + Vector3(0, .03, 0),"r":.17}); spots.append({"t":"pot","p":POT + Vector3(0, .06, 0),"r":.13}); spots.append({"t":"oven","p":Vector3(x, .5, -.36),"r":.3})

func _fridge() -> void:
	var r := Node3D.new(); var cx := 1.98; var m := Mk.steel(.3)
	Mk.box(r, Vector3(.84, 2.1, .03), Mk.mat(Color("e4e8ea"), .5), Vector3(cx, 1.05, -1.08), .002)
	for sx in [-.42, .42]: Mk.box(r, Vector3(.03, 2.1, .7), m, Vector3(cx + sx, 1.05, -.75), .004)
	for y in [.06, 2.08]: Mk.box(r, Vector3(.84, .12, .7), m, Vector3(cx, y, -.75), .004)
	for y in [.5, .88, 1.26, 1.64]: Mk.box(r, Vector3(.8, .008, .58), Mk.glass(Color(.8, .92, .96, .35)), Vector3(cx, y, -.78), .002); Mk.box(r, Vector3(.8, .014, .01), Mk.steel(.3), Vector3(cx, y, -.49), .002)
	for y in [.86, 1.24, 1.62, 2.0]: Mk.box(r, Vector3(.76, .01, .02), Mk.emit(Color(.86, .94, 1.0), 2.2), Vector3(cx, y, -1.04), .002)
	Mk.box(r, Vector3(.84, .62, .7), Mk.steel(.36), Vector3(cx, 2.45, -.75), .004)
	add_child(Mk.bake(r))
	fridge_door = Node3D.new(); fridge_door.position = Vector3(cx + .42, 1.05, -.39); add_child(fridge_door)
	for y in [-1.0, 1.0]: Mk.box(fridge_door, Vector3(.86, .07, .035), m, Vector3(-.42, y, 0), .004)
	for x in [-.83, -.01]: Mk.box(fridge_door, Vector3(.05, 2.06, .035), m, Vector3(x, 0, 0), .004)
	Mk.box(fridge_door, Vector3(.8, 1.96, .01), Mk.glass(Color(.8, .92, .96, .1)), Vector3(-.42, 0, 0), .002); Mk.put(fridge_door, Mk.cyl(.011, .011, .7, 12), Mk.steel(.15), Vector3(-.82, .05, .05))
	var l := OmniLight3D.new(); l.position = Vector3(cx, 1.5, -.6); l.light_color = Color(.88, .95, 1); l.light_energy = .5; l.omni_range = 1.1; add_child(l)

func _sink() -> void:
	var r := Node3D.new(); var c := Vector3(-1.8, .8, -.69); var m := Mk.steel(.32)
	Mk.box(r, Vector3(.62, .01, .43), m, c + Vector3(0, -.08, 0), .002)
	for s in [-1, 1]: Mk.box(r, Vector3(.01, .2, .43), m, c + Vector3(s * .305, .015, 0), .002); Mk.box(r, Vector3(.62, .2, .01), m, c + Vector3(0, .015, s * .21), .002)
	Mk.put(r, Mk.cyl(.03, .03, .004), Mk.mat(Color("333538"), .4, .6), c + Vector3(0, -.073, 0))
	var bl := Mk.mat(Color("1d1e21"), .3, .7) if not pro else Mk.steel(.15); var q: Array = []
	for i in 14:
		var t := i / 13.0; var a := t * PI; q.append([Vector3(0, .24 + sin(a) * .1 if i > 0 else 0.0, -.1 + (1 - cos(a)) * .085), .012, .012])
	q.append([Vector3(0, .2, .07), .012, .012]); Mk.put(r, Mk.loft(q, 14), bl, Vector3(-1.8, TOP, -.88)); Mk.put(r, Mk.cyl(.022, .024, .05), bl, Vector3(-1.8, TOP + .025, -.98)); Mk.put(r, Mk.cyl(.006, .006, .08), bl, Vector3(-1.75, TOP + .06, -.98), Vector3(0, 0, 60))
	add_child(Mk.bake(r))
	water_jet = Mk.put(self, Mk.cyl(.008, .006, .38, 10), Mk.glass(Color(.8, .92, 1, .45)), Vector3(-1.8, TOP + .02, -.81)); water_jet.visible = false
	spots.append({"t":"sink","p":Vector3(-1.8, .9, -.75),"r":.3})

func _label(p: Vector3, t: String, sz := 26, dark := true) -> void:
	var l := Label3D.new(); l.text = t; l.font_size = sz * 2; l.pixel_size = .00028; l.position = p; l.modulate = Color("fbf6ea") if dark else Color("243447")
	l.outline_size = 10; l.outline_modulate = Color(.08, .08, .09, .9) if dark else Color(1, 1, 1, .8); l.double_sided = false; l.width = 420; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.line_spacing = -8; add_child(l)

func _items() -> void:
	var L := {"j":[],"d":[],"b":[],"c":[],"f":[]}
	for id in Db.ing: L[Db.ing[id].st].append(id)
	var st := Node3D.new(); add_child(st)
	# toples bumbu, baris bawah rak kiri
	var jar := Mk.lathe([0, 0, .038, 0, .041, .004, .041, .085, .036, .1, .034, .104], 24); var lid := Mk.lathe([.036, 0, .037, .001, .037, .02, .034, .023, 0, .023], 24)
	var n: int = L.j.size(); var bk := Node3D.new()
	for i in n:
		var id: String = L.j[i]; var p := Vector3(-1.2 + i * 1.12 / (n - 1), 1.32, -.9)
		Mk.put(bk, Mk.lathe([0, .003, .037, .003, .0385, .008, .0385, .072, .02, .076, 0, .077], 20), Mk.food(Db.ing[id].c1, 150, .1, .3), p)
		Mk.put(bk, jar, Mk.glass(), p); Mk.put(bk, lid, Mk.mat(Color("c79a5b"), .55) if not pro else Mk.steel(.3), p + Vector3(0, .102, 0))
		Mk.box(bk, Vector3(.066, .026, .004), Mk.mat(Color("23262b"), .6), p + Vector3(0, .045, .041), .001); _label(p + Vector3(0, .045, .0445), Db.ing[id].n.replace(" bubuk", "").replace("Biji ", ""), 21)
		spots.append({"t":"ing","id":id,"p":p + Vector3(0, .06, 0),"r":.055})
	# botol, baris tengah
	n = L.b.size()
	for i in n:
		var id2: String = L.b[i]; var p2 := Vector3(-1.2 + i * 1.12 / (n - 1), 1.655, -.93); var w := Food.whole(id2, false, 1); w.position = p2; w.scale = Vector3(1, .98, 1); bk.add_child(w)
		_label(p2 + (Vector3(0, -.014, .075) if Food.Lib.has(id2) else Vector3(0, .058, .035)), Db.ing[id2].n.replace("Minyak goreng", "Minyak").replace(" bersih", ""), 20, id2 in ["santan"])
		spots.append({"t":"ing","id":id2,"p":p2 + Vector3(0, .1, 0),"r":.055})
	# kaleng kering, baris atas
	n = L.d.size()
	for i in n:
		var id3: String = L.d[i]; var p3 := Vector3(-1.13 + i * .97 / (n - 1), 1.99, -.95)
		if id3 == "roti":
			var b := Food.bun(); b.position = p3; bk.add_child(b)
		else:
			var js := minf(1.0, (.97 / (n - 1)) / .128); var jg := Node3D.new(); jg.position = p3; jg.scale = Vector3(js, 1, js); bk.add_child(jg); var bk0 := bk; var p30 := p3; bk = jg; p3 = Vector3.ZERO
			Mk.put(bk, Mk.lathe([0, 0, .058, 0, .061, .005, .061, .2, .058, .206], 26), Mk.glass(), p3); Mk.put(bk, Mk.cyl(.062, .062, .024, 26), Mk.mat(Color("c79a5b"), .55), p3 + Vector3(0, .216, 0))
			if Db.ing[id3].shape == "powder": Mk.put(bk, Mk.cyl(.056, .056, .15, 22), Mk.food(Db.ing[id3].c1, 170, .15, .16), p3 + Vector3(0, .08, 0))
			else:
				for j in 40: Mk.put(bk, Mk.cyl(.0016, .0016, .17, 5), Mk.food(Db.ing[id3].c1, 30, .3, .05), p3 + Vector3(cos(j * 2.4) * .05 * sqrt(j / 40.0), .09, sin(j * 2.4) * .05 * sqrt(j / 40.0)), Vector3(sin(j) * 4, 0, cos(j) * 4), false)
			if Food.Lib.has(id3) and Db.ing[id3].shape == "powder": var hp := Food.whole(id3, false, 1); hp.position = Vector3(0, .150, 0); hp.scale = Vector3(1.78, 1.2, 1.78); bk.add_child(hp)
			bk = bk0; p3 = p30
		_label(p3 + Vector3(0, .07, .064), Db.ing[id3].n, 22 if n < 9 else 19); spots.append({"t":"ing","id":id3,"p":p3 + Vector3(0, .1, 0),"r":.08})
	# peti sayur, rak kanan 3 baris; dua laci dorong: 0 = bahan harian, 1 = buah & bahan tambahan
	var main_c: Array = []; var ext_c: Array = []
	for q in L.c: (ext_c if Db.ing[q].shape == "glb" else main_c).append(q)
	pages = [_crates(main_c, 0), _crates(ext_c, 1)]; pages[1].position.z = -.6; pages[1].visible = false
	# kulkas
	n = L.f.size()
	for i in n:
		var id5: String = L.f[i]; var row2 := i / 4; var col2 := i % 4; var p5 := Vector3(1.68 + col2 * .2, [1.264, .884, 1.644, .504][row2], -.68)
		if not id5 in ["susu","krim"]: Mk.put(bk, Mk.lathe([0, .003, .07, .003, .085, .012, .087, .014, .084, .011, .07, 0, 0, 0], 26), Mk.mat(Color("f4f2ee"), .25), p5)
		var w5 := Food.whole(id5, false, 1); w5.position = p5 + Vector3(0, .004, 0); w5.rotation_degrees.y = 25; bk.add_child(w5)
		if id5 in ["telur"]:
			for k in 3: var e := Food.whole("telur", false, 1); e.position = p5 + Vector3(0, .004, -.05 + k * .045); e.rotation_degrees.y = k * 9; bk.add_child(e)
		_label(p5 + Vector3(0, -.012, .195), Db.ing[id5].n, 24, false); spots.append({"t":"ing","id":id5,"p":p5 + Vector3(0, .05, 0),"r":.09})
	add_child(Mk.bake(bk)); st.queue_free()
	# talenan
	var bd := Mk.model("wooden_cutting_board"); add_child(bd); bd.position = BOARD - Vector3(0, .024, 0); bd.rotation_degrees.y = 0
	var ab: AABB = bd.find_children("*", "MeshInstance3D", true, false)[0].mesh.get_aabb(); var s2 := .46 / maxf(ab.size.x, ab.size.z); bd.scale = Vector3(s2, s2, s2 * 1.12)
	if ab.size.z > ab.size.x: bd.rotation_degrees.y = 90
	spots.append({"t":"board","p":BOARD + Vector3(0, .02, 0),"r":.2})
	# mangkuk persiapan
	for p6 in [Vector3(-1.05, 0, -.92), Vector3(-.90, 0, -.92), Vector3(-.75, 0, -.92), Vector3(-.60, 0, -.92), Vector3(-.45, 0, -.92), Vector3(-.30, 0, -.92), Vector3(-1.05, 0, -.76), Vector3(-1.05, 0, -.60), Vector3(-1.21, 0, -.92), Vector3(-1.21, 0, -.76), Vector3(-1.21, 0, -.60), Vector3(-1.05, 0, -.45), Vector3(-1.21, 0, -.45), Vector3(1.34, 0, -.92)]:
		var b2 := Node3D.new(); b2.position = p6 + Vector3(0, TOP, 0); add_child(b2); b2.visible = false
		bowls.append({"n":b2,"it":{}}); spots.append({"t":"bowl","i":bowls.size() - 1,"p":b2.position + Vector3(0, .03, 0),"r":.075})
	spots.append({"t":"plate","p":PLATE + Vector3(0, .02, 0),"r":.17})

var pages: Array = []; var page := 0

func _crates(L: Array, pg: int) -> Node3D:
	var bk := Node3D.new(); var n := L.size(); var per := int(ceil(n / 3.0)); var lb := Node3D.new(); var from := get_child_count()
	for i in n:
		var id4: String = L[i]; var row := i / per; var col := i % per; var g := Node3D.new(); g.position = Vector3(.115 + col * 1.24 / (per - 1), [1.32, 1.655, 1.99][row], -.93); bk.add_child(g)
		var cw := 1.24 / (per - 1) - .012; var tilt := Node3D.new(); tilt.rotation_degrees.x = 27; tilt.position = Vector3(0, .035, 0); g.add_child(tilt); var wm: Material = Mk.tmat("Wood050_C", 3.0, .7, Color(.95, .8, .62), "", false) if not pro else Mk.steel(.35)
		cw = minf(cw, .235); Mk.box(tilt, Vector3(cw, .006, .19), wm, Vector3(0, .012, 0), .002)
		for s in [-1, 1]: Mk.box(tilt, Vector3(cw, .055, .007), wm, Vector3(0, .038, s * .093), .002); Mk.box(tilt, Vector3(.007, .055, .19), wm, Vector3(s * (cw / 2 - .004), .038, 0), .002)
		_fill(tilt, id4, cw - .02)
		_label(g.position + Vector3(0, .012, .112), Db.ing[id4].n, 22); spots.append({"t":"ing","id":id4,"p":g.position + Vector3(0, .07, .02),"r":.08,"pg":pg})
	var out := Mk.bake(bk); add_child(out)
	for c in get_children().slice(from): if c is Label3D: remove_child(c); lb.add_child(c)
	out.add_child(lb); return out

func set_page(p: int) -> void:
	## rak dorong: set lama masuk ke dalam lemari, set baru meluncur keluar
	if p == page: return
	var a: Node3D = pages[page]; var b: Node3D = pages[p]; page = p; b.visible = true; Sfx.play("drawer", .7, Vector3(.7, 1.65, -.9))
	var tw := create_tween(); tw.tween_property(a, "position:z", -.6, .28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN); tw.tween_callback(func(): a.visible = false); tw.tween_property(b, "position:z", 0.0, .32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _fill(par: Node3D, id: String, w: float) -> void:
	## isi peti dengan beberapa bahan utuh
	var N := {"b_merah":[7,.05],"b_putih":[7,.05],"tomat":[5,.066],"kentang":[5,.07],"jeruk_nipis":[7,.05],"jahe":[4,.07],"b_bombay":[3,.085],"kol":[1,0],"cabai":[8,.04],"cabai_rawit":[9,.04],"wortel":[7,.03],"timun":[6,.034],"serai":[4,.04],"daun_bawang":[4,.04],"daun_salam":[4,.03],"daun_jeruk":[4,.03],"lemon":[6,.05],"apel":[4,.08],"jeruk":[4,.08],"pisang":[3,.04],"stroberi":[4,.05],"alpukat":[4,.08],"jagung":[4,.05],"jamur":[4,.05],"brokoli":[2,.1],"kembang_kol":[1,0],"paprika_segar":[3,.08],"lengkuas":[4,.06],"kunyit_segar":[6,.05],"daun_ketumbar":[2,.04]}.get(id, [3,.04]) as Array
	for i in N[0]:
		var f := Food.whole(id, false, 1); var a = i * 2.4; var q := sqrt((i + .2) / N[0]); f.position = Vector3(cos(a) * q * w * .34, .026 + .014 * (i % 3), sin(a) * q * .066); f.rotation_degrees.y = i * 70.0
		if id in ["wortel","timun","serai","daun_bawang","cabai","cabai_rawit","daun_salam","daun_jeruk","jagung","pisang"]:
			f.rotation_degrees.y = 90 + (i % 3 - 1) * 9; f.position = Vector3((float(i) / maxf(N[0] - 1, 1) - .5) * w * .74, .026 + .013 * (i % 2), .012 if id == "wortel" else 0.0)
			if id in ["serai","daun_bawang"]: f.scale = Vector3(.8, 1, 1)
		if id in ["kol","kembang_kol"]: f.scale = Vector3.ONE * minf(1.0, w / .17); f.position = Vector3(0, .0, 0)
		if id in ["kangkung","bayam","selada","seledri","basil","tauge"]: f.position.y = .02; f.scale = Vector3.ONE * (1.0 if id != "kangkung" else 1.15)
		par.add_child(f)

func _decor() -> void:
	var pl := [["potted_plant_02", Vector3(-2.35, TOP, -.8), .42, 0], ["potted_plant_04", Vector3(-1.42, TOP, -1.0), .17, 0], ["potted_plant_02", Vector3(-2.55, 0, 2.6), 1.0, 60]]
	if "tanaman" in G.s.owned: pl.append_array([["potted_plant_04", Vector3(1.38, 2.4, -.95), .2, 0], ["potted_plant_02", Vector3(-.65, 2.4, -.95), .3, 0], ["potted_plant_04", Vector3(.6, 2.4, -.95), .18, 90]])
	if pro: pl = [pl[1]]
	for p in pl:
		var m := Mk.model(p[0]); var ab := AABB()
		for q in m.find_children("*", "MeshInstance3D", true, false): ab = ab.merge(q.transform * q.mesh.get_aabb()) if ab.size.length() > 0 else q.transform * q.mesh.get_aabb()
		var s: float = p[2] / ab.size.y; m.scale = Vector3.ONE * s; m.position = p[1] - Vector3(ab.get_center().x, ab.position.y, ab.get_center().z) * s; add_child(m)
		for q in m.find_children("*", "MeshInstance3D", true, false):
			for i in q.mesh.get_surface_count():
				var mt = q.get_active_material(i)
				if mt is BaseMaterial3D and "leaves" in mt.resource_name: mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.backlight_enabled = true; mt.backlight = Color(.25, .35, .1)
	if not pro:
		for x in [-.2, 1.0]:
			var lm := Mk.model("modern_ceiling_lamp_01"); add_child(lm); lm.position = Vector3(x, 2.72, 3.1)
			for q in lm.find_children("*", "MeshInstance3D", true, false):
				var ab2: AABB = q.mesh.get_aabb(); lm.position.y = 2.75 - ab2.end.y; break
	var sp := Mk.lathe([0, 0, .045, 0, .048, .004, .05, .13, .052, .135, .046, .13, .044, .006, 0, .006], 28); Mk.put(self, sp, Mk.mat(Color("ddd5c6"), .4), Vector3(.88, TOP, -1.0))
	var spoon := Food._glb("wooden_spoon", .28); spoon.position = Vector3(1.36, TOP + .02, -.42); var h := Node3D.new(); add_child(h); h.position = Vector3(.87, TOP + .03, -1.0); add_child(Node3D.new()); spoon.position = Vector3(0, .1, 0); spoon.rotation_degrees.x = 90; h.add_child(spoon); h.rotation_degrees = Vector3(7, 20, 0)

func _light() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); we.environment = env; add_child(we)
	var im := _panorama()
	var sm := PanoramaSkyMaterial.new(); sm.panorama = ImageTexture.create_from_image(im)
	var sk := Sky.new(); sk.sky_material = sm; sk.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("d9e2dc"); env.sky = sk; env.sky_rotation = Vector3(0, 2.2, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.ambient_light_energy = .72 if not pro else .8; env.ambient_light_sky_contribution = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_exposure = .80; env.tonemap_white = 6.0
	env.adjustment_enabled = true; env.adjustment_contrast = 1.04; env.adjustment_saturation = 1.06
	if G.quality() >= 2: env.glow_enabled = true; env.glow_intensity = .5; env.glow_bloom = .04; env.glow_hdr_threshold = 1.1
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-46, -52, 0); sun.light_color = Color(1, .93, .82); sun.light_energy = .85 if not pro else .5; add_child(sun)
	sun.shadow_enabled = G.quality() >= 1; sun.directional_shadow_max_distance = 5.0; sun.shadow_blur = 1.6; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	# dinding & langit-langit tidak menghalangi matahari
	for p in [[Vector3(-.55, 2.1, -.25), .8, 2.2], [Vector3(.75, 2.1, -.2), .8, 2.2], [Vector3(.4, 2.3, 2.8), .8, 3.0]]:
		var l := OmniLight3D.new(); l.position = p[0]; l.light_color = Color(1, .87, .70) if not pro else Color(.97, .98, 1); l.light_energy = p[1]; l.omni_range = p[2]; l.omni_attenuation = 1.2; add_child(l)

func pick(o: Vector3, d: Vector3) -> Dictionary:
	## Raycast ke titik interaksi (bola batas); terdekat ke garis pandang menang.
	var best := {}; var bs := 1e9
	for s in spots:
		if s.has("pg") and s.pg != page: continue
		var v: Vector3 = s.p - o; var t := v.dot(d)
		if t < .1: continue
		var dist := (v - d * t).length()
		if dist < s.r * 1.1:
			var sc: float = dist / s.r + t * .25
			if s.t == "bowl" and bowls[s.i].it.is_empty(): sc += .5
			if sc < bs: bs = sc; best = s
	return best

func spot(t: String, id = null) -> Dictionary:
	for s in spots: if s.t == t and (id == null or s.get("id", s.get("i")) == id): return s
	return {}

func _panorama() -> Image:
	## Lingkungan pantulan HDR kecil: jendela terang, lampu hangat, dinding dan lantai.
	var w := 192; var h := 96; var im := Image.create_empty(w, h, false, Image.FORMAT_RGBF)
	var up := Color(.62, .6, .57); var mid := Color(.42, .37, .32); var low := Color(.16, .12, .09)
	if pro: up = Color(.7, .72, .75); mid = Color(.5, .52, .55); low = Color(.25, .26, .28)
	for y in h:
		var v := float(y) / h; var base := up.lerp(mid, smoothstep(.1, .5, v)) if v < .5 else mid.lerp(low, smoothstep(.5, .72, v))
		for x in w: im.set_pixel(x, y, base)
	var rects := [[.06, .30, .13, .56, Color(3.6, 4.0, 3.6)], [.145, .30, .21, .56, Color(3.6, 4.0, 3.6)], [.225, .30, .28, .56, Color(3.0, 3.6, 2.9)], [.40, .34, .47, .50, Color(2.2, 2.6, 2.1)], [.55, .12, .60, .17, Color(7, 5.4, 3.6)], [.74, .12, .79, .17, Color(7, 5.4, 3.6)], [.52, .42, .82, .435, Color(3.4, 2.4, 1.4)]]
	if pro: rects = [[.1, .10, .4, .15, Color(6, 6.2, 6.5)], [.6, .10, .9, .15, Color(6, 6.2, 6.5)], [.08, .32, .2, .54, Color(2.4, 2.8, 2.8)]]
	for r in rects:
		for y in range(int(r[1] * h), int(r[3] * h) + 1): for x in range(int(r[0] * w), int(r[2] * w) + 1): im.set_pixel(x, y, r[4])
	return im
