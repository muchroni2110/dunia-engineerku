extends Node3D
## Pengendali permainan memasak: kamera orang pertama, interaksi, bahan, alat masak, penilaian.
const Vessel := preload("res://scripts/cooking/vessel.gd")
const View := preload("res://scripts/cooking/vessel_view.gd")
const Run := preload("res://scripts/cooking/recipe_run.gd")
const Score := preload("res://scripts/cooking/score.gd")
const Food := preload("res://scripts/ingredients/food.gd")
const Hands := preload("res://scripts/player/hands.gd")
const Orders := preload("res://scripts/restaurant/orders.gd")
const WASH := ["Sayuran","Buah","Bumbu segar"]
const VN := {"pan":"wajan","pot":"panci","oven":"oven"}
const CAMS := {"overview":[Vector3(0,1.62,.5),-20.0,0.0],"board":[Vector3(-.62,1.42,-.2),-55.0,0.0],"pan":[Vector3(.11,1.40,-.17),-49.0,0.0],"pot":[Vector3(.5,1.54,-.2),-50.0,0.0],"sink":[Vector3(-1.75,1.55,-.12),-50.0,0.0],"plate":[Vector3(1.10,1.30,-.24),-55.0,0.0],"oven":[Vector3(.32,1.25,.62),-32.0,0.0],"shelf":[Vector3(0,1.62,.1),-2.0,0.0],"fridge":[Vector3(1.9,1.42,.55),-10.0,0.0]}
var K; var cam: Camera3D; var hands; var hud
var V := {}; var VV := {}; var body := {}
var rec := {}; var run
var hand := {}; var board := {}; var plate: Array = []; var plate_water := 0.0
var tool := ""; var focus := "overview"; var active := "pan"
var used := {}; var forms := {}; var taken := {}; var consumed := {}
var clean := false; var ever_clean := false; var board_raw := false; var cross := false; var unwashed: Array = []; var wiped := false; var evens: Array = []; var garnish := 0; var skips := 0
var speed := 1.0; var stirring := false; var stir_ang := 0.0; var t_real := 0.0; var over := false
var yaw := 0.0; var pitch := 0.0; var look := Vector2.ZERO; var walk := Vector2.ZERO; var cpos := Vector3(0, 1.62, .5); var tpos := cpos
var press := Vector2.ZERO; var drag := false; var down := false
var anim: Tween; var busy := false
var board_node: Node3D; var plate_view; var plate_v; var plate_mesh: Node3D; var burger: Node3D
var stats := {"take":{},"wash":{},"cut":0,"hold":0.0,"boil":0,"orders":0,"sat":[],"scores":[]}
var tips := {}; var orders; var last := {}
var live_shot := false; var sug := {}; var ui_t := 0.0; var vel2 := Vector2.ZERO; var tip2 := Vector2.ZERO

func start(kitchen, h) -> void:
	K = kitchen; hud = h; hud.game = self
	cam = Camera3D.new(); cam.fov = 60; cam.near = .03; cam.far = 30; add_child(cam); cam.current = true
	hands = Hands.new(); add_child(hands); hands.setup()
	for k in ["pan","pot","oven"]: V[k] = Vessel.new(k)
	_cookware()
	board_node = Node3D.new(); add_child(board_node); board_node.position = K.BOARD
	plate_v = Vessel.new("pan")
	var id: String = G.mode.get("r", "")
	if G.mode.t == "resto" or _goal("orders") > 0:
		orders = Orders.new(); orders.begin(int(maxf(_goal("orders"), 3 if G.mode.t == "resto" else 1)), G.mode.get("m", {})); id = orders.current().r
	set_recipe(id); _new_plate(); hud.build(); refresh()
	go_focus("overview"); guide()

func _goal(k: String) -> float:
	for g in G.mode.get("m", {}).get("g", []): if g[0] == k: return float(g[1]) if g.size() > 1 and not g[1] is String else 1.0
	return 0.0

func set_recipe(id: String) -> void:
	rec = Db.recipe(id) if id != "" and id != "free" else {}
	run = Run.new(rec, V) if not rec.is_empty() else null

func _cookware() -> void:
	var pc := {"hitam":Color("1c1d20"),"tembaga":Color("b87545"),"merah":Color("8f2a26")}[G.s.pan] as Color
	var met := .9 if G.s.pan == "tembaga" else .25; var ins: Material = Mk.food(Color("26272a"), 620, .55, .55) if G.s.pan != "tembaga" else Mk.steel(.3)
	var pan := Node3D.new(); pan.position = K.PAN; add_child(pan); body.pan = pan
	Mk.put(pan, Mk.lathe([0,0, .098,0, .108,.003, .128,.022, .146,.052, .149,.056], 56), Mk.mat(pc, .32, met)); Mk.put(pan, Mk.lathe([.149,.056, .1475,.0565, .143,.052, .125,.024, .104,.0055, 0,.005], 56), ins)
	var hd := Node3D.new(); pan.add_child(hd); hd.rotation_degrees.y = 38; hd.position.y = .043
	Mk.put(hd, Mk.loft([[Vector3(0,.0,.135),.014,.005],[Vector3(0,.008,.17),.011,.006],[Vector3(0,.016,.19),.012,.009]], 14), Mk.steel(.25)); Mk.put(hd, Mk.loft([[Vector3(0,.0155,.185),.011,.008],[Vector3(0,.017,.195),.0135,.0105],[Vector3(0,.026,.26),.0125,.0095],[Vector3(0,.031,.32),.0145,.011],[Vector3(0,.031,.345),.012,.009],[Vector3(0,.031,.35),.003,.003]], 16), Mk.mat(Color("19191b"), .5))
	var pot := Node3D.new(); pot.position = K.POT; add_child(pot); body.pot = pot
	Mk.put(pot, Mk.lathe([0,0, .098,0, .106,.004, .108,.012, .108,.128, .112,.131], 48), Mk.steel(.2)); Mk.put(pot, Mk.lathe([.112,.131, .1115,.1325, .105,.129, .105,.012, .1,.006, 0,.005], 48), Mk.steel(.34))
	for s in [-1, 1]:
		var L := []
		for i in 11: var a := PI * i / 10.0; L.append([Vector3(s * (.106 + sin(a) * .034), .104 + sin(a) * .008, cos(a) * .036), .0055, .0045])
		Mk.put(pot, Mk.loft(L, 10), Mk.steel(.2))
	var tray := Node3D.new(); tray.position = Vector3(.32, .41, -.66); add_child(tray); body.oven = tray
	Mk.box(tray, Vector3(.46, .008, .36), Mk.mat(Color("3a3c40"), .45, .6), Vector3(0, .004, 0), .004)
	for k in [["pan", .118, .008], ["pot", .102, .008], ["oven", .15, .009]]:
		var vw := View.new(); body[k[0]].add_child(vw); vw.setup(V[k[0]], k[1], k[2]); VV[k[0]] = vw

