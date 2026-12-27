extends Node3D
## Pengendali permainan memasak: kamera orang pertama, interaksi, bahan, alat masak, penilaian.
const Vessel := preload("res://scripts/cooking/vessel.gd")
const View := preload("res://scripts/cooking/vessel_view.gd")
const Run := preload("res://scripts/cooking/recipe_run.gd")
const Score := preload("res://scripts/cooking/score.gd")
const Food := preload("res://scripts/ingredients/food.gd")
const Hands := preload("res://scripts/player/hands.gd")
const Interact := preload("res://scripts/arms/cooking_interaction_controller.gd")
const Orders := preload("res://scripts/restaurant/orders.gd")
const WASH := ["Sayuran","Buah","Bumbu segar"]
const VN := {"pan":"wajan","pot":"panci","oven":"oven"}
const Store := preload("res://scripts/ingredients/ingredient_storage.gd")
const CAMS := {"overview":[Vector3(0,1.62,.5),-20.0,0.0],"board":[Vector3(-.62,1.42,-.2),-55.0,0.0],"pan":[Vector3(.11,1.40,-.17),-49.0,0.0],"pot":[Vector3(.5,1.54,-.2),-50.0,0.0],"sink":[Vector3(-1.75,1.55,-.12),-50.0,0.0],"plate":[Vector3(1.10,1.30,-.24),-55.0,0.0],"oven":[Vector3(.32,1.28,.42),-40.0,0.0],"shelf":[Vector3(0,1.62,.1),-2.0,0.0],"fridge":[Vector3(1.50,1.45,.42),-10.0,-20.0]}
var K; var cam: Camera3D; var hands; var hud
var V := {}; var VV := {}; var body := {}
var rec := {}; var run
var hand := {}; var board := {}; var plate: Array = []; var plate_water := 0.0
var tool := ""; var focus := "overview"; var active := "pan"
var used := {}; var forms := {}; var taken := {}; var consumed := {}
var clean := false; var ever_clean := false; var board_raw := false; var cross := false; var unwashed: Array = []; var wiped := false; var evens: Array = []; var garnish := 0; var skips := 0
var speed := 1.0; var stirring := false; var stir_ang := 0.0; var t_real := 0.0; var over := false
var yaw := 0.0; var pitch := 0.0; var look := Vector2.ZERO; var walk := Vector2.ZERO; var cvel := Vector3.ZERO; var cpos := Vector3(0, 1.62, .5); var tpos := cpos
var press := Vector2.ZERO; var drag := false; var down := false
var anim: Tween; var busy := false; var tooling := false; var I; var board_item: Node3D; var board_pile: Node3D
var board_node: Node3D; var plate_view; var plate_v; var plate_mesh: Node3D; var burger: Node3D
var stats := {"take":{},"wash":{},"cut":0,"hold":0.0,"boil":0,"orders":0,"sat":[],"scores":[]}
var tips := {}; var store = Store.new(); var orders; var last := {}
var live_shot := false; var sug := {}; var ui_t := 0.0; var vel2 := Vector2.ZERO; var tip2 := Vector2.ZERO

func start(kitchen, h) -> void:
	K = kitchen; hud = h; hud.game = self; store.reset(Db.ing)
	cam = Camera3D.new(); cam.fov = 60; cam.near = .03; cam.far = 30; add_child(cam); cam.current = true
	hands = Hands.new(); add_child(hands); hands.setup()
	for k in ["pan","pot","oven"]: V[k] = Vessel.new(k)
	_cookware(); I = Interact.new(); add_child(I); I.setup(self)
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
	var hd := Node3D.new(); pan.add_child(hd); hd.rotation_degrees.y = -38; hd.position.y = .043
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
	var c := {"putih":Color("d3cfc6"),"navy":Color("2a3d5a"),"batu":Color("303134")}[G.s.plate] as Color
	var soup: bool = rec.get("cat", "") == "Sup" or rec.get("id", "") == "ramen"
	var m := Mk.mat(c, .16 if G.s.plate != "batu" else .7)
	if soup: Mk.put(plate_mesh, Mk.lathe([0,.004, .05,.004, .052,0, .058,.0, .06,.006, .09,.022, .112,.052, .116,.068, .1185,.069, .114,.066, .108,.052, .086,.026, .055,.012, 0,.011], 56), m)
	else: Mk.put(plate_mesh, Mk.lathe([0,.003, .07,.003, .072,0, .08,0, .083,.004, .125,.017, .142,.021, .1435,.0225, .141,.023, .122,.0195, .09,.0085, 0,.007], 60), m)
	plate_view = View.new(); plate_mesh.add_child(plate_view); plate_view.setup(plate_v, .092 if not soup else .084, .009 if not soup else .013)

