extends RefCounted
## IngredientLibrary: memuat aset bahan buatan Blender (assets/ing/*.glb) saat pertama kali dipakai,
## lalu memetakan bahan + bentuk potong di game ke keadaan (state) aset yang sah.
## a: aset, w: utuh, q: terkupas, o: terbuka, sisanya kunci bentuk potong -> [state, skala]
const MAP := {
	"tomat":{"a":"TOMATO","w":"whole","i":["sliced",1.0],"d":["diced",1.0]},
	"wortel":{"a":"CARROT","w":"whole","q":"peeled","i":["sliced",1.0],"d":["diced",1.0]},
	"cabai":{"a":"RED_CHILI","w":"whole","i":["sliced",1.0],"c":["chopped",1.0]},
	"cabai_rawit":{"a":"BIRD_EYE_CHILI","w":"whole","i":["sliced",1.0],"c":["chopped",1.0]},
	"b_merah":{"a":"SHALLOT","w":"whole","q":"peeled","i":["sliced",.85],"c":["chopped",.9]},
	"b_putih":{"a":"GARLIC","w":"whole","q":"peeled","i":["sliced",1.0],"c":["minced",1.1],"g":["crushed",1.0]},
	"kentang":{"a":"POTATO","w":"whole","q":"peeled","i":["sliced",1.0],"d":["diced",1.0],"p":["diced",1.9]},
	"paprika_segar":{"a":"BELL_PEPPER","w":"whole","i":["sliced",.8],"d":["diced",1.0]},
	"kol":{"a":"CABBAGE","w":"whole","i":["shredded",1.0]},
	"brokoli":{"a":"BROCCOLI","w":"whole","p":["florets",1.0]},
	"kembang_kol":{"a":"CAULIFLOWER","w":"whole","p":["florets",1.0]},
	"bayam":{"a":"SPINACH","w":"whole","p":["chopped",1.25]},
	"kangkung":{"a":"WATER_SPINACH","w":"whole","p":["trimmed",.85]},
	"jagung":{"a":"CORN","w":"husked","s":["kernels",1.0]},
	"jamur":{"a":"MUSHROOM","w":"whole","i":["sliced",.9]},
	"serai":{"a":"LEMONGRASS","w":"whole","":["trimmed",.85],"g":["bruised",.85],"i":["sliced",1.0]},
	"jahe":{"a":"GINGER","w":"whole","q":"peeled","i":["sliced",.85],"g":["crushed",.8]},
	"lengkuas":{"a":"GALANGAL","w":"whole","q":"peeled","i":["sliced",.85],"g":["bruised",.5]},
	"kunyit_segar":{"a":"TURMERIC_ROOT","w":"whole","q":"peeled","i":["sliced",.9]},
	"daun_salam":{"a":"BAY_LEAF","w":"whole","":["whole",.85]},
	"daun_jeruk":{"a":"KAFFIR_LIME_LEAF","w":"whole","":["whole",.8]},
	"basil":{"a":"BASIL","w":"whole","":["leaves",1.0],"i":["leaves",.8]},
	"daun_ketumbar":{"a":"CORIANDER_LEAF","w":"whole","":["leaves",1.0],"c":["chopped",1.0]},
	"ayam":{"a":"CHICKEN_BREAST","w":"raw","":["raw",.9],"d":["cubed",.8],"p":["cubed",1.25],"i":["sliced",.8]},
	"paha":{"a":"CHICKEN_THIGH","w":"raw","":["raw",.8]},
	"sapi":{"a":"BEEF","w":"raw","":["raw",.9],"d":["cubed",.85],"p":["cubed",1.3],"i":["sliced",.8]},
	"steak":{"a":"BEEF","w":"raw","":["raw",1.0],"i":["sliced",.9]},
	"giling":{"a":"BEEF","w":"minced","":["minced",1.0]},
	"ikan_utuh":{"a":"WHOLE_FISH","w":"raw","":["raw",.68],"p":["filleted",.68]},
	"udang":{"a":"SHRIMP","w":"peeled","":["peeled",.9]},
	"telur":{"a":"EGG","w":"whole"},
	"tahu":{"a":"TOFU","w":"whole","d":["cubed",.9],"p":["sliced",.85]},
	"lemon":{"a":"LEMON","w":"whole","i":["sliced",.85]},
	"jeruk_nipis":{"a":"LIME","w":"whole","i":["sliced",.85]},
	"apel":{"a":"APPLE","w":"whole","q":"peeled","i":["sliced",.8],"d":["diced",1.0]},
	"jeruk":{"a":"ORANGE","w":"whole","q":"peeled","s":["segmented",.9]},
	"pisang":{"a":"BANANA","w":"whole","q":"peeled","i":["sliced",1.0]},
	"stroberi":{"a":"STRAWBERRY","w":"whole","i":["sliced",1.0]},
	"alpukat":{"a":"AVOCADO","w":"whole","i":["sliced",.8]},
	"beras":{"a":"WHITE_RICE","w":"heap","":["unit",1.0]},
	"nasi":{"a":"WHITE_RICE","":["unit",1.3]},
	"beras_merah":{"a":"BROWN_RICE","w":"heap","":["unit",1.0]},
	"kedelai":{"a":"SOYBEAN","w":"heap","":["unit",1.0]},
	"kacang_merah":{"a":"KIDNEY_BEANS","w":"heap","":["unit",1.0]},
	"spageti":{"a":"PASTA","w":"dry"},
	"tepung":{"a":"WHEAT_FLOUR","w":"heap"}, "gula":{"a":"SUGAR","w":"heap"}, "garam":{"a":"SALT","w":"heap"},
	"merica":{"a":"BLACK_PEPPER","w":"heap"}, "ketumbar":{"a":"CORIANDER_SEED","w":"heap"}, "jinten":{"a":"CUMIN","w":"heap"},
	"kunyit":{"a":"TURMERIC_POWDER","w":"heap"}, "paprika":{"a":"PAPRIKA_POWDER","w":"heap"},
	"minyak":{"a":"COOKING_OIL","w":"sealed","o":"opened"}, "m_wijen":{"a":"SESAME_OIL","w":"sealed","o":"opened"},
	"kecap":{"a":"SWEET_SOY_SAUCE","w":"sealed","o":"opened"}, "kecap_asin":{"a":"SOY_SAUCE","w":"sealed","o":"opened"},
	"s_tiram":{"a":"OYSTER_SAUCE","w":"sealed","o":"opened"},
	"susu":{"a":"MILK","w":"sealed","o":"opened"}, "krim":{"a":"CREAM","w":"sealed","o":"opened"}, "santan":{"a":"COCONUT_MILK","w":"sealed","o":"opened"},
	"mentega":{"a":"BUTTER","w":"wrapped"}, "keju":{"a":"CHEESE","w":"whole","":["grated",.9]}}