func _new_plate() -> void:
	if plate_mesh: plate_mesh.queue_free()
	plate = []; plate_water = 0.0; wiped = false; plate_v.clear(); garnish = 0
	plate_mesh = Node3D.new(); plate_mesh.position = K.PLATE; add_child(plate_mesh)
	var c := {"putih":Color("f5f3ee"),"navy":Color("2a3d5a"),"batu":Color("303134")}[G.s.plate] as Color
	var soup: bool = rec.get("cat", "") == "Sup" or rec.get("id", "") == "ramen"
	var m := Mk.mat(c, .16 if G.s.plate != "batu" else .7)
	if soup: Mk.put(plate_mesh, Mk.lathe([0,.004, .05,.004, .052,0, .058,.0, .06,.006, .09,.022, .112,.052, .116,.068, .1185,.069, .114,.066, .108,.052, .086,.026, .055,.012, 0,.011], 56), m)
	else: Mk.put(plate_mesh, Mk.lathe([0,.003, .07,.003, .072,0, .08,0, .083,.004, .125,.017, .142,.021, .1435,.0225, .141,.023, .122,.0195, .09,.0085, 0,.007], 60), m)
	plate_view = View.new(); plate_mesh.add_child(plate_view); plate_view.setup(plate_v, .092 if not soup else .084, .009 if not soup else .013)

# ---------- bahan & tangan ----------
func item(id: String, g: float) -> Dictionary: return {"id":id,"f":"","g":g,"washed":not Db.ing[id].cat in WASH,"peeled":not Db.ing[id].peel,"even":1.0}

func take(id: String, g := -1.0) -> void:
	if busy: return
	if not hand.is_empty(): stow()
	if g < 0: g = Db.need(rec, id) if not rec.is_empty() and Db.need(rec, id) > 0 else Db.ing[id].gpu * (1.0 if not Db.ing[id].u in ["g","ml"] else 100.0)
	var sp = K.spot("ing", id); var fr: bool = Db.ing[id].st == "f"
	go_focus("fridge" if fr else "shelf", sp.p.x)
	busy = true; hands.set_tool("")
	if fr: Sfx.play("door"); create_tween().tween_property(K.fridge_door, "rotation_degrees:y", 78.0, .35)
	await wait(.32 if not fr else .45)
	hands.pose(0, "flat"); hands.go(0, sp.p + Vector3(.03, .0, .1), Vector3(-10, 15, 0), 11); await wait(.3)
	hands.pose(0, "hold"); Sfx.play("put", .5)
	hand = item(id, g); taken[id] = taken.get(id, 0.0) + g; stats["take"][id] = 1
	show_hand(); busy = false
	if fr: await wait(.35); create_tween().tween_property(K.fridge_door, "rotation_degrees:y", 0.0, .4); Sfx.play("door", .6)
	if Db.ing[id].safe > 0: clean = false; tip("mentah")
	refresh(); guide()

func show_hand() -> void:
	if hand.is_empty(): hands.set_held(null); return
	var n := Node3D.new(); var w: Node3D
	if hand.has("mix"):
		n.add_child(Hands.make_tool("saringan"))
		var pv = _mix_pile(hand.mix); pv.position = Vector3(0, -.03, -.195); n.add_child(pv); hands.set_held(n, false); return
	var sh: String = Db.ing[hand.id].shape
	if hand.f == "" and (sh == "bottle" or not sh in ["powder","ricebowl","noodle","sprout","mince","dough"]) and not hand.get("bowl", false):
		w = Food.whole(hand.id, hand.peeled and Db.ing[hand.id].peel); n.add_child(w)
	else:
		Food.bowl(n, .058); w = Food.pile(hand.id, hand.f, hand.g, .043) if hand.f != "" or sh != "ricebowl" else Food.whole(hand.id); w.position.y = .008
		if hand.f == "" and sh == "ricebowl": w.scale = Vector3.ONE * .7
		n.add_child(w)
	hands.set_held(n)

func _mix_pile(mix: Array) -> Node3D:
	var n := Node3D.new(); var i := 0
	for b in mix.slice(0, 4): var p := Food.pile(b.id, b.f, b.g, .04, b); p.position = Vector3((i % 2) * .02 - .01, i * .006, 0); n.add_child(p); i += 1
	return n

func free_bowl() -> int:
	for i in K.bowls.size(): if K.bowls[i].it.is_empty(): return i
	return -1

func stow(i := -1) -> void:
	if hand.is_empty(): return
	if i < 0: i = free_bowl()
	if i < 0: toast("Meja penuh. Pakai dulu bahan yang ada di mangkuk."); return
	var it := hand; hand = {}; K.bowls[i].it = it; _bowl_view(i); show_hand(); hands.pose(0, "idle"); Sfx.play("put"); refresh()

func _bowl_view(i: int) -> void:
	var n: Node3D = K.bowls[i].n; for c in n.get_children(): c.queue_free()
	var it: Dictionary = K.bowls[i].it; n.visible = not it.is_empty()
	if it.is_empty(): return
	if not it.has("mix") and it.f == "" and Db.ing[it.id].shape == "bottle": n.add_child(Food.whole(it.id)); return
	Food.bowl(n, .066)
	var p: Node3D
	if it.has("mix"): p = _mix_pile(it.mix)
	elif it.f == "" and not Db.ing[it.id].shape in ["powder","noodle","sprout"]: p = Food.whole(it.id, it.peeled and Db.ing[it.id].peel); p.scale = Vector3.ONE * minf(1.0, .1 / maxf(.05, _size(p)))
	else: p = Food.pile(it.id, it.f, it.g, .05)
	p.position.y = .008; n.add_child(p)

func _size(n: Node3D) -> float:
	var m := 0.0
	for c in n.get_children(): if c is MeshInstance3D: var a: AABB = c.transform * c.mesh.get_aabb(); m = maxf(m, maxf(a.size.x, a.size.z) + Vector2(c.position.x, c.position.z).length())
	return m

func grab_bowl(i: int) -> void:
	if not hand.is_empty(): stow()
	hand = K.bowls[i].it; K.bowls[i].it = {}
	if not hand.has("mix"): hand.bowl = true
	hands.set_tool(""); hands.go(0, K.bowls[i].n.position + Vector3(.03, .1, .1), Vector3.ZERO, 14); _bowl_view(i); show_hand(); hands.pose(0, "bowl"); Sfx.play("put", .6); refresh(); guide()

