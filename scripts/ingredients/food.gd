extends RefCounted
const Lib := preload("res://scripts/ingredients/ingredient_library.gd")
## Bentuk visual bahan: utuh, terkupas, dan setiap hasil potongan.
static var _c := {}

static func _m(k: String, f: Callable):
	if not _c.has(k): _c[k] = f.call()
	return _c[k]

static func _glb(n: String, target: float) -> Node3D:
	## model scan CC0 (Poly Haven), diskalakan ke ukuran nyata & diletakkan di alas
	var holder := Node3D.new(); var m := Mk.model(n)
	var mi: MeshInstance3D = m if m is MeshInstance3D else m.find_children("*", "MeshInstance3D", true, false)[0]
	var c: MeshInstance3D = mi.duplicate(); c.transform = Transform3D.IDENTITY
	for ch in c.get_children(): ch.queue_free()
	holder.add_child(c)
	var ab := c.mesh.get_aabb(); var s: float = target / maxf(ab.size.x, maxf(ab.size.y, ab.size.z))
	c.scale = Vector3.ONE * s; c.position = -(ab.position + ab.size * Vector3(0.5, 0, 0.5)) * s
	m.free()
	return holder

static func whole(id: String, peeled := false, lod := 0, open := false) -> Node3D:
	if Lib.has(id) and Lib.MAP[id].has("w"): return Lib.whole(id, peeled, lod, open)
	var d: Dictionary = Db.ing[id]; var c: Color = d.c1; var r := Node3D.new()
	match d.shape:
		"onion":
			if peeled: Mk.put(r, _m("onp", func(): return Mk.lathe([0,0, .018,.003, .036,.02, .037,.034, .026,.055, .008,.066, 0,.068], 24, 9, .012)), Mk.food(Color("efe4c4"), 60, .7, .08))
			else: r = _glb("yellow_onion", .1)
		"shallot":
			for i in 3: Mk.put(r, _m("shl", func(): return Mk.lathe([0,0, .006,.001, .0125,.009, .013,.016, .008,.026, .0025,.034, .001,.04, 0,.041], 18, 5, .03)), Mk.food(c if not peeled else Color("d9a3bd"), 90, .5, .3), Vector3([-.016, .015, .002][i], .012, [.004, .008, -.014][i]), Vector3(70, i * 130.0, 0))
		"garlic":
			if peeled:
				for i in 4: Mk.put(r, _m("clv", func(): return Mk.loft([[Vector3(0,0,0),.001,.001],[Vector3(.001,.004,0),.005,.006],[Vector3(.002,.012,0),.0065,.007],[Vector3(0,.02,0),.004,.004],[Vector3(-.003,.026,0),.001,.001]], 14)), Mk.food(c, 80, .6, .08), Vector3(-.018 + i * .012, .006, .006 * sin(i * 3.0)), Vector3(80, i * 77.0, 0))
			else: Mk.put(r, _m("gar", func(): return Mk.lathe([0,0, .012,.001, .023,.01, .025,.02, .017,.032, .006,.04, .004,.052, .003,.06, 0,.061], 40, 9, .07)), Mk.food(Color("efe6da"), 45, .25, .14, Color("c9a4b4")))
		"chili", "chili_s":
			var s := 1.0 if d.shape == "chili" else 0.5
			for i in (2 if s == 1.0 else 4):
				var p := Vector3(0, .007 * s, (i - .5) * .022 * s)
				var g := Node3D.new(); g.position = p; g.rotation_degrees.y = i * 21.0 - 8; g.scale = Vector3.ONE * s; r.add_child(g)
				Mk.put(g, _m("chl", func(): return Mk.loft([[Vector3(-.05,0,0),.0045,.004],[Vector3(-.045,0,0),.0085,.008],[Vector3(-.02,.001,.002),.0085,.008],[Vector3(.01,.001,.004),.0065,.0062],[Vector3(.035,0,.001),.0042,.004],[Vector3(.055,-.002,-.005),.0008,.0008]], 14)), Mk.food(c, 30, .95, .1))
				Mk.put(g, _m("chs", func(): return Mk.loft([[Vector3(-.047,0,0),.0068,.006],[Vector3(-.052,.001,0),.003,.003],[Vector3(-.062,.004,0),.0016,.0016],[Vector3(-.072,.01,0),.0018,.0018]], 8)), Mk.food(Color("4f8a34"), 60, .5))
		"tomato":
			Mk.put(r, _m("tom", func(): return Mk.lathe([0,.004, .014,.001, .028,.01, .034,.026, .030,.043, .017,.053, .006,.052, 0,.049], 36, 5, .025)), Mk.food(c, 18, 1.0, .1, Color("e2601c")))
			for i in 5: Mk.put(r, Mk.leaf(.024, .008, .25), Mk.food(Color("3f7a2a"), 60, .3), Vector3(0, .051, 0), Vector3(-8, i * 72.0, 0))
			Mk.put(r, Mk.cyl(.0015, .002, .014, 8), Mk.food(Color("4a7a30"), 60, .3), Vector3(0, .057, 0), Vector3(8, 0, 6))
		"carrot":
			Mk.put(r, _m("car", func(): return Mk.loft([[Vector3(-.085,0,0),.001,.001],[Vector3(-.08,0,0),.004,.004],[Vector3(-.045,0,.001),.0085,.0085],[Vector3(0,0,0),.0125,.0125],[Vector3(.045,0,0),.0155,.0155],[Vector3(.062,0,0),.016,.016],[Vector3(.069,0,0),.011,.011],[Vector3(.071,0,0),.002,.002]], 20)), Mk.food(c if not peeled else Color("f58a30"), 70, .45 if not peeled else .85, .16 if not peeled else .05), Vector3(0, .016, 0))
			if not peeled:
				for i in 7: Mk.put(r, Mk.leaf(.05, .008, .1 + .1 * (i % 3), .3), Mk.food(Color("4d8d35"), 80, .3), Vector3(.068, .017, 0), Vector3(-10 + i * 5, 90 + (i - 3) * 11, 0))
		"potato": Mk.put(r, _m("pot", func(): return Mk.blob(.043, .028, .031, .09, 3, 26)), Mk.food(Color("b08a54") if not peeled else c, 55 if not peeled else 30, .2 if not peeled else .8, .3 if not peeled else .06, Color("8a6637") if not peeled else Color(0,0,0,0)), Vector3(0, .028, 0))
		"cabbage":
			Mk.put(r, _m("cab", func(): return Mk.blob(.072, .06, .072, .05, 2, 30)), Mk.food(Color("c3d88e"), 14, .5, .28, Color("e6eec4")), Vector3(0, .058, 0))
			for i in 6: Mk.put(r, Mk.leaf(.13, .11, .62, .05), Mk.food(Color("9cc060"), 22, .4, .25, Color("dbe8b4")), Vector3(0, .012, 0), Vector3(-62, i * 60.0, 0))
		"greens":
			var w := {"seledri":.018,"basil":.024,"selada":.07,"kangkung":.022,"bayam":.036}.get(id, .024) as float
			var L := {"seledri":.05,"basil":.04,"selada":.12,"kangkung":.09,"bayam":.055}.get(id, .05) as float
			for i in 15:
				var a := i * 2.4; var hh := .05 + .05 * fmod(i * .37, 1.0)
				if id == "selada": hh = .02
				var g2 := Node3D.new(); g2.rotation_degrees = Vector3(-8 - 14 * fmod(i * .61, 1.0), rad_to_deg(a), 0); r.add_child(g2)
				Mk.put(g2, Mk.cyl(.0012, .002, hh, 6), Mk.food(Color("8cb860"), 40, .5), Vector3(0, hh / 2, .004))
				Mk.put(g2, Mk.leaf(L, w, .45, .22 if id in ["selada","seledri"] else .05), Mk.food(c, 35, .4, .3), Vector3(0, hh, .004), Vector3(-48 + 25 * fmod(i * .29, 1.0), 0, 0))
		"stalk", "stalk_g":
			for i in 3:
				var top := Color("4f9a35") if d.shape == "stalk_g" else Color("a9b878")
				Mk.put(r, Mk.cyl(.0055, .006, .07, 12), Mk.food(Color("eef0dc"), 60, .6, .08), Vector3(-.055, .007, (i - 1) * .013), Vector3(0, 0, 90))
				Mk.put(r, Mk.cyl(.0045, .0055, .13, 12), Mk.food(top, 40, .5, .2), Vector3(.045, .007, (i - 1) * .013), Vector3(0, 0, 90))
		"leaf":
			for i in 4: Mk.put(r, Mk.leaf(.075, .032, .12), Mk.food(c, 25, .6, .2), Vector3(0, .004 + i * .001, -.03), Vector3(0, -30 + i * 22.0, 0))
		"cucumber": Mk.put(r, _m("cuc", func(): return Mk.loft([[Vector3(-.085,0,0),.003,.003],[Vector3(-.08,0,0),.012,.012],[Vector3(-.06,0,0),.017,.017],[Vector3(0,0,.003),.0175,.0175],[Vector3(.06,0,0),.0165,.0165],[Vector3(.08,0,0),.011,.011],[Vector3(.085,0,0),.003,.003]], 22)), Mk.food(Color("4f8a36"), 28, .8, .3, Color("8fb860")), Vector3(0, .017, 0))
		"sprout":
			for i in 40: Mk.put(r, _m("spr", func(): return Mk.loft([[Vector3(-.022,0,0),.0008,.0008],[Vector3(-.01,.002,.002),.0014,.0014],[Vector3(.012,.001,-.002),.0016,.0016],[Vector3(.018,.002,0),.0032,.0026],[Vector3(.023,.003,0),.001,.001]], 7)), Mk.food(c, 60, .8, .06), Vector3(.03 * sin(i * 2.4) * sqrt(i / 40.0), .004 + .02 * (1.0 - i / 40.0), .03 * cos(i * 2.4) * sqrt(i / 40.0)), Vector3(fmod(i * 31.0, 50) - 25, i * 67.0, 0), i < 20)
		"egg": for i in 2: Mk.put(r, _m("egg", func(): return Mk.lathe([0,0, .009,.0015, .017,.009, .0215,.021, .020,.034, .014,.047, .006,.0545, 0,.056], 26)), Mk.food(c, 90, .45, .06), Vector3(-.02 + i * .043, .021, i * .012), Vector3(86, i * 60.0 + 20, 0))
		"breast":
			for i in 2: Mk.put(r, _m("brs", func(): return Mk.loft([[Vector3(-.075,0,0),.004,.003],[Vector3(-.065,0,0),.02,.008],[Vector3(-.03,0,.003),.036,.015],[Vector3(.02,0,.004),.04,.018],[Vector3(.05,0,-.002),.03,.014],[Vector3(.07,0,-.008),.012,.008],[Vector3(.078,0,-.01),.002,.002]], 20)), Mk.food(c, 26, .95, .14, Color("f3d3c6")), Vector3(0, .016 + i * .018, i * .03 - .015), Vector3(90, i * 24.0, 0))
		"thigh":
			for i in 2:
				var g3 := Node3D.new(); g3.position = Vector3(0, .026, i * .06 - .03); g3.rotation_degrees.y = i * 25.0; r.add_child(g3)
				Mk.put(g3, _m("thg", func(): return Mk.loft([[Vector3(-.06,0,0),.004,.004],[Vector3(-.05,0,0),.022,.02],[Vector3(-.02,0,0),.034,.027],[Vector3(.015,0,0),.028,.023],[Vector3(.045,0,0),.014,.013],[Vector3(.06,0,0),.009,.009],[Vector3(.066,0,0),.003,.003]], 20)), Mk.food(c, 60, .8, .16, Color("f0cdb0")))
				Mk.put(g3, Mk.cyl(.006, .005, .03, 10), Mk.food(Color("efe3d2"), 60, .5), Vector3(.074, 0, 0), Vector3(0, 0, 90)); Mk.put(g3, _m("bn", func(): return Mk.blob(.008, .009, .01, .2, 2, 10)), Mk.food(Color("efe3d2"), 60, .5), Vector3(.089, 0, 0))
		"beef": Mk.put(r, _m("bef", func(): return Mk.blob(.075, .032, .05, .07, 5, 26, .55)), Mk.food(c, 34, .9, .2, Color("e6c4b4")), Vector3(0, .03, 0))
		"steak":
			Mk.put(r, _m("stk", func(): return Mk.blob(.085, .0125, .056, .1, 7, 30, .5)), Mk.food(c, 42, .9, .2, Color("ecd0c0")), Vector3(0, .0125, 0))
			Mk.put(r, _m("stf", func(): return Mk.blob(.074, .0115, .012, .1, 3, 20, .6)), Mk.food(Color("eedfc8"), 50, .7, .08), Vector3(0, .012, -.05))
		"mince": Mk.put(r, _m("mnc", func(): return Mk.blob(.06, .028, .045, .16, 4, 28)), Mk.food(c, 95, .9, .5, Color("e2b4a4")), Vector3(0, .025, 0))
		"shrimp":
			for i in 6: Mk.put(r, shrimp(), Mk.food(c, 55, .95, .18, Color("e6a48a")), Vector3(-.035 + (i % 3) * .035, .008, -.018 + (i / 3) * .036), Vector3(0, i * 53.0, 0))
		"salmon": for i in 2: Mk.put(r, _m("sal", func(): return Mk.blob(.062, .013, .028, .05, 2, 24, .5)), Mk.food(c, 60, .95, .1, Color("f8c8a4")), Vector3(0, .014, i * .062 - .03))
		"tofu": for i in 2: Mk.box(r, Vector3(.06, .035, .045), Mk.food(c, 60, .6, .06), Vector3(i * .064 - .032, .0175, 0), .004)
		"butter":
			Mk.box(r, Vector3(.075, .034, .04), Mk.food(c, 20, .7, .05), Vector3(0, .017, 0), .004); Mk.box(r, Vector3(.045, .037, .043), Mk.mat(Color("e8edf2"), .4), Vector3(.018, .0172, 0), .003)
		"cheese": Mk.put(r, _m("chz", func(): return Mk.blob(.045, .032, .045, .03, 2, 24)), Mk.food(c, 20, .8, .05), Vector3(0, .031, 0))
		"bun": r = bun()
		"dough": Mk.put(r, _m("dgh", func(): return Mk.blob(.055, .035, .055, .05, 2, 26)), Mk.food(c, 30, .4, .07), Vector3(0, .034, 0))
		"ricebowl": Mk.put(r, _m("rmd", func(): return Mk.lathe([.07,0, .068,.012, .05,.03, .025,.041, 0,.044], 30, 7, .03)), Mk.food(c, 160, .5, .16)); grains(r, 160, .06, .043)
		"sticks": for i in 26: Mk.put(r, Mk.cyl(.001, .001, .24, 6), Mk.food(c, 30, .4, .05), Vector3(0, .004 + .003 * (i % 4), (i % 9 - 4) * .003), Vector3(0, (i % 7 - 3) * 2.0, 90))
		"noodle": nest(r, c, .045)
		"bottle": bottle(r, id, c)
		"powder": Mk.put(r, _m("pwd", func(): return Mk.lathe([.03,0, .026,.007, .014,.016, 0,.021], 26, 5, .04)), Mk.food(c, 140, .1, .3 if c.v < .9 else .06))
	return r