## susunan tampilan utuh: [posisi, putar y, skala]
const SET := {
	"b_merah":[[Vector3(-.018,0,.006),20,.8],[Vector3(.016,0,.010),130,.8],[Vector3(.002,0,-.017),250,.8]],
	"cabai":[[Vector3(0,0,-.012),-6,.9],[Vector3(0,0,.012),9,.9]],
	"cabai_rawit":[[Vector3(0,0,-.014),-6,.8],[Vector3(.004,0,-.004),9,.8],[Vector3(-.003,0,.006),-3,.8],[Vector3(0,0,.016),14,.8]],
	"serai":[[Vector3(0,0,-.012),-3,.85],[Vector3(0,0,.012),4,.85]],
	"daun_salam":[[Vector3(0,.0,.0),-30,.8],[Vector3(0,.004,0),-6,.8],[Vector3(0,.008,0),18,.8],[Vector3(0,.012,0),40,.8]],
	"daun_jeruk":[[Vector3(0,.0,.0),-30,.75],[Vector3(0,.004,0),-6,.75],[Vector3(0,.008,0),18,.75],[Vector3(0,.012,0),40,.75]],
	"telur":[[Vector3(-.022,0,0),70,.98],[Vector3(.022,0,.006),110,.98]],
	"udang":[[Vector3(-.035,0,-.022),0,.8],[Vector3(.0,0,-.024),60,.8],[Vector3(.036,0,-.020),110,.8],[Vector3(-.034,0,.024),200,.8],[Vector3(.002,0,.022),150,.8],[Vector3(.036,0,.024),290,.8]],
	"paha":[[Vector3(0,0,-.030),0,.75],[Vector3(.004,0,.030),25,.75]],
	"ayam":[[Vector3(0,0,0),0,.92]],
	"sapi":[[Vector3(0,0,0),0,.92]],
	"giling":[[Vector3(0,0,0),0,2.3],[Vector3(.030,.0,.012),80,2.2],[Vector3(-.030,0,.010),150,2.2],[Vector3(.004,.0,-.026),220,2.2],[Vector3(0,.018,.002),300,2.0]],
	"kangkung":[[Vector3(-.01,0,0),0,.55]], "bayam":[[Vector3(-.01,0,0),0,.62]], "basil":[[Vector3(0,0,0),0,.95]], "daun_ketumbar":[[Vector3(0,0,0),0,.8]],
	"ikan_utuh":[[Vector3(0,0,0),0,.68]], "stroberi":[[Vector3(-.018,0,.008),0,.95],[Vector3(.018,0,.010),120,.95],[Vector3(0,0,-.020),230,.95]],
	"jamur":[[Vector3(-.018,0,.010),0,.85],[Vector3(.020,0,.004),130,.85],[Vector3(0,0,-.022),250,.85]],
	"tahu":[[Vector3(0,0,0),0,1.0]], "spageti":[[Vector3(0,0,0),0,.92]],
	"tepung":[[Vector3(0,0,0),0,.68]], "gula":[[Vector3(0,0,0),0,.68]], "garam":[[Vector3(0,0,0),0,.68]], "merica":[[Vector3(0,0,0),0,.68]], "ketumbar":[[Vector3(0,0,0),0,.68]], "jinten":[[Vector3(0,0,0),0,.68]], "kunyit":[[Vector3(0,0,0),0,.68]], "paprika":[[Vector3(0,0,0),0,.68]],
	"beras":[[Vector3(0,0,0),0,.68]], "beras_merah":[[Vector3(0,0,0),0,.68]], "kedelai":[[Vector3(0,0,0),0,.68]], "kacang_merah":[[Vector3(0,0,0),0,.68]]}