func find_item(id: String) -> Dictionary:
	if hand.get("id", "") == id: return {"w":"hand","it":hand}
	if board.get("id", "") == id: return {"w":"board","it":board}
	for i in K.bowls.size(): if K.bowls[i].it.get("id", "") == id: return {"w":"bowl","i":i,"it":K.bowls[i].it}
	return {}

func wash() -> void:
	if busy: return
	busy = true; go_focus("sink"); await wait(.35); K.water_jet.visible = true; Sfx.loop("water", .5)
	hands.set_tool(""); hands.pose(1, "flat"); hands.pose(0, "flat" if hand.is_empty() else "hold")
	for i in 5:
		hands.go(0, K.SINK + Vector3(.05 + .015 * sin(i * 2.0), .12, -.12), Vector3(-10, 30 + i * 8 % 20, 20), 14); hands.go(1, K.SINK + Vector3(-.045, .11 + .012 * (i % 2), -.12), Vector3(-10, -35, -20), 14); await wait(.2)
	K.water_jet.visible = false; Sfx.loop("water", 0)
	if hand.is_empty(): clean = true; ever_clean = true; board_raw = false; stats.hands = 1; toast("Tangan, pisau, dan talenan bersih.")
	else: hand.washed = true; stats["wash"][hand.id] = 1; toast(Db.ing[hand.id].n + " sudah dicuci bersih.")
	hands.pose(1, "idle"); busy = false; refresh(); guide()

# ---------- talenan ----------
func to_board() -> void:
	if not board.is_empty():
		var b := board; board = {}; var h := hand; hand = b; stow(); hand = h
	board = hand; hand = {}; show_hand(); hands.pose(0, "idle"); Sfx.play("put")
	var raw: bool = Db.ing[board.id].safe > 0.0
	if board_raw and not raw: cross = true; toast("Awas: talenan bekas daging mentah. Seharusnya dicuci dulu.")
	if raw: board_raw = true; clean = false
	if raw and board.id == "telur": board_raw = false
	_board_view(); go_focus("board"); refresh()

func _board_view() -> void:
	for c in board_node.get_children(): c.queue_free()
	if board.is_empty(): return
	var pr: float = board.get("prog", 0.0); var d: Dictionary = Db.ing[board.id]
	if board.f != "":
		if board.f == "e" or d.k in ["o"]: Food.bowl(board_node, .07)
		var p := Food.pile(board.id, board.f, board.g, .062); p.position.y = .009 if board.f == "e" else 0.0; board_node.add_child(p); return
	if pr < .99:
		var w := Food.whole(board.id, board.peeled and d.peel); board_node.add_child(w); w.position = Vector3(-.045 - pr * .03, 0, -.02)
		if pr > 0: w.scale = Vector3(1.0 - pr * .92, 1.0 - pr * .1, 1.0 - pr * .1)
	if pr > 0:
		var q := Food.pile(board.id, board.cf, maxf(board.g * pr, .5), .055); q.position = Vector3(.06, 0, -.03); board_node.add_child(q)

func peel() -> void:
	if busy or board.is_empty(): return
	busy = true; hands.set_tool("pengupas"); hands.pose(0, "grip"); hands.pose(1, "claw")
	for i in 4:
		hands.go(1, K.BOARD + Vector3(-.13, .055, .02), Vector3(-15, -55, 0), 14); hands.go_tip(K.BOARD + Vector3(-.09, .035, .01 * i - .02), Vector3(-15, -25, 25), 16); await wait(.11)
		hands.go_tip(K.BOARD + Vector3(.02, .035, .01 * i - .02), Vector3(-15, -25, 25), 16); Sfx.play("grind", .35); await wait(.13)
	board.peeled = true; hands.go(1, idle_pos(1)); hands.pose(1, "idle"); _board_view(); busy = false; refresh()

func choose_form(f: String) -> void:
	if board.is_empty(): return
	if f == "b":
		var lack: Array = []
		for q in ["tepung","telur","panko"]: if find_item(q).get("w", "") != "bowl": lack.append(Db.ing[q].n.to_lower())
		if lack.size() > 0: toast("Siapkan dulu di mangkuk: " + ", ".join(lack) + "."); return
	board.cf = f; board.prog = 0.0; board.times = []; refresh()

func chop() -> void:
	if board.is_empty() or not board.has("cf") or busy: return
	var f: String = board.cf; var n: int = Db.STROKES[f]; var knife: bool = f in ["i","d","c","p","k","g"]
	board.times.append(t_real); board.prog = minf(1.0, board.prog + 1.0 / n)
	hands.set_tool("pisau" if knife else ""); hands.pose(0, "grip" if knife else "flat"); hands.pose(1, "claw" if f != "e" else "pinch")
	var x: float = -.02 + .02 * sin(board.prog * 9.0)
	hands.go(1, K.BOARD + Vector3(-.15 - board.prog * .02, .058, .03), Vector3(-18, -50, 8), 14)
	if anim: anim.kill()
	anim = create_tween()
	if knife:
		hands.go_tip(K.BOARD + Vector3(x, .05, .0), Vector3(6, -30, 4), 30)
		anim.tween_callback(func(): hands.go_tip(K.BOARD + Vector3(x, .002, .0), Vector3(-4, -30, 6), 42)).set_delay(.05)
	else:
		hands.go(0, K.BOARD + Vector3(.06, .11, .03), Vector3(-20, 25, 0), 24); anim.tween_callback(func(): hands.go(0, K.BOARD + Vector3(.03, .06, .03), Vector3(-15, 25, 0), 24)).set_delay(.06)
	anim.tween_callback(func():
		Sfx.play({"h":"grind","e":"crack","b":"put","t":"put","r":"grind"}.get(f, "chop"), .8); _board_view()).set_delay(.04)
	if board.prog >= .999: _cut_done(f)
	else: hud.quick()