# ---------- bahan & tangan ----------
func item(id: String, g: float) -> Dictionary: return {"id":id,"f":"","g":g,"washed":not Db.ing[id].cat in WASH,"peeled":not Db.ing[id].peel,"even":1.0}

func _tool_wait() -> void:
	while tooling: await get_tree().process_frame

func _place_base(sp: Dictionary, id: String) -> Vector3:
	match Db.ing[id].st:
		"j": return sp.p + Vector3(0, -.06, .035)
		"b": return sp.p + Vector3(0, -.10, .058)
		"d": return sp.p + Vector3(0, -.10, .062)
		"c": return sp.p + Vector3(0, .004, .008)
	return sp.p + Vector3(0, -.042, .02)

func take(id: String, g := -1.0) -> void:
	if busy: return
	busy = true; await _tool_wait()
	if not hand.is_empty(): await _stow()
	if hands.tool != "": await I.unequip()
	if g < 0: g = Db.need(rec, id) if not rec.is_empty() and Db.need(rec, id) > 0 else Db.ing[id].gpu * (1.0 if not Db.ing[id].u in ["g","ml"] else 100.0)
	var sp = K.spot("ing", id); store.take(id, g, Db.ing[id])
	if sp.has("pg") and sp.pg != K.page: K.set_page(sp.pg); go_focus("shelf", sp.p.x); await wait(.62)
	var fr: bool = Db.ing[id].st == "f"; go_focus("fridge" if fr else "shelf", sp.p.x)
	var it := item(id, g); var nd = I.node_for(it); var n: Node3D = nd[0]; add_child(n); n.position = _place_base(sp, id); n.set_meta("pile", nd[2]); n.scale = Vector3.ONE * .01; create_tween().tween_property(n, "scale", Vector3.ONE, .08)
	if fr:
		await I.open_door(); tpos = Vector3(clampf(sp.p.x - .13, 1.5, 2.1), clampf(sp.p.y + .28, 1.12, 1.5), .03); yaw = 0.0; pitch = clampf(rad_to_deg(atan2(sp.p.y - tpos.y, .72)), -50, 10)
	else: tpos = Vector3(clampf(sp.p.x - .12, -1.3, 1.35), clampf(sp.p.y + .02, 1.55, 1.74), -.02); pitch = clampf(rad_to_deg(atan2(sp.p.y - tpos.y, .9)) - 6.0, -25, 14); await wait(.12)
	await I.grab(n, nd[1]); hand = it; taken[id] = taken.get(id, 0.0) + g; stats["take"][id] = 1
	if fr: hands.move(0, "out", cpos + Vector3(.10, -.28, -.30), hands.euler(0, Vector3(6, 28, -62)), .4, "Move"); tpos = CAMS.fridge[0]; await wait(.34); create_tween().tween_property(K.fridge_door, "rotation_degrees:y", 0.0, .5).set_trans(Tween.TRANS_SINE); Sfx.play("fridge", .6, K.fridge_door.global_position)
	busy = false
	if Db.ing[id].safe > 0: clean = false; tip("mentah")
	refresh(); guide()

func _mix_pile(mix: Array) -> Node3D:
	var n := Node3D.new(); var i := 0
	for b in mix.slice(0, 4): var p := Food.pile(b.id, b.f, b.g, .04, b); p.position = Vector3((i % 2) * .02 - .01, i * .006, 0); n.add_child(p); i += 1
	return n