static func bun() -> Node3D:
	var r := Node3D.new()
	Mk.put(r, _m("bub", func(): return Mk.lathe([0,0, .04,0, .048,.006, .048,.014, .042,.018, 0,.018], 30)), Mk.food(Color("d9a25a"), 30, .3, .14))
	Mk.put(r, _m("but", func(): return Mk.lathe([0,0, .046,0, .05,.007, .045,.022, .03,.034, .012,.039, 0,.04], 30)), Mk.food(Color("c07c34"), 24, .65, .16), Vector3(0, .019, 0))
	for i in 26: Mk.put(r, _m("ssm", func(): return Mk.blob(.0017, .0008, .0011, 0, 1, 8)), Mk.food(Color("f2e4c0"), 20, .3), Vector3(cos(i * 2.4) * .036 * sqrt(i / 26.0), .0585 - i * .0006, sin(i * 2.4) * .036 * sqrt(i / 26.0)), Vector3(0, i * 50.0, 0), false)
	return r

static func bottle(r: Node3D, id: String, c: Color) -> void:
	var clear: bool = id in ["minyak","m_wijen","air","asam_jawa"]
	if id in ["santan","susu"]:
		Mk.box(r, Vector3(.07, .15, .07), Mk.mat(Color("f3f0e8"), .4), Vector3(0, .075, 0), .004); Mk.box(r, Vector3(.0705, .05, .0705), Mk.mat(Color("7a4a2c") if id == "santan" else Color("3a6ea8"), .5), Vector3(0, .055, 0), .004)
		Mk.put(r, Mk.cyl(.012, .012, .014), Mk.mat(Color("c9a24a"), .4), Vector3(0, .157, 0)); return
	if id == "gochujang":
		Mk.box(r, Vector3(.09, .055, .07), Mk.mat(Color("8e1b0c"), .35), Vector3(0, .028, 0), .008); Mk.box(r, Vector3(.094, .01, .074), Mk.mat(Color("d8c49a"), .4), Vector3(0, .06, 0), .004); return
	var body := _m("btl", func(): return Mk.lathe([0,0, .027,0, .03,.004, .03,.115, .026,.135, .012,.16, .011,.2, .013,.202, .013,.208, 0,.208], 24)) as Mesh
	Mk.put(r, _m("bli", func(): return Mk.lathe([0,.003, .0275,.004, .0278,.11, .024,.125, 0,.125], 20)), Mk.mat(c, .15), Vector3.ZERO, Vector3.ZERO, false)
	Mk.put(r, body, Mk.glass() if clear else Mk.glass(Color(c.r, c.g, c.b, .55)))
	if id != "air": Mk.put(r, _m("lbl", func(): return Mk.lathe([.0304,.035, .0306,.036, .0306,.084, .0304,.085], 24)), Mk.mat(Color("efe6d2"), .7))
	Mk.put(r, Mk.cyl(.014, .014, .026, 16), Mk.mat(Color("2b2b2b") if id != "s_tomat" else Color("efe9dc"), .4), Vector3(0, .218, 0))