func _cut_done(f: String) -> void:
	busy = true; var ts: Array = board.times; var ev := 1.0
	if ts.size() >= 4 and f in ["i","d","c","k","p"]:
		var a := []; var s := 0.0
		for i in range(1, ts.size()): a.append(ts[i] - ts[i - 1]); s += a[-1]
		var m := s / a.size(); var v := 0.0
		for x in a: v += absf(x - m)
		ev = clampf(1.08 - v / a.size() / maxf(m, .05) * 1.1, .35, 1.0)
	await wait(.25)
	board.f = f; board.even = ev; evens.append(ev); stats.cut += 1; board.erase("cf"); board.erase("prog")
	if f == "b":
		for q in ["tepung","telur","panko"]:
			var w = find_item(q); consumed[q] = 1; used[q] = used.get(q, 0.0) + w.it.g; K.bowls[w.i].it = {}; _bowl_view(w.i)
	if ts.size() >= 4 and f in ["i","d","c","k","p"]: toast("Potongan seragam %d%%" % int(ev * 100) + (". Rapi!" if ev >= .85 else ". Coba ketuk dengan tempo tetap."))
	if ev >= .9 and ts.size() >= 4 and G.achieve("pisau"): toast("Lencana: Tangan stabil")
	hands.set_tool(""); hands.pose(0, "idle"); hands.pose(1, "idle"); hands.go(1, idle_pos(1)); _board_view(); busy = false; refresh()

func from_board() -> void:
	if board.is_empty(): return
	if board.has("cf"): board.erase("cf"); board.erase("prog")
	if not hand.is_empty(): stow()
	hand = board; hand.bowl = true; board = {}; _board_view(); hands.set_tool(""); hands.pose(0, "bowl"); show_hand(); Sfx.play("put"); refresh(); guide()

# ---------- alat masak ----------
func to_vessel(k: String) -> void:
	if hand.is_empty() or busy: return
	busy = true; active = k; go_focus(k); if k == "oven": _oven_door(true)
	await wait(.3)
	var p: Vector3 = body[k].position + Vector3(.03, .2, .08) if k != "oven" else Vector3(.34, .56, -.4)
	hands.go(0, p + Vector3(.1, .02, .05), Vector3(-5, 10, 0), 11); await wait(.2); hands.tilt = 78; await wait(.24)
	var it := hand; hand = {}; hands.set_held(null)
	var liquid: bool = not it.has("mix") and Db.ing[it.id].k in ["w","l","o"]
	Sfx.play("pour" if liquid else "put", .8)
	if not it.has("mix"):
		used[it.id] = used.get(it.id, 0.0) + it.g; if it.f != "": forms[it.id] = it.f
		if not it.washed and not Db.ing[it.id].n in unwashed: unwashed.append(Db.ing[it.id].n)
		if V[k].T > 130 and not liquid: Sfx.play("pour", .5)
	V[k].add(it); VV[k].sync(); hands.pose(0, "idle"); busy = false
	if k == "oven": await wait(.2); _oven_door(false)
	refresh(); guide()

func _oven_door(o: bool) -> void:
	Sfx.play("door"); create_tween().tween_property(K.oven_door, "rotation_degrees:x", 82.0 if o else 0.0, .3)
	var tw := create_tween(); tw.tween_property(body.oven, "position:z", -.46 if o else -.66, .3)

func strain() -> void:
	if not hand.is_empty(): stow()
	var m: Dictionary = V[active].take_solids()
	if m.is_empty(): toast("Tidak ada bahan padat untuk diangkat."); return
	hand = m; hands.set_tool(""); VV[active].sync(); hands.go(0, body[active].position + Vector3(.05, .2, .2)); show_hand(); hands.pose(0, "grip"); Sfx.play("water" if V[active].water > 50 else "put", .3); refresh(); guide()

func serve() -> void:
	if busy: return
	var v = V[active]
	if v.batches.is_empty() and v.water < 5: toast("Alat masak masih kosong."); return
	busy = true; var it: Dictionary = v.take_all(); VV[active].sync()
	if active == "oven": _oven_door(true)
	await wait(.25); go_focus("plate"); Sfx.play("plate"); await wait(.4)
	for b in it.mix:
		if b.d.k == "o" and b.g > 20: b.raw *= 15.0 / b.g; b.g = 15.0
		plate.append(b)
	plate_water += it.water; plate_v.batches = plate; plate_v.water = plate_water; plate_v.oil = minf(it.oil, 12.0); plate_v.T = 70; plate_view.sync(); _burger()
	if active == "oven": _oven_door(false)
	busy = false; refresh()

func to_plate() -> void:
	if hand.is_empty(): return
	go_focus("plate"); var it := hand; hand = {}; show_hand(); hands.pose(0, "idle"); Sfx.play("plate", .6)
	if it.has("mix"): plate.append_array(it.mix)
	else:
		var d: Dictionary = Db.ing[it.id]; used[it.id] = used.get(it.id, 0.0) + it.g; if it.f != "": forms[it.id] = it.f
		if not it.washed and not d.n in unwashed: unwashed.append(d.n)
		if d.k == "w": plate_water += it.g
		else: plate.append({"id":it.id,"f":it.f,"g":it.g,"raw":it.g,"T":22.0,"Tm":22.0,"c":0.0,"b":0.0,"m":1.0,"over":0.0,"even":it.even,"d":d}); garnish += 1
	plate_v.batches = plate; plate_v.water = plate_water; plate_view.sync(); _burger(); refresh(); guide()

func _burger() -> void:
	var has := {}; for b in plate: has[b.id] = b
	if burger: burger.queue_free(); burger = null
	plate_view.visible = true
	if not has.has("roti"): return
	plate_view.visible = false; burger = Node3D.new(); plate_mesh.add_child(burger); burger.position.y = .008
	for s in [-1, 1]:
		var g := Node3D.new(); g.position.x = s * .058; g.scale = Vector3.ONE * .98; burger.add_child(g); var y := .0
		Mk.put(g, Mk.lathe([0,0, .04,0, .048,.006, .048,.012, .042,.015, 0,.015], 30), Mk.food(Color("d9a25a"), 30, .3, .14)); y = .016
		if has.has("selada"): for i in 5: Mk.put(g, Mk.leaf(.05, .05, .2, .3), Mk.food(Color("86bd4a"), 35, .5, .3), Vector3(0, y + .002, 0), Vector3(4, i * 72, 0))
		if has.has("giling"): Mk.put(g, Food.piece("giling", "t"), Mk.food(Food.color(has.giling), 90, .7, .3), Vector3(0, y + .004, 0)); y += .024
		if has.has("keju"): Mk.box(g, Vector3(.082, .003, .082), Mk.food(Color("f0b73c"), 20, .8, .04), Vector3(0, y + .001, 0), .001, Vector3(0, 20, 0)); y += .003
		if has.has("tomat"): for i in 2: Mk.put(g, Food.piece("tomat", "i"), Mk.food(Color("c8321e"), 90, 1, .15), Vector3(i * .034 - .017, y + .001, 0)); y += .0045
		var tb := Food.bun(); tb.get_child(0).visible = false; tb.position.y = y - .019; g.add_child(tb)