func free_bowl() -> int:
	for i in K.bowls.size(): if K.bowls[i].it.is_empty(): return i
	return -1

func stow(i := -1) -> void:
	if hand.is_empty() or busy: return
	busy = true; await _stow(i); busy = false; refresh()

func _stow(i := -1) -> void:
	if i < 0: i = free_bowl()
	if i < 0: toast("Meja penuh. Pakai dulu bahan yang ada di mangkuk."); return
	var it := hand; var P: Vector3 = K.bowls[i].n.position
	if focus in ["shelf","fridge","sink","overview","plate","oven"]: go_focus("board"); tpos.x = clampf(P.x + .22, -1.0, 1.1)
	if it.has("mix") and hands.tool == "saringan":
		_empty_bowl(i); await I.pour_strainer("", func(): pass, func(_f, _o): pass, {"c":P + Vector3(0, .008, 0),"r0":.028,"r1":.055,"h":.042,"rim":.045}); hand = {}; K.bowls[i].it = it; _bowl_view(i); return
	if hands.held == null: hand = {}; return
	var ball: bool = hands.held_p.kind == "ball"
	if ball: _empty_bowl(i); it.bowl = true
	var n: Node3D = await I.put_down(P + Vector3(0, .008 if ball else 0.0, 0)); n.queue_free(); hand = {}; K.bowls[i].it = it; _bowl_view(i)

func _empty_bowl(i: int) -> void: var n: Node3D = K.bowls[i].n; n.visible = true; Food.bowl(n, .058)

func _bowl_view(i: int) -> void:
	var n: Node3D = K.bowls[i].n; for c in n.get_children(): c.queue_free()
	var it: Dictionary = K.bowls[i].it; n.visible = not it.is_empty()
	if not it.is_empty(): n.add_child(I.node_for(it)[0])

func _size(n: Node3D) -> float:
	var m := 0.0
	for c in n.get_children(): if c is MeshInstance3D: var a: AABB = c.transform * c.mesh.get_aabb(); m = maxf(m, maxf(a.size.x, a.size.z) + Vector2(c.position.x, c.position.z).length())
	return m

func grab_bowl(i: int) -> void:
	if busy: return
	busy = true; await _tool_wait()
	if not hand.is_empty(): await _stow()
	if hands.tool != "": await I.unequip()
	var P: Vector3 = K.bowls[i].n.position; go_focus("board"); tpos.x = clampf(P.x + .16, -1.05, 1.15); var it: Dictionary = K.bowls[i].it; var nd = I.node_for(it); var n: Node3D = nd[0]; add_child(n); n.position = P; n.set_meta("pile", nd[2]); K.bowls[i].it = {}; _bowl_view(i)
	await I.grab(n, nd[1]); hand = it; busy = false; refresh(); guide()

func find_item(id: String) -> Dictionary:
	if hand.get("id", "") == id: return {"w":"hand","it":hand}
	if board.get("id", "") == id: return {"w":"board","it":board}
	for i in K.bowls.size(): if K.bowls[i].it.get("id", "") == id: return {"w":"bowl","i":i,"it":K.bowls[i].it}
	return {}

func wash() -> void:
	if busy: return
	busy = true; await _tool_wait()
	if hands.tool != "": await I.unequip()
	go_focus("sink"); await wait(.3); I.wash(not hand.is_empty()); await wait(.35); K.water_jet.visible = true; water_on = 1.0; await wait(1.35)
	K.water_jet.visible = false; water_on = 0.0
	if hand.is_empty(): clean = true; ever_clean = true; board_raw = false; stats.hands = 1; toast("Tangan, pisau, dan talenan bersih.")
	else: hand.washed = true; stats["wash"][hand.id] = 1; toast(Db.ing[hand.id].n + " sudah dicuci bersih.")
	busy = false; refresh(); guide()

# ---------- talenan ----------
func _bpos() -> Vector3: return K.BOARD + Vector3(-.045, 0, -.02)