const CLOVES := [[Vector3(-.018,0,.007),30,.95],[Vector3(-.004,0,-.010),-50,.95],[Vector3(.012,0,.009),170,.95],[Vector3(.020,0,-.010),80,.95]]
static var A := {}       # aset -> {state_LODn: Mesh, "mat": ShaderMaterial}
static var P := {}       # potongan berskala
static var info: Dictionary = {}

static func has(id: String) -> bool: return MAP.has(id)
static func has_piece(id: String, f: String) -> bool: return MAP.has(id) and MAP[id].has(f) and MAP[id][f] is Array

static func load_asset(a: String) -> Dictionary:
	if A.has(a): return A[a]
	var out := {}; var d := GLTFDocument.new(); var s := GLTFState.new(); s.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
	var err := d.append_from_buffer(Mk.bytes("ing/ING_%s_01.glb" % a), "", s)
	if err != OK: push_error("aset bahan gagal dimuat: " + a); A[a] = out; return out
	var root := d.generate_scene(s)
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = m.mesh
		for i in mesh.get_surface_count():
			var o = mesh.surface_get_material(i)
			if o is BaseMaterial3D: mesh.surface_set_material(i, _mat(o, out))
		out[String(m.name)] = mesh
	root.free(); A[a] = out; return out

static func _mat(o: BaseMaterial3D, out: Dictionary) -> Material:
	if o.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and o.albedo_texture == null: return Mk.glass(Color(.86, .94, .92, .17)) if o.albedo_color.a < .3 else Mk.mat(Color(o.albedo_color.r, o.albedo_color.g, o.albedo_color.b, .93), .08)
	if o.albedo_texture == null: return Mk.mat(o.albedo_color, .1)
	if out.has("mat"): return out.mat
	var m := ShaderMaterial.new(); m.shader = Mk.food_shader
	for k in {"tint":Color.WHITE, "freq":60.0, "wet":.3, "vari":.05, "tint2":Color(0, 0, 0, 0), "tex":o.albedo_texture, "use_tex":1.0, "cut":.5 if o.transparency != 0 else 0.0}: m.set_shader_parameter(k, {"tint":Color.WHITE, "freq":60.0, "wet":.3, "vari":.05, "tint2":Color(0, 0, 0, 0), "tex":o.albedo_texture, "use_tex":1.0, "cut":.5 if o.transparency != 0 else 0.0}[k])
	if o.roughness_texture: m.set_shader_parameter("orm", o.roughness_texture); m.set_shader_parameter("use_orm", 1.0)
	if o.normal_texture and G.quality() > 0: m.set_shader_parameter("nor", o.normal_texture); m.set_shader_parameter("use_nor", 1.0)
	out.mat = m; return m

static func mesh(id: String, state: String, lod := 0) -> Mesh:
	var a := load_asset(MAP[id].a); return a.get("%s_LOD%d" % [state, lod], a.get(state + "_LOD0"))

static func material(id: String) -> Material: return load_asset(MAP[id].a).get("mat")

static func whole(id: String, peeled := false, lod := 0, open := false) -> Node3D:
	var e: Dictionary = MAP[id]; var st: String = e.q if peeled and e.has("q") else (e.o if open and e.has("o") else e.w); var r := Node3D.new(); var L: Array = SET.get(id, [[Vector3.ZERO, 0, 1.0]])
	if id == "b_putih" and peeled: L = CLOVES
	for q in L:
		var m := MeshInstance3D.new(); m.mesh = mesh(id, st, lod); m.position = q[0]; m.rotation_degrees.y = q[1]; m.scale = Vector3.ONE * q[2]; r.add_child(m)
	return r

static func piece(id: String, f: String) -> Mesh:
	var k := id + "/" + f
	if P.has(k): return P[k]
	var e: Array = MAP[id][f]; var m := mesh(id, e[0], 0); var n := 0
	for i in m.get_surface_count(): n += m.surface_get_array_index_len(i) / 3
	if n > 260: m = mesh(id, e[0], 1)
	if absf(e[1] - 1.0) > .001:
		var am := ArrayMesh.new()
		for i in m.get_surface_count(): var st := SurfaceTool.new(); st.append_from(m, i, Transform3D(Basis.from_scale(Vector3.ONE * e[1]), Vector3.ZERO)); st.commit(am)
		m = am
	P[k] = m; return m

static func piece_mass(id: String, f: String) -> float:
	## massa satu potong dari volume mesh x massa jenis (data/ing_assets.json), sehingga jumlah potongan x massa = massa bahan
	if info.is_empty(): info = JSON.parse_string(FileAccess.get_file_as_string("res://data/ing_assets.json"))
	var e: Array = MAP[id][f]; return maxf(float(info[MAP[id].a][e[0]].g) * pow(e[1], 3.0), .06)