func wipe() -> void:
	busy = true; hands.pose(0, "flat"); hands.set_tool("")
	for i in 9: var a := i * .75; hands.go(0, K.PLATE + Vector3(cos(a) * .13 + .02, .05, sin(a) * .11 + .07), Vector3(-20, 0, 0), 16); await wait(.07)
	wiped = true; busy = false; hands.pose(0, "idle"); Sfx.play("plate", .4); refresh()

func finish() -> void:
	if over or plate.is_empty(): return
	var ev := 1.0
	if evens.size() > 0: ev = 0.0; for e in evens: ev += e / evens.size()
	var sk := 0
	if run: sk = clampi(run.steps.size() - run.i, 0, 9)
	var smk := 0.0; var em := 0.0
	for k in V: smk += V[k].smoke_time; em = maxf(em, V[k].emul)
	var r = Score.rate(rec, {"plate":plate,"water":plate_water,"had":used,"forms":forms,"wiped":wiped,"garnish":garnish,"cross":cross,"even":ev,"smoke":smk,"hands":ever_clean,"unwashed":unwashed,"skips":sk})
	var tk := 0.0; var us := 0.0
	for id in taken: if not Db.ing[id].k in ["w"]: tk += taken[id]; us += minf(used.get(id, 0.0), taken[id])
	r.waste = (1.0 - us / maxf(tk, 1.0)) * 100.0; r.emul = em; r.time = t_real; last = r
	G.s.dishes += 1; var nm: String = rec.get("n", "Kreasi bebas")
	G.s.hist.push_front({"n":nm,"s":int(r.total),"d":G.today()}); G.s.hist = G.s.hist.slice(0, 20)
	if not rec.is_empty(): G.s.best[rec.id] = maxf(G.s.best.get(rec.id, 0), r.total)
	r.xp = int(r.total * .6) + 10; r.coins = int(r.total * .25); r.ach = []
	for c in [["masak1", true], ["bintang5", r.stars >= 5], ["masak10", G.s.dishes >= 10], ["rendang", rec.get("id", "") == "rendang" and r.total >= 85]]: if c[1] and G.achieve(c[0]): r.ach.append(G.ACH[c[0]][0])
	stats.scores.append(r.total); stats.dish = 1
	if orders:
		var sat = orders.serve(r.total); stats.orders += 1; stats.sat.append(sat); G.s.orders += 1; r.sat = sat
		if G.s.orders >= 10 and G.achieve("resto"): r.ach.append(G.ACH.resto[0])
		G.gain(r.xp, r.coins + int(sat * .3)); G.save()
		if orders.left() > 0: toast("Pesanan selesai. Kepuasan pelanggan %d%%." % int(sat)); reset_dish(); set_recipe(orders.current().r); _new_plate(); hud.build(); refresh(); go_focus("overview"); return
	else: G.gain(r.xp, r.coins)
	complete(r)

func reset_dish() -> void:
	for k in V: V[k].clear(); V[k].level = 0; VV[k].sync()
	used = {}; forms = {}; unwashed = []; evens = []; cross = false; consumed = {}

func check_goals(r: Dictionary) -> Array:
	var out: Array = []
	for g in G.mode.get("m", {}).get("g", []):
		var ok := false; var t := ""; var a = g[1] if g.size() > 1 else 0
		match g[0]:
			"hands": ok = stats.has("hands"); t = "Cuci tangan"
			"take": ok = stats["take"].size() >= a; t = "Ambil %d bahan (%d)" % [a, stats["take"].size()]
			"wash": ok = stats["wash"].size() >= a; t = "Cuci %d bahan (%d)" % [a, stats["wash"].size()]
			"cut": ok = stats.cut >= a; t = "Potong %d bahan (%d)" % [a, stats.cut]
			"even":
				var m := 0.0
				for e in evens: m += e / evens.size()
				ok = evens.size() > 0 and m * 100 >= a; t = "Keseragaman %d%% (%d%%)" % [a, int(m * 100)]
			"dish": ok = stats.has("dish"); t = "Sajikan hidangan"
			"score": ok = r.get("total", 0) >= a; t = "Nilai minimal %d" % a
			"stars": ok = r.get("stars", 0) >= a; t = "Minimal %d bintang" % a
			"cat": ok = r.has("s") and r.s[a] >= g[2]; t = "%s minimal %d" % [Score.CATS[a], g[2]]
			"allcat":
				ok = r.has("s"); t = "Semua kategori minimal %d" % a
				if ok: for x in r.s: if x < a: ok = false
			"core":
				t = "Suhu inti puncak %s %d–%d°C" % [Db.ing[a].n.to_lower(), g[2], g[3]]
				for b in plate: if b.id == a and b.Tm >= g[2] and b.Tm <= g[3]: ok = true
			"hold": ok = stats.hold >= g[4]; t = "Tahan %s %d–%d°C (%d/%d dtk)" % [VN[a], g[2], g[3], int(stats.hold), g[4]]
			"emul": ok = r.get("emul", 0.0) >= 1.0; t = "Aduk mentega dan air dengan api kecil"
			"orders": ok = stats.orders >= a; t = "Layani %d pesanan (%d)" % [a, stats.orders]
			"sat":
				var m2 := 0.0
				for e in stats.sat: m2 += e / stats.sat.size()
				ok = m2 >= a; t = "Kepuasan rata-rata %d%%" % a
			"minscore": ok = stats.scores.size() > 0 and stats.scores.min() >= a; t = "Setiap hidangan minimal %d" % a
			"waste": ok = r.has("waste") and r.waste <= a; t = "Sisa bahan di bawah %d%%" % a
			"time": ok = r.has("time") and r.time <= a; t = "Selesai dalam %d menit" % int(a / 60)
			"must":
				ok = true; var nn: Array = []
				for i in range(1, g.size()): nn.append(Db.ing[g[i]].n.to_lower()); if not used.has(g[i]): ok = false
				t = "Pakai " + ", ".join(nn)
			"saved": ok = stats.has("saved"); t = "Simpan sebagai resep pribadi"
		out.append([t, ok])
	return out

func complete(r: Dictionary) -> void:
	over = true; Sfx.quiet(); Sfx.play("ding")
	var goals := check_goals(r); var all := true
	for g in goals: if not g[1]: all = false
	r.goals = goals; r.win = all and goals.size() > 0
	award(r); hud.results(r)