static func shrimp() -> Mesh:
	return _m("shr", func():
		var R: Array = []
		for i in 9:
			var t := i / 8.0; var a := t * 3.6
			R.append([Vector3(cos(a) * .013, 0, sin(a) * .013), .0062 * (1.0 - t * .65) * (.4 if i == 0 else 1.0), .0068 * (1.0 - t * .65) * (.4 if i == 0 else 1.0)])
		return Mk.loft(R, 12))

static func nest(r: Node3D, c: Color, R: float) -> void:
	for i in 16: Mk.put(r, _m("nst", func():
		var q: Array = []
		for k in 26:
			var a := k * .42; q.append([Vector3(cos(a) * .03 * (1.0 + .25 * sin(k * .9)), .003 * sin(k * 1.3), sin(a) * .03 * (1.0 + .2 * cos(k * .7))), .0011, .0011])
		return Mk.loft(q, 6)), Mk.food(c, 40, .5, .05), Vector3(sin(i * 2.4) * R * .35, .004 + i * .0017, cos(i * 2.4) * R * .35), Vector3(sin(i) * 9, i * 71.0, cos(i) * 9), i < 6)

static func grains(r: Node3D, n: int, R: float, H: float) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = piece("nasi", ""); mm.instance_count = n
	for i in n:
		var q := sqrt((i + .5) / n); var a := i * 2.39996
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i * 1.3, i * 2.1, i * .7)), Vector3(cos(a) * q * R, H * (1.0 - q * q) + .001, sin(a) * q * R)))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Mk.food(Color("fbfaf5"), 60, .5, .06); mi.cast_shadow = 0; r.add_child(mi)