func to_board() -> void:
	if busy: return
	busy = true
	if not board.is_empty():
		var i := free_bowl()
		if i < 0: busy = false; toast("Talenan dan meja penuh."); return
		board.bowl = true; K.bowls[i].it = board; _bowl_view(i); board = {}; _board_view()
	go_focus("board"); var it := hand
	if hands.held_p.kind == "bowl": await I.pour("board", it, func(): pass, func(_f, _o): pass, {"c":_bpos(),"r0":.06,"r1":.06,"h":.0,"rim":.02,"off":Vector3(.10, .10, .035)})
	else: var n: Node3D = await I.put_down(_bpos()); n.queue_free()
	hand = {}; board = it; board.erase("bowl"); busy = false
	var raw: bool = Db.ing[board.id].safe > 0.0
	if board_raw and not raw: cross = true; toast("Awas: talenan bekas daging mentah. Seharusnya dicuci dulu.")
	if raw: board_raw = true; clean = false
	if raw and board.id == "telur": board_raw = false
	_board_view(); refresh()

func _board_view() -> void:
	for c in board_node.get_children(): c.queue_free()
	board_item = null; board_pile = null
	if board.is_empty(): return
	var d: Dictionary = Db.ing[board.id]
	if board.f != "": _board_pile(1.0, board.f); return
	board_item = Food.whole(board.id, board.peeled and d.peel); board_node.add_child(board_item); board_item.global_position = _bpos()

func _board_pile(pr: float, f: String) -> void:
	if board_pile: board_pile.queue_free()
	board_pile = Node3D.new(); board_node.add_child(board_pile); if f == "e" or Db.ing[board.id].k == "o": Food.bowl(board_pile, .07)
	var p := Food.pile(board.id, f, maxf(board.g * pr, .5), lerpf(.034, .056, pr)); p.position.y = .009 if f == "e" else 0.0; board_pile.add_child(p); board_pile.position = Vector3(.0, 0, 0) if f in ["h","g","e","b","t","r"] else Vector3(.088, 0, -.015)

func _flesh() -> Color: var c := Food.color({"id":board.id,"f":"i","c":0.0,"b":0.0,"d":Db.ing[board.id]}); c.a = 1.0; return c.srgb_to_linear() if false else c

func peel() -> void:
	if busy or board.is_empty(): return
	busy = true; await _tool_wait(); var u := Food.whole(board.id, true); u.visible = false; board_node.add_child(u); u.global_position = _bpos(); u.scale = Vector3.ONE * .985
	await I.peel(board_item, u, _flesh()); board.peeled = true; _board_view(); busy = false; refresh()

func choose_form(f: String) -> void:
	if board.is_empty() or busy: return
	if f == "b":
		var lack: Array = []
		for q in ["tepung","telur","panko"]: if find_item(q).get("w", "") != "bowl": lack.append(Db.ing[q].n.to_lower())
		if lack.size() > 0: toast("Siapkan dulu di mangkuk: " + ", ".join(lack) + "."); return
	busy = true; await _tool_wait(); board.cf = f; board.prog = 0.0; board.times = []; await I.cut_begin(board_item, f, 0.0)
	if f == "h" and board_item: board_item.global_position = I.mortar.global_position + Vector3(0, .02, 0); board_item.scale = Vector3.ONE * minf(.9, .07 / maxf(.05, _size(board_item)))
	busy = false; refresh()

func chop() -> void:
	## tiap ketukan = satu ayunan; bahan baru terpotong saat bilah menyentuh talenan
	if board.is_empty() or not board.has("cf") or busy: return
	if board.times.size() >= Db.STROKES[board.cf]: return
	board.times.append(t_real); I.stroke()