func award(r: Dictionary) -> void:
	var m: Dictionary = G.mode.get("m", {})
	if r.win and not m.is_empty():
		var first: bool = not G.s.done.has(m.id) if m.id != "daily" else G.s.daily != G.today()
		if m.id == "daily": G.s.daily = G.today()
		else: G.s.done[m.id] = maxf(G.s.done.get(m.id, 0), r.get("stars", 3))
		if first: G.gain(m.xp, m.c); r.bonus = [m.xp, m.c]
		var n := 0
		for q in Db.chapters[0].m: if G.s.done.has(q.id): n += 1
		if n == Db.chapters[0].m.size() and G.achieve("bab1"): r.ach = r.get("ach", []) + [G.ACH.bab1[0]]
	G.save()

func save_custom(nm: String) -> void:
	var ing: Array = []; var st: Array = []; var g: Array = []
	for id in used: ing.append([id, snappedf(used[id], .1), forms.get(id, "")])
	for k in ["pot","oven","pan"]:
		var ids: Array = []
		for id in V[k].had: if used.has(id): ids.append(id)
		if ids.size() > 0: st.append("add %s %s" % [k, ",".join(ids)])
	for b in plate:
		var inv := false
		for k in V: if V[k].had.has(b.id): inv = true
		if not inv: g.append(b.id)
	st.append("plate"); if g.size() > 0: st.append("garnish " + ",".join(g))
	G.s.custom.append({"id":"c%d" % Time.get_ticks_usec(),"n":nm,"o":"Resep pribadi","cat":"Kreasi","por":2,"prep":10,"cook":15,"lv":1,"eq":"Sesuai kebutuhan","ing":ing,"st":st,"safe":"Pastikan protein matang sesuai suhu aman.","serve":"","res":"","var":"","best":int(last.get("total", 0))})
	stats.saved = 1; G.achieve("kreator"); G.save()

# ---------- panduan ----------
func _suggest_task() -> Dictionary:
	## panduan untuk misi tanpa resep (cuci, ambil, potong, kontrol suhu) dan masak bebas
	var need := {}
	for g in G.mode.get("m", {}).get("g", []): need[g[0]] = g
	if hand.is_empty() and not ever_clean and (need.has("hands") or need.is_empty() or rec.is_empty() and need.has("cut")): return {"act":"wash"}
	if need.has("cut"):
		if not hand.is_empty(): return {"act":"wash" if not hand.washed else ("to_board" if hand.f == "" and Db.ing[hand.id].forms != "" else "store")}
		if not board.is_empty():
			if board.has("cf"): return {"act":"chop"}
			if board.f != "": return {"act":"from_board"}
			return {"act":"peel"} if not board.peeled else {"act":"form_" + Db.ing[board.id].forms[0]}
	if not hand.is_empty(): return {"act":"wash" if need.has("wash") and not hand.washed else "store"}
	if need.has("hold"): return {"act":"heat","v":need.hold[1]}
	if need.has("take") or need.has("wash") or need.has("cut"): return {"act":"shelf"}
	if plate.size() > 0: return {"act":"wipe" if not wiped else "finish"}
	return {"act":""}

func suggest() -> Dictionary:
	if rec.is_empty(): return _suggest_task()
	if run == null or run.done(): return {"act":"wipe" if not wiped and plate.size() > 0 else ("finish" if plate.size() > 0 else "")}
	var s: Dictionary = run.steps[run.i]
	if hand.has("mix"):
		if s.a == "add": return {"act":"to_" + s.v}
		return {"act":"store"}
	if not hand.is_empty():
		var it := hand; var need: String = Db.form_of(rec, it.id)
		if not it.washed: return {"act":"wash"}
		if need != "" and it.f != need and it.f == "": return {"act":"to_board"} if not (board_raw and Db.ing[it.id].safe <= 0) else {"act":"store"}
		if s.a == "add" and it.id in s.ids: return {"act":"to_" + s.v}
		if s.a in ["garnish"] and it.id in s.ids: return {"act":"to_plate"}
		return {"act":"store"}
	if not board.is_empty():
		var nf: String = Db.form_of(rec, board.id)
		if board.has("cf"): return {"act":"chop"}
		if board.f == nf or nf == "": return {"act":"from_board"}
		if not board.peeled: return {"act":"peel"}
		if nf == "b": for q in ["tepung","telur","panko"]: if find_item(q).is_empty(): return {"act":"row","row":q}
		return {"act":"form_" + nf}
	if not clean and (not ever_clean or board_raw): return {"act":"wash"}
	match s.a:
		"prep":
			for x in rec.ing: if not ready(x[0]): return {"act":"row","row":x[0]}
		"add":
			for id in s.ids:
				if V[s.v].had.has(id): continue
				for k in V: if k != s.v and not V[k].find(id).is_empty(): return {"act":"strain","v":k}
				return {"act":"row","row":id}
		"garnish":
			for id in s.ids: if not used.has(id): return {"act":"row","row":id}
		"heat","boil","reduce": return {"act":"heat","v":s.v}
		"cook","emul": return {"act":"stir","v":s.v}
		"plate": return {"act":"serve","v":_main_vessel()}
	return {"act":""}

func _main_vessel() -> String:
	if V.oven.solids() > 5: return "oven"
	return "pan" if V.pan.solids() > 5 and (V.pan.solids() >= V.pot.solids() or V.pot.solids() < 20) else "pot"

func ready(id: String) -> bool:
	if used.has(id) or consumed.has(id): return true
	var need: String = Db.form_of(rec, id); var w := find_item(id)
	if need == "" and Db.ing[id].st in ["j","b"]: return true
	if w.is_empty() or w.w != "bowl": return false
	return w.it.f == need and w.it.washed

func fetch(id: String) -> void:
	## dari panel resep: ambil bahan dari mana pun ia berada
	if busy: return
	var w := find_item(id)
	if w.is_empty(): take(id)
	elif w.w == "bowl": grab_bowl(w.i)
	elif w.w == "board": go_focus("board")

func guide() -> void:
	sug = suggest(); var a: String = sug.act
	if a == "to_board" or a in ["chop","from_board","peel"] or a.begins_with("form_"): go_focus("board")
	elif a.begins_with("to_") and a.substr(3) in V: active = a.substr(3); go_focus(active)
	elif a in ["heat","stir","strain"] and hand.is_empty(): active = sug.v; go_focus(active)
	elif a == "row": go_focus("overview")
	elif a == "shelf": go_focus("shelf")
	hud.quick()