# --- potongan: mesh satu potong, berat per potong (gram), warna ---
static func piece_mass(id: String, f: String) -> float:
	if Lib.has_piece(id, f) and not id in ["nasi","beras","steak","paha","ikan_utuh","daun_salam","daun_jeruk","udang","serai"]: return {"bayam":1.1,"kangkung":2.4,"basil":.35,"daun_ketumbar":.35 if f == "" else .08,"keju":.35,"kol":.30,"beras_merah":.28,"giling":3.4,"paprika_segar":.9 if f == "i" else .5}.get(id, Lib.piece_mass(id, f))
	if id == "ikan_utuh": return 250.0 if f == "" else 95.0
	if id in ["nasi","beras"]: return .28
	if id in ["spageti","mie","kwetiau"]: return 3.2
	if id == "tauge": return .9
	if id == "udang": return 12.0
	if id in ["daun_salam","daun_jeruk"]: return .5
	if id in ["kangkung","bayam","selada","basil","seledri","kol"]: return {"c":.12,"i":.9}.get(f, 2.4)
	if id == "keju": return 1.6
	if id == "wijen": return .05
	if id == "steak" and f == "": return 220.0
	if id == "ikan": return 150.0
	if id == "paha": return 120.0
	if id == "telur": return 55.0 if f != "e" else 7.0
	if id == "adonan": return 250.0
	if id == "roti": return 60.0
	if id == "serai": return 15.0
	return {"s":.4,"i":1.7,"d":1.9,"c":.22,"h":.5,"g":4.0,"p":22.0,"k":1.1,"b":150.0,"t":150.0,"":float(Db.ing[id].gpu)}[f]