func cut_event() -> void:
	if not board.has("cf"): return
	var f: String = board.cf; board.prog = minf(1.0, board.prog + 1.0 / Db.STROKES[f]); var pr: float = board.prog; var bp: Vector3 = K.BOARD
	if f in ["h","e","b","t","r"]: Sfx.play({"h":"grind","e":"crack","b":"put","t":"put","r":"grind"}[f], .8, bp)
	elif f == "g": Sfx.play("knife", .9, bp)
	else: Sfx.chop(board.id, f, bp)
	if f in ["i","d","c","p","k","s"]:
		I.cut.x = lerpf(I.cut.x1, I.cut.x0 + .004, pr); if board_item: Mk.clip(board_item, I.cut.x, 1.0, _flesh())
		_board_pile(pr, f)
	elif f == "h":
		if board_item: board_item.scale = board_item.scale * .74
		if board_pile: board_pile.queue_free()
		board_pile = Food.pile(board.id, "h", maxf(board.g * pr, 1.0), .034); board_node.add_child(board_pile); board_pile.global_position = I.mortar.global_position + Vector3(0, .014, 0)
	elif board_item: board_item.scale = Vector3(1.0 + .16 * pr, maxf(.35, 1.0 - .6 * pr), 1.0 + .16 * pr); I.cut.top = maxf(.014, I.cut.top * .82)
	if pr >= .999: _cut_done(f)
	else: hud.quick()

func _cut_done(f: String) -> void:
	busy = true; var ts: Array = board.times; var ev := 1.0
	if ts.size() >= 4 and f in ["i","d","c","k","p","s"]:
		var a := []; var s := 0.0
		for i in range(1, ts.size()): a.append(ts[i] - ts[i - 1]); s += a[-1]
		var m := s / a.size(); var v := 0.0
		for x in a: v += absf(x - m)
		ev = clampf(1.08 - v / a.size() / maxf(m, .05) * 1.1, .35, 1.0)
	board.f = f; board.even = ev; evens.append(ev); stats.cut += 1; board.erase("cf"); board.erase("prog"); await wait(.16); I.cut_end()
	if f == "b":
		for q in ["tepung","telur","panko"]:
			var w = find_item(q); consumed[q] = 1; used[q] = used.get(q, 0.0) + w.it.g; K.bowls[w.i].it = {}; _bowl_view(w.i)
	if ts.size() >= 4 and f in ["i","d","c","k","p","s"]: toast("Potongan seragam %d%%" % int(ev * 100) + (". Rapi!" if ev >= .85 else ". Coba ketuk dengan tempo tetap."))
	if ev >= .9 and ts.size() >= 4 and G.achieve("pisau"): toast("Lencana: Tangan stabil")
	_board_view(); busy = false; refresh()

func from_board() -> void:
	if board.is_empty() or busy: return
	busy = true; await _tool_wait()
	if board.has("cf"): board.erase("cf"); board.erase("prog"); I.cut_end(); _board_view()
	if not hand.is_empty(): await _stow()
	go_focus("board"); var it := board
	if it.f in ["","e"]:
		await I.unequip(); if it.f == "e": it.bowl = true
		var nd = I.node_for(it); var n: Node3D = nd[0]; add_child(n); n.position = _bpos() if it.f == "" else K.BOARD; n.set_meta("pile", nd[2]); board = {}; _board_view(); await I.grab(n, nd[1])
	else:
		var pl := board_pile; board_pile = null; var gp := pl.global_transform; board_node.remove_child(pl); add_child(pl); pl.global_transform = gp; board = {}; _board_view(); await I.gather(pl, it)
	it.bowl = true; hand = it; busy = false; refresh(); guide()

# ---------- alat masak ----------
func to_vessel(k: String) -> void:
	if hand.is_empty() or busy: return
	busy = true; active = k; go_focus(k)
	if k == "oven": _oven_door(true); await wait(.3)
	await wait(.12); var it := hand; var mix := it.has("mix"); var liq: bool = not mix and Db.ing[it.id].k in ["w","l","o","q"]; var pv := [0.0]
	var begin := func():
		if not mix:
			used[it.id] = used.get(it.id, 0.0) + it.g; if it.f != "": forms[it.id] = it.f
			if not it.washed and not Db.ing[it.id].n in unwashed: unwashed.append(Db.ing[it.id].n)
			if V[k].T > 130 and not liq: Sfx.play("steam", .35, body[k].global_position)
		if not liq: VV[k].expect(); V[k].add(it); VV[k].sync()
	var land := func(f: float, o: Vector3):
		if liq:   # cairan & bumbu masuk sedikit demi sedikit sesuai aliran
			if f - pv[0] > .08 or f >= 1.0 and f > pv[0]: var p := it.duplicate(); p.g = it.g * (f - pv[0]); pv[0] = f; V[k].add(p); VV[k].sync()
		else: VV[k].land(f, o)
	if mix and hands.tool == "saringan": await I.pour_strainer(k, begin, land)
	else: await I.pour(k, it, begin, land)
	hand = {}; VV[k].landed(); busy = false
	if k == "oven": _oven_door(false)
	refresh(); guide()