func actions() -> Array:
	## daftar tombol kontekstual [id, label, ikon]
	var A: Array = []; var s: String = sug.get("act", "")
	if hand.has("mix"): A = [["to_pan","Ke wajan","utensils"],["to_pot","Ke panci","cooking-pot"],["to_plate","Ke piring","soup"],["store","Taruh","hand"]]
	elif not hand.is_empty():
		var d: Dictionary = Db.ing[hand.id]
		if not hand.washed: A.append(["wash","Cuci","droplets"])
		if d.forms != "" and hand.f == "": A.append(["to_board","Talenan","slice"])
		A.append_array([["to_pan","Ke wajan","utensils"],["to_pot","Ke panci","cooking-pot"]])
		if focus == "oven" or s == "to_oven" or hand.id == "adonan" or rec.get("eq", "").begins_with("Oven"): A.append(["to_oven","Ke oven","flame"])
		if plate.size() > 0 or s == "to_plate": A.append(["to_plate","Ke piring","soup"])
		A.append(["store","Taruh","hand"])
	elif focus == "board" and not board.is_empty():
		if board.has("cf"): A = [["chop","Potong" if board.cf in ["i","d","c","p","k"] else Db.FORMS[board.cf],"slice"]]
		elif board.f == "":
			if not board.peeled: A.append(["peel","Kupas","slice"])
			else: for f in Db.ing[board.id].forms: A.append(["form_" + f, Db.FORMS[f], "slice"])
		A.append(["from_board","Ambil","hand"])
	elif focus in V:
		if focus != "oven": A.append(["stir","Aduk","soup"])
		A.append(["speed","Waktu 4×" if speed == 1.0 else "Waktu 1×","fast-forward"])
		if focus != "oven": A.append(["strain","Saring","droplets"])
		A.append(["serve","Sajikan","utensils"])
	elif focus == "plate":
		if plate.size() > 0: A = [["wipe","Lap piring","sparkles"],["finish","Selesai","check"]] if not wiped else [["finish","Selesai","check"]]
	else: A.append(["wash","Cuci tangan","droplets"])
	if hand.is_empty() and s == "wash" and focus != "sink" and A.all(func(x): return x[0] != "wash"): A.push_front(["wash","Cuci tangan","droplets"])
	return A.slice(0, 7)

func act(id: String, dn := true) -> void:
	if id == "stir": stirring = dn and focus in ["pan","pot"]; if stirring: tip_once_stir()
	if not dn or over: return
	if busy and not id in ["chop","speed"]: return
	match id:
		"wash": wash()
		"to_board": to_board()
		"store": stow(); guide()
		"to_pan","to_pot","to_oven": to_vessel(id.substr(3))
		"to_plate": to_plate()
		"peel": await peel(); guide()
		"chop": chop()
		"from_board": from_board()
		"strain": strain()
		"serve": await serve(); guide()
		"wipe": await wipe(); guide()
		"finish": finish()
		"speed": speed = 4.0 if speed == 1.0 else 1.0; refresh()
		_: if id.begins_with("form_"): choose_form(id.substr(5))

func tip_once_stir() -> void: hands.set_tool("spatula"); hands.pose(0, "grip"); tool = "spatula"

func set_level(k: String, l: float) -> void:
	V[k].level = clampf(l, 0, 6); Sfx.play("click"); refresh()

func select_tool(i: int) -> void:
	match i:
		0: go_focus("board")
		1: active = "pan"; go_focus("pan")
		2: active = "pot"; go_focus("pot")
		3: active = "oven"; go_focus("oven")
		4: go_focus("sink")
		5: go_focus("plate")
		6: go_focus("shelf")
		7: go_focus("fridge")
	refresh()

func tap(pos: Vector2) -> void:
	if busy or over: return
	var s: Dictionary = K.pick(cam.project_ray_origin(pos), cam.project_ray_normal(pos))
	if s.is_empty(): return
	match s.t:
		"ing": hud.qty(s.id)
		"bowl":
			if hand.is_empty() and not K.bowls[s.i].it.is_empty(): grab_bowl(s.i)
			elif not hand.is_empty() and K.bowls[s.i].it.is_empty(): stow(s.i)
		"board":
			if not hand.is_empty() and not hand.has("mix") and hand.f == "" and Db.ing[hand.id].forms != "": to_board()
			else: go_focus("board")
		"pan","pot","oven":
			if not hand.is_empty(): to_vessel(s.t)
			else: active = s.t; go_focus(s.t)
		"sink":
			if focus == "sink": wash()
			else: go_focus("sink")
		"plate":
			if not hand.is_empty() and (plate.size() > 0 or hand.has("mix")): to_plate()
			else: go_focus("plate")
	refresh()

# ---------- kamera & loop ----------
func go_focus(f: String, x := 99.0) -> void:
	focus = f; var c: Array = CAMS[f]; tpos = c[0]; if x < 90.0 and f == "shelf": tpos.x = clampf(x, -1.1, 1.3)
	if f == "shelf" and x < 90.0: pass
	pitch = c[1]; yaw = c[2]; look = Vector2.ZERO; walk = Vector2.ZERO; stirring = false
	if f in ["pan","pot","oven"]: active = f
	if not busy: refresh()

func _unhandled_input(e: InputEvent) -> void:
	if over: return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: down = true; drag = false; press = e.position
		elif down: down = false; if not drag: tap(e.position)
	elif e is InputEventMouseMotion and down:
		if not drag and e.position.distance_to(press) > 10: drag = true
		if drag: look += e.relative * .14 * G.s.sens; look.x = clampf(look.x, -200, 200); look.y = clampf(look.y, -55 - pitch * .0, 70)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.keycode
		if k >= KEY_1 and k <= KEY_8: select_tool(k - KEY_1)
		elif k == KEY_Q: go_focus("overview")
		elif k == KEY_BRACKETLEFT or k == KEY_MINUS: set_level(active, V[active].level - 1)
		elif k == KEY_BRACKETRIGHT or k == KEY_EQUAL: set_level(active, V[active].level + 1)
		else:
			var i := [KEY_E, KEY_F, KEY_R, KEY_T, KEY_G].find(k); var A := actions()
			if i >= 0 and i < A.size(): act(A[i][0], true)
	elif e is InputEventKey and not e.pressed: if stirring: act("stir", false)

func idle_pos(i: int) -> Vector3: return cam.global_position + cam.global_basis * Vector3(.17 if i == 0 else -.17, -.2, -.38)

func wait(t: float) -> Signal: return get_tree().create_timer(t).timeout

func toast(t: String) -> void: hud.toast(t)