static func piece(id: String, f: String) -> Mesh:
	if Lib.has_piece(id, f): return Lib.piece(id, f)
	if id in ["nasi","beras"]: return _m("grn", func(): return Mk.loft([[Vector3(-.0038,0,0),.0003,.0003],[Vector3(-.0032,0,0),.0015,.0013],[Vector3(0,0,.0002),.0020,.0017],[Vector3(.0032,0,0),.0015,.0013],[Vector3(.0038,0,0),.0003,.0003]], 6))
	if id in ["spageti","mie","kwetiau"]:
		var tk := .0011 if id != "kwetiau" else .0022
		return _m("ndl" + id, func():
			var q: Array = []
			for k in 22:
				var a := k * .3; q.append([Vector3(cos(a) * (.035 + k * .0008) - .02, .004 * sin(k * .8), sin(a) * (.026 + .004 * sin(k * .5))), tk, .0011 if id != "kwetiau" else .0006])
			return Mk.loft(q, 6))
	if id == "tauge": return _m("spr", func(): return Mk.loft([[Vector3(-.022,0,0),.0008,.0008],[Vector3(-.01,.002,.002),.0014,.0014],[Vector3(.012,.001,-.002),.0016,.0016],[Vector3(.018,.002,0),.0032,.0026],[Vector3(.023,.003,0),.001,.001]], 7))
	if id == "udang": return shrimp()
	if id in ["daun_salam","daun_jeruk"]: return Mk.leaf(.07, .03, .15)
	if id in ["kangkung","bayam","selada","basil","seledri","kol"]:
		if f == "c": return Mk.leaf(.007, .005, .3)
		if f == "i": return Mk.leaf(.032, .007, .5, .3)
		return Mk.leaf(.05, .026 if id != "kol" else .04, .5, .25)
	if id == "keju": return _m("shd", func(): return Mk.loft([[Vector3(-.014,0,0),.001,.001],[Vector3(0,.002,.002),.0017,.0017],[Vector3(.014,0,0),.001,.001]], 6))
	if id == "wijen": return _m("ssm", func(): return Mk.blob(.0017, .0008, .0011, 0, 1, 8))
	if id == "steak" and f == "": return _m("stk", func(): return Mk.blob(.085, .0125, .056, .1, 7, 30, .5))
	if id == "ikan": return _m("sal", func(): return Mk.blob(.062, .013, .028, .05, 2, 24, .5))
	if id == "paha": return _m("thg", func(): return Mk.loft([[Vector3(-.06,0,0),.004,.004],[Vector3(-.05,0,0),.022,.02],[Vector3(-.02,0,0),.034,.027],[Vector3(.015,0,0),.028,.023],[Vector3(.045,0,0),.014,.013],[Vector3(.06,0,0),.009,.009],[Vector3(.066,0,0),.003,.003]], 20))
	if id == "telur":
		if f == "e": return _m("scr", func(): return Mk.blob(.014, .005, .011, .35, 5, 12))
		return _m("egb", func(): return Mk.blob(.027, .021, .021, .02, 1, 24))
	if id == "adonan": return _m("pza", func(): return Mk.lathe([0,0, .11,0, .122,.004, .124,.012, .116,.017, .105,.01, .06,.007, 0,.007], 44, 13, .012))
	if id == "serai": return _m("srs", func(): return Mk.loft([[Vector3(-.045,0,0),.002,.002],[Vector3(-.044,0,0),.0055,.005],[Vector3(.0,.0,.002),.005,.0045],[Vector3(.045,0,0),.004,.004],[Vector3(.046,0,0),.001,.001]], 10))
	if id == "cabai" or id == "cabai_rawit" or id == "daun_bawang":
		if f in ["i"]: return _m("rng" + id, func(): var o := .0062 if id != "cabai_rawit" else .004; return Mk.lathe([o * .62,0, o,0, o,.0028, o * .62,.0028, o * .62,0], 12))
	if id in ["b_merah","b_bombay"] and f == "i":
		var R2 := .011 if id == "b_merah" else .022
		return _m("arc" + id, func():
			var q: Array = []
			for k in 9: var a := -1.25 + k * .31; q.append([Vector3(cos(a) * R2 - R2 * .7, 0, sin(a) * R2), .0012, .0022 * (1.0 - absf(k - 4) * .12)])
			return Mk.loft(q, 6))
	match f:
		"i":
			if id in ["sapi","ayam","steak"]: return _m("mts", func(): return Mk.blob(.02, .0022, .011, .3, 6, 14))
			var rr := {"b_putih":.006,"jahe":.009,"wortel":.013,"tomat":.026,"timun":.0165,"jeruk_nipis":.019}.get(id, .01) as float
			return _m("dsc%.3f" % rr, func(): return Mk.lathe([0,0, rr * .92,0, rr,.0008, rr,.0024, rr * .92,.0032, 0,.0032], 20))
		"d": return _m("dic", func(): return Mk.blob(.0082, .0072, .0082, .1, 3, 12, .42))
		"c": return _m("mic", func(): return Mk.blob(.0026, .0019, .0024, .2, 2, 7, .6))
		"h": return _m("pst", func(): return Mk.blob(.0055, .0024, .0048, .4, 4, 8))
		"g": return _m("crs", func(): return Mk.blob(.011, .0035, .009, .3, 4, 12))
		"p": return _m("chk", func(): return Mk.blob(.019, .014, .017, .15, 6, 16, .6))
		"k": return _m("stx", func(): return Mk.rbox(Vector3(.034, .0028, .0028), .0008))
		"b": return _m("kts", func(): return Mk.blob(.078, .011, .045, .1, 8, 30, .7))
		"t": return _m("pty", func(): return Mk.lathe([0,0, .044,0, .05,.005, .05,.014, .044,.019, 0,.0195], 36, 11, .02))
	if id == "roti": return _m("bbb", func(): return Mk.lathe([0,0, .04,0, .048,.006, .048,.014, .042,.018, 0,.018], 30))
	return _m("gen", func(): return Mk.blob(.016, .013, .015, .1, 2, 14))