func _oven_door(o: bool) -> void:
	Sfx.play("drawer", .8, body.oven.global_position); create_tween().tween_property(K.oven_door, "rotation_degrees:x", 82.0 if o else 0.0, .3)
	var tw := create_tween(); tw.tween_property(body.oven, "position:z", -.46 if o else -.66, .3)

func strain() -> void:
	if busy: return
	if V[active].solids() <= 0.0: toast("Tidak ada bahan padat untuk diangkat."); return
	busy = true; await _tool_wait()
	if not hand.is_empty(): await _stow()
	go_focus(active); var r = await I.scoop(V[active], VV[active]); hand = r[0]; if r[1]: hands.tool_node.set_meta("pile", r[1])
	busy = false; refresh(); guide()

func serve() -> void:
	if busy: return
	var v = V[active]; var vk := active
	if v.batches.is_empty() and v.water < 5: toast("Alat masak masih kosong."); return
	busy = true; await _tool_wait()
	if not hand.is_empty(): await _stow()
	if vk == "oven": _oven_door(true); await wait(.3)
	var w0: float = v.water; var o0: float = v.oil; var pw0 := plate_water
	var begin := func():
		var it: Dictionary = v.take_all(); v.water = w0; VV[vk].sync()
		for b in it.mix:
			if b.d.k == "o" and b.g > 20: b.raw *= 15.0 / b.g; b.g = 15.0
			plate.append(b)
		plate_v.batches = plate; plate_v.T = 70; plate_view.expect(); plate_view.sync()
	var land := func(f: float, o: Vector3):
		v.water = w0 * (1.0 - f); plate_water = pw0 + w0 * f; plate_v.water = plate_water; plate_v.oil = minf(o0, 12.0) * f; plate_view.land(f, o)
	await I.serve_from(vk, begin, land); v.water = 0.0; plate_view.landed(); _burger()
	if vk == "oven": _oven_door(false)
	busy = false; refresh()

func to_plate() -> void:
	if hand.is_empty() or busy: return
	busy = true; go_focus("plate"); var it := hand
	var begin := func():
		if it.has("mix"): plate.append_array(it.mix)
		else:
			var d: Dictionary = Db.ing[it.id]; used[it.id] = used.get(it.id, 0.0) + it.g; if it.f != "": forms[it.id] = it.f
			if not it.washed and not d.n in unwashed: unwashed.append(d.n)
			if d.k == "w": plate_water += it.g
			else: plate.append({"id":it.id,"f":it.f,"g":it.g,"raw":it.g,"T":22.0,"Tm":22.0,"c":0.0,"b":0.0,"m":1.0,"over":0.0,"even":it.even,"d":d}); garnish += 1
		plate_v.batches = plate; plate_v.water = plate_water; plate_view.expect(); plate_view.sync()
	var land := func(f: float, o: Vector3): plate_view.land(f, o)
	if it.has("mix") and hands.tool == "saringan": await I.pour_strainer("plate", begin, land)
	else: await I.pour("plate", it, begin, land)
	hand = {}; plate_view.landed(); _burger(); busy = false; refresh(); guide()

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
		if has.has("tomat"): for i in 2: Mk.put(g, Food.piece("tomat", "i"), Food.pmat("tomat", "i"), Vector3(i * .034 - .017, y + .001, 0)); y += .0045
		var tb := Food.bun(); tb.get_child(0).visible = false; tb.position.y = y - .019; g.add_child(tb)