func tip(k: String) -> void:
	const T := {"harum":["Kenapa bawang jadi harum?","Panas memecah sel bawang dan mengubah senyawa sulfur tajam menjadi aroma manis dan gurih."],"protein":["Kenapa daging berubah warna?","Mioglobin dan protein lain berubah bentuk saat panas. Sekitar 60–70°C warnanya bergeser dari merah ke cokelat."],"didih":["Kenapa air mendidih?","Pada 100°C tekanan uap air menyamai tekanan udara, jadi gelembung uap terbentuk di seluruh air. Api lebih besar tidak membuat air lebih panas."],"pati":["Apa yang terjadi pada pati?","Mulai sekitar 60–70°C butir pati menyerap air dan mengembang. Itu sebabnya nasi dan mi jadi lunak."],"maillard":["Reaksi Maillard","Di atas kira-kira 140°C, asam amino dan gula membentuk warna cokelat dan aroma panggang."],"asap":["Titik asap minyak","Minyak goreng umum mulai berasap di sekitar 220–230°C. Mentega jauh lebih rendah, sekitar 175°C."],"emulsi":["Apa itu emulsi?","Mengaduk memecah lemak jadi butiran kecil yang tersebar di air. Kalau terlalu panas, keduanya terpisah lagi."],"mentah":["Aman dengan bahan mentah","Jangan mencuci ayam mentah. Cipratannya menyebarkan bakteri. Cuci tangan, pisau, dan talenan setelah memotongnya."]}
	if k == "" or tips.has(k) or k in G.s.tips: return
	tips[k] = 1; G.s.tips.append(k); hud.science(T[k][0], T[k][1])

func refresh() -> void:
	sug = suggest()
	if hud: hud.update()

func _process(dt: float) -> void:
	dt = minf(dt, .1)
	if not hud or cam == null: return
	if not over: t_real += dt
	# kamera
	if walk.length() > .05:
		var m := Basis(Vector3.UP, deg_to_rad(yaw - look.x)) * Vector3(walk.x, 0, walk.y) * dt * 1.5; tpos += m; tpos.x = clampf(tpos.x, -2.2, 2.2); tpos.z = clampf(tpos.z, -.18, 1.9); tpos.y = lerpf(tpos.y, 1.62, dt * 4.0)
	var kb := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	if kb.length() > 0: walk = kb.normalized()
	elif not hud.stick_on: walk = Vector2.ZERO
	var k := 1.0 - exp(-6.5 * dt); cpos = cpos.lerp(tpos, k); cam.position = cpos
	var want := Vector3(deg_to_rad(clampf(pitch - look.y, -80, 60)), deg_to_rad(yaw - look.x), 0)
	cam.rotation = Vector3(lerp_angle(cam.rotation.x, want.x, k * 1.3), lerp_angle(cam.rotation.y, want.y, k * 1.3), 0)
	# simulasi
	if not over:
		for n in V: V[n].step(dt * 10.0 * speed)
		if run and run.i == 0: for x in rec.ing: if ready(x[0]): run.ready_items[x[0]] = true
		if run and run.tick(plate): _step_changed()
		_goals_live(dt)
		if orders: orders.tick(dt)
	var piv: Vector3 = body[active].position if active != "oven" else K.PAN
	if stirring:
		stir_ang += dt * 5.2; V[active].stir(); var rr := .058 if active == "pan" else .045
		var nt := Vector2(cos(stir_ang) * rr, sin(stir_ang * 1.0) * rr * .8 + sin(stir_ang * .37) * .02); vel2 = (nt - tip2) / maxf(dt, .001); tip2 = nt
		hands.go_tip(piv + Vector3(tip2.x, .022, tip2.y), Vector3(-14, -22, 33) if active == "pan" else Vector3(-24, -20, 60), 28)
		if fmod(stir_ang, 1.7) < dt * 5.2: Sfx.play("grind", .18)
	elif not busy:
		if hands.tool == "spatula" and focus == "pan": hands.go_tip(piv + Vector3(.07, .06 if active == "pan" else .17, .03), Vector3(-12, -22, 26 if active == "pan" else 45), 9)
		elif not (focus == "board" and not board.is_empty() and hands.tool == "pisau"):
			if hands.tool != "" and not focus in ["pan","board"]: hands.set_tool("")
			hands.go(0, idle_pos(0), Vector3(cam.rotation_degrees.x * .35, 12, 0)); if hand.is_empty() and hands.tool == "": hands.pose(0, "idle")
	if not busy and focus == "pan" and hand.is_empty():
		hands.go_palm(1, K.PAN + Vector3(-.170, .071, .218), Vector3(-6, 50, -8)); hands.pose(1, "grip")
	elif not busy and not (focus == "board" and board.has("cf")): hands.go(1, idle_pos(1), Vector3(cam.rotation_degrees.x * .35, -12, 0)); hands.pose(1, "idle")
	body.pan.get_child(2).rotation_degrees.y = -38
	hands.tick(dt, cam)
	for n in V:
		VV[n].tick(dt, tip2, vel2, stirring and n == active)
		var lv: float = V[n].level
		if K.flames.has(n): K.flames[n].set_shader_parameter("power", 0.0 if lv <= 0 else .35 + lv * .15)
		K.knobs[n].rotation_degrees.y = -lv * 42.0
	plate_view.tick(dt, Vector2.ZERO, Vector2.ZERO, false)
	K.oven_glow.visible = V.oven.level > 0
	Sfx.loop("sizzle", clampf(maxf(V.pan.sizzle, V.pot.sizzle) * .55, 0, .6)); Sfx.loop("boil", maxf(V.pan.boil, V.pot.boil) * .5)
	ui_t += dt
	if ui_t > .2: ui_t = 0; hud.live()

func _step_changed() -> void:
	Sfx.play("ding", .5); refresh(); guide()
	if run.i > 0:
		var p: Dictionary = run.steps[run.i - 1]
		if p.a == "cook": tip("harum" if Db.ing[p.id].k == "a" else ("protein" if Db.ing[p.id].k == "p" else ("pati" if Db.ing[p.id].k == "s" else "")) if Db.ing[p.id].k in ["a","p","s"] else "harum"); if p.m == "b": tip("maillard")

func _goals_live(dt: float) -> void:
	if V.pot.T >= 99.5 or V.pan.water > 30 and V.pan.T >= 99.5: tip("didih")
	if V.pan.smoke > .3: tip("asap")
	if V.pan.emul > .3: tip("emulsi")
	var m: Dictionary = G.mode.get("m", {})
	if m.is_empty(): return
	for g in m.g:
		if g[0] == "hold":
			var v = V[g[1]]
			if v.T >= g[2] and v.T <= g[3] and (m.r == "" or v.oil > 10): stats.hold += dt * 10.0 * speed
	if m.r == "" and not orders:
		for g in check_goals({}): if not g[1]: return
		complete({"xp":0,"coins":0})