static func melt() -> Mesh: return _m("mlt", func(): return Mk.blob(.0165, .0019, .0145, .35, 5, 16))

static func color(b: Dictionary) -> Color:
	## warna potongan dari kematangan (c) dan kecokelatan (b)
	var d: Dictionary = b.d; var a: Color = d.c1; var z: Color = d.c2
	if b.id == "telur" and b.f == "e": a = Color("f6c33c"); z = Color("f7dc7c")
	if b.id == "telur" and b.f == "": z = Color("fbf8ef"); if b.c > .5: a = z
	if b.id == "b_merah": a = Color("d58bb0")
	if b.id == "b_bombay": a = Color("f2ecd6")
	if b.id == "timun": a = Color("d2e4aa")
	if b.id == "jeruk_nipis": a = Color("c9dc80"); z = a
	if b.id == "kentang": a = Color("f0dc9c")
	if b.f == "b": a = Color("ecd3a0"); z = Color("e2b766")
	if b.f == "h" and b.id in ["b_merah","b_putih","jahe"]: a = Color("e6cdb4"); z = Color("c99a5c")
	var t := clampf(b.c, 0.0, 1.0)
	var r := a.lerp(z, smoothstep(0.1, 0.95, t))
	if d.k == "v" and b.c > 1.8: r = r.lerp(Color("7d7a44"), clampf((b.c - 1.8) * .5, 0, .6))
	r.a = clampf(1.0 - b.b * .42, 0.0, 1.0)
	if b.b > 0.05 and b.b < 1.0: r = Color(r.r, r.g, r.b, r.a).lerp(Color(.72, .42, .14, r.a), b.b * .45)
	return r