func wipe() -> void:
	busy = true; await _tool_wait(); if hands.tool != "": await I.unequip()
	await I.wipe(); wiped = true; busy = false; Sfx.play("plate_set", .45, K.PLATE); refresh()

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
	I.clear_used(); I.used_ = []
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
		if board.has("cf"): A = [["chop","Potong" if board.cf in ["i","d","c","p","k","s"] else Db.FORMS[board.cf],"slice"]]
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
	if focus == "shelf" and hand.is_empty(): A.push_front(["page","Buah & lain" if K.page == 0 else "Rak harian","rotate-cw"])
	if hand.is_empty() and s == "wash" and focus != "sink" and A.all(func(x): return x[0] != "wash"): A.push_front(["wash","Cuci tangan","droplets"])
	return A.slice(0, 7)

func act(id: String, dn := true) -> void:
	if id == "stir": stirring = dn and focus in ["pan","pot"]; if stirring: tip_once_stir()
	if not dn or over: return
	if busy and not id in ["chop","speed"]: return
	match id:
		"wash": wash()
		"to_board": await to_board(); guide()
		"store": await stow(); guide()
		"to_pan","to_pot","to_oven": to_vessel(id.substr(3))
		"to_plate": to_plate()
		"peel": await peel(); guide()
		"chop": chop()
		"from_board": from_board()
		"strain": strain()
		"serve": await serve(); guide()
		"wipe": await wipe(); guide()
		"finish": finish()
		"page": K.set_page(1 - K.page); refresh()
		"speed": speed = 4.0 if speed == 1.0 else 1.0; refresh()
		_: if id.begins_with("form_"): choose_form(id.substr(5))

func tip_once_stir() -> void: _equip("spatula")

func _equip(t: String) -> void:
	if tooling or busy or hands.tool == t: return
	tooling = true
	if t == "": await I.unequip()
	else: await I.equip(t)
	tooling = false

func set_level(k: String, l: float) -> void:
	if V[k].level <= 0 and l > 0 and k != "oven": Sfx.play("ignite", .7, body[k].global_position)      # hanya saat api benar-benar menyala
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
	var k := 1.0 - exp(-6.5 * dt); var ns := maxi(1, ceili(dt * 60.0))
	for i in ns: cvel += ((tpos - cpos) * 44.0 - cvel * 13.2) * dt / ns; cpos += cvel * dt / ns      # langkah kecil: stabil di perangkat lambat
	cam.position = cpos + hands.body.lean * .85; cam.fov = lerpf(cam.fov, 50.0 if focus in ["board","pan","pot","plate","sink"] else 60.0, 1.0 - exp(-4.0 * dt))
	var want := Vector3(deg_to_rad(clampf(pitch - look.y, -80, 60)), deg_to_rad(yaw - look.x), 0)
	cam.rotation = Vector3(lerp_angle(cam.rotation.x, want.x, k * 1.3), lerp_angle(cam.rotation.y, want.y, k * 1.3), 0)
	# simulasi
	if not over:
		var outs: Array = []
		for b in K.bowls: if b.it.has("id"): outs.append(b.it.id)
		if hand.has("id"): outs.append(hand.id)
		if board.has("id"): outs.append(board.id)
		store.tick(outs, dt * 10.0 * speed / 60.0)
		for n in V: V[n].step(dt * 10.0 * speed)
		if run and run.i == 0: for x in rec.ing: if ready(x[0]): run.ready_items[x[0]] = true
		if run and run.tick(plate): _step_changed()
		_goals_live(dt)
		if orders: orders.tick(dt)
	_arms(dt)
	for n in V:
		VV[n].tick(dt, tip2, vel2, stirring and not busy and n == active and hands.tool == "spatula" and not tooling)
		var lv: float = V[n].level
		if K.flames.has(n): K.flames[n].set_shader_parameter("power", 0.0 if lv <= 0 else .35 + lv * .15)
		K.knobs[n].rotation_degrees.y = -lv * 42.0
	plate_view.tick(dt, Vector2.ZERO, Vector2.ZERO, false)
	K.oven_glow.visible = V.oven.level > 0
	_sound(dt)
	ui_t += dt
	if ui_t > .2: ui_t = 0; hud.live()