static func tint(b: Dictionary) -> Color:
	## untuk potongan bertekstur: perubahan warna relatif terhadap mentah (tekstur sudah membawa warna dasar)
	var c := color(b)
	if not Lib.has_piece(b.id, b.f): return c
	var z := color({"id":b.id,"f":b.f,"c":0.0,"b":0.0,"d":b.d}); return Color(clampf(c.r / maxf(z.r, .08), .12, 1.9), clampf(c.g / maxf(z.g, .08), .12, 1.9), clampf(c.b / maxf(z.b, .08), .12, 1.9), c.a)

static func pile(id: String, f: String, g: float, R := .045, b := {}) -> Node3D:
	## tumpukan potongan di talenan / mangkuk
	var r := Node3D.new(); var d: Dictionary = Db.ing[id]
	if b.is_empty(): b = {"id":id,"f":f,"c":0.0,"b":0.0,"d":d}
	if d.k in ["o","w","l"] and not f == "e":
		Mk.put(r, Mk.cyl(R * .98, R * .8, .012, 26), liquid_mat(d.c1), Vector3(0, .014, 0), Vector3.ZERO, false); return r
	if id == "telur" and f == "e":
		Mk.put(r, Mk.cyl(R * .98, R * .8, .01, 26), Mk.mat(Color(.98, .93, .74, .55), .08), Vector3(0, .012, 0), Vector3.ZERO, false)
		for i in clampi(int(round(g / 55.0)), 1, 4): Mk.put(r, _m("ylk", func(): return Mk.blob(.016, .009, .016, 0, 1, 18)), Mk.food(Color("f29a12"), 10, 1.0, .03), Vector3(cos(i * 2.6) * R * .35, .017, sin(i * 2.6) * R * .35))
		return r
	if d.shape in ["powder"] and f == "" and id != "beras":
		var s := clampf(pow(g / 12.0, .34), .35, 1.8); var n := whole(id); n.scale = Vector3.ONE * s * R / .045 * .9; r.add_child(n); return r
	var m := piece_mass(id, f); var cnt := clampi(int(ceil(g / m)), 1, 260 if m < 1 else 90)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = piece(id, f); mm.instance_count = cnt
	var ab := mm.mesh.get_aabb(); var big := maxf(ab.size.x, ab.size.z); var vol := ab.size.x * ab.size.y * ab.size.z * cnt * .8
	var rr := minf(R, maxf(sqrt(cnt) * big * .33, big * .1)) if cnt > 1 else 0.0
	var H := minf(vol / maxf(PI * rr * rr * .5, .00001), rr * .8) if cnt > 1 else 0.0
	var col := tint(b); mm.set_instance_count(cnt)
	for i in cnt:
		var u := fmod(i * .6180339, 1.0); var q := sqrt((i + .3) / cnt); var a := i * 2.39996
		var y := H * (1.0 - q * q) * (.35 + .65 * u) - ab.position.y + .0005
		var tilt := .25 if cnt > 3 else 0.0
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(sin(i * 1.9) * tilt, i * 2.1, cos(i * 2.3) * tilt)), Vector3(cos(a) * q * rr, y, sin(a) * q * rr)))
		mm.set_instance_color(i, col.lightened(.05 * sin(i * 3.3)) if i % 2 == 0 else col)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = pmat(id, f); r.add_child(mi)
	if id == "roti": r.add_child(bun()); mi.visible = false
	return r

static func pmat(id: String, _f: String) -> Material:
	if Lib.has_piece(id, _f): return Lib.material(id)
	var c2 := Color(0, 0, 0, 0); var vr := .12; var wet := .6; var fr := 90.0
	if id in ["ayam","sapi","steak","giling","ikan"]: vr = .2; wet = .8; fr = 70.0
	if id in ["nasi","beras"]: vr = .05; wet = .55
	if _f == "b": vr = .45; wet = .15; fr = 320.0
	if id == "tomat": wet = 1.0
	return Mk.food(Color.WHITE, fr, wet, vr, c2)

static func liquid_mat(c: Color) -> Material:
	return Mk.mat(Color(c.r, c.g, c.b, .35 if c.v > .85 and c.s < .15 and c.b > .9 else (.75 if c.s > .6 and c.v > .7 else .96)), .06)

static func bowl(par: Node, R := .055, glassy := true) -> MeshInstance3D:
	var m = _m("bwl%.3f" % R, func(): return Mk.lathe([0,.002, R * .45,.002, R * .5,0, R * .55,.001, R * .85,R * .3, R * 1.02,R * .72, R * 1.05,R * .74, R * 1.03,R * .755, R * .98,R * .72, R * .8,R * .32, R * .5,R * .1, 0,R * .09], 36))
	return Mk.put(par, m, Mk.glass(Color(.9, .96, .98, .2)) if glassy else Mk.mat(Color("f2efe9"), .22))