var water_on := 0.0; var hot_t := {"pan":0.0, "pot":0.0}
func _sound(_dt: float) -> void:
	## volume & nada mengikuti keadaan nyata: suhu, kelembapan, didih, gerak tangan, keran
	var zk := "pan" if V.pan.sizzle >= V.pot.sizzle else "pot"; var z: float = V[zk].sizzle; Sfx.loop("sizzle", clampf(z * .55, 0, .6) if not over else 0.0, body[zk].global_position, .94 + .12 * clampf(z, 0, 1))
	var bk := "pan" if V.pan.boil >= V.pot.boil else "pot"; var bo: float = V[bk].boil; Sfx.loop("boil", bo * .6 if not over else 0.0, body[bk].global_position, .9 + .15 * bo)
	var mv := clampf(vel2.length() * 2.2, 0, 1) if stirring else 0.0; Sfx.loop("saute", mv * .4 * clampf(.25 + V[active].sizzle, 0, 1) if active != "oven" and V[active].solids() > 5.0 else 0.0, body[active].global_position)
	Sfx.loop("faucet", .5 * water_on, K.SINK); var hv: float = clampf(hands.A[0].mo.vel.length() * 2.5, 0, 1) if water_on > 0 else 0.0
	Sfx.loop("splash", .5 * hv if not hand.is_empty() else 0.0, K.SINK); Sfx.loop("rinse", .4 * hv if hand.is_empty() else 0.0, K.SINK)
	for k in hot_t:
		if V[k].boil > .3 and hot_t[k] < .3: Sfx.play("steam", .4, body[k].global_position)      # sekali, saat uap mulai keluar
		hot_t[k] = V[k].boil

func _arms(dt: float) -> void:
	## saat tidak ada urutan aktif: mengaduk, membawa benda, siaga alat, atau diam alami
	I.cut_tick(dt); var free := not busy and not tooling and not over
	if free:
		var t: String = hands.tool; var inv: bool = focus in ["pan","pot"]
		if stirring and hand.is_empty():
			if t != "spatula": _equip("spatula")
			else: V[active].stir(); var nt: Vector2 = I.stir(dt, body[active].position, active); vel2 = (nt - tip2) / maxf(dt, .001); tip2 = nt; if fmod(stir_ang, 1.7) < dt * 5.2: Sfx.play("spatula", .30, body[active].global_position)
		elif hands.held: I.carry()
		elif t == "saringan" and hand.has("mix"): hands.tip("sc_hold", cpos + Basis(Vector3.UP, hands.body.yaw) * Vector3(-.05, -.32, -.42), Hands.q(-14, -14, 0), .4, "Hold")
		elif t == "spatula" and inv: hands.tip("sp_rest", body[active].position + Vector3(.045, .075 if active == "pan" else .17, .02), Hands.q(-20, -10, 6), .35, "Hold")
		elif t == "pisau" and focus == "board" and board.has("cf"): pass
		elif t == "pisau" and focus == "board": hands.tip("kn_rest", K.BOARD + Vector3(.10, .045, .02), Hands.q(2, -26, -32), .3, "Hold")
		elif t != "": _equip("")
		elif not (focus == "board" and board.has("cf")): I.idle(0)
		if focus == "pan" and hand.is_empty() and (stirring or t == "spatula"): I.hold_handle(.45)
		elif focus == "pot" and stirring: I.hold_ears(false)
		elif not (focus == "board" and board.has("cf")): I.idle(1)
	else:   # tangan yang tidak dipakai urutan tetap mengikuti tubuh
		for i in 2:
			var mo = hands.A[i].mo
			if hands.A[i].follow.is_valid(): continue
			if mo.key == "idle" or mo.key == "carry" or mo.t > mo.T + (.05 if mo.key == "lift" else .22):
				if i == 0 and hands.held: I.carry()
				elif i == 1 or hands.tool == "": I.idle(i)
	hands.tick(dt, deg_to_rad(yaw - look.x), cpos, deg_to_rad(clampf(pitch - look.y, -80, 60)))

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
