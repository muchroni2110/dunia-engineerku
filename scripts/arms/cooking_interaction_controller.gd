extends Node3D
## CookingInteractionController: urutan gerak memasak dua tangan (ambil, taruh, potong, tuang, aduk, cuci, angkat, sajikan).
const Food := preload("res://scripts/ingredients/food.gd")
const Hands := preload("res://scripts/player/hands.gd")
const Grip := preload("res://scripts/arms/object_grip_controller.gd")
const W := preload("res://scripts/arms/object_weight_controller.gd")
const Pose := preload("res://scripts/arms/hand_pose_controller.gd")
const Motion := preload("res://scripts/arms/arm_motion_controller.gd")
const Transfer := preload("res://scripts/arms/ingredient_transfer_controller.gd")
const HANDLE := Vector3(0, .069, .27)
var g; var A; var K; var tr
var tools := {}; var used_: Array = []; var mortar: Node3D
var cut := {"q":0,"ph":1.0,"x":0.0,"x0":0.0,"x1":0.0,"top":.03,"f":"","hit":false,"on":false,"z":0.0}
var tray_y := 0.0; var stir_w := 0.0

func setup(cook) -> void:
	g = cook; A = g.hands; K = g.K; tr = Transfer.new(); add_child(tr)
	# alat punya tempat nyata di meja; tangan harus mengambilnya
	_rest("pisau", Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-.352, K.TOP + .011, -.52)))
	_rest("pengupas", Transform3D(Basis(Vector3.UP, .15), Vector3(-.295, K.TOP + .010, -.44)))
	_rest("spatula", Transform3D(Basis(Vector3.UP, .22), Vector3(.835, K.TOP + .027, -.50)))
	_rest("saringan", Transform3D(Basis(Vector3.UP, -.25), Vector3(.915, K.TOP + .034, -.56)))
	mortar = Node3D.new(); g.add_child(mortar); mortar.position = Vector3(-.93, K.TOP, -.40); var stn := Mk.food(Color("4b4a48"), 90, .1, .32)
	Mk.put(mortar, Mk.lathe([0,0, .036,0, .042,.004, .05,.02, .056,.044, .0565,.048, .052,.049, .044,.03, .03,.016, 0,.012], 34), stn)
	_rest("ulekan", Transform3D(Basis(Vector3.RIGHT, -PI / 2 + .35) , Vector3(-.93, K.TOP + .075, -.375)))

func _rest(t: String, x: Transform3D) -> void:
	var n = Hands.make_tool(t); g.add_child(n); n.global_transform = x; tools[t] = {"n":n,"x":x}

func w(t: float): return g.wait(t)
func q(x: float, y: float, z: float) -> Quaternion: return Hands.q(x, y, z)
func wrist(i: int) -> Vector3: return A.A[i].mo.pos
func hit(i: int, t: float, tol := .018) -> void:
	## tunggu durasi gerak, lalu pastikan tangan benar-benar sampai (tubuh mungkin masih berjalan)
	await w(t); var e := 0.0
	while A.gap(i) > tol and e < 1.4 and not g.over: e += g.get_process_delta_time(); await g.get_tree().process_frame

func dur(i: int, p: Vector3, m := 0.0) -> float: return W.duration(wrist(i).distance_to(p), m)

# ---------- alat ----------
func equip(t: String) -> void:
	if A.tool == t: return
	if A.tool != "": await unequip()
	var n: Node3D = tools[t].n; var m: Transform3D = A.mount(t); var hx: Transform3D = n.global_transform
	# rotasi tangan yang membuat gagang di telapak searah gagang di meja, dibatasi agar alami
	var hr := q(-16, -16, -6) if t != "ulekan" else q(0, 16, -70); var p := hx.origin
	A.grip_handle(0, Hands.MOUNT[t].y, A.HR, .02); A.at(0, "equip1", p + Vector3(.0, .05, .02), hr, m.origin, dur(0, p) * .9, "Reach"); await hit(0, dur(0, p) * .85)
	A.at(0, "equip2", p, hr, m.origin, .14, "Grab", 0.0); await hit(0, .11, .008); A.grip_handle(0, Hands.MOUNT[t].y); await w(.07); A.set_tool_node(t, n); Sfx.play("knife" if t in ["pisau", "pengupas"] else ("spatula" if t in ["spatula", "saringan"] else "put"), .22, n.global_position)

func unequip() -> void:
	var t: String = A.tool
	if t == "": return
	var x: Transform3D = tools[t].x; var hr := q(-16, -16, -6) if t != "ulekan" else q(0, 16, -70); var T := dur(0, x.origin) * .85
	A.at(0, "putback", x.origin + Vector3(0, .004, 0), hr, A.mount(t).origin, T, "Place"); await hit(0, T * .95, .012)
	if A.tool != t: return
	var n: Node3D = A.release_tool(g); g.create_tween().tween_property(n, "global_transform", x, .09); A.pose(0, "open"); var tl: String = A.tool; Sfx.play("knife" if tl in ["pisau", "pengupas"] else ("spatula" if tl in ["spatula", "saringan"] else "put"), .5, n.global_position)

# ---------- memegang & menaruh ----------
func node_for(it: Dictionary) -> Array:
	## [node (alas di titik asal), profil genggam, node isi]
	var n := Node3D.new(); var wn: Node3D; var sh: String = "" if it.has("mix") else Db.ing[it.id].shape; var jar: bool = not it.has("mix") and it.f == "" and Db.ing[it.id].st == "j"; var bowl: bool = it.has("mix") or it.f != "" or it.get("bowl", false) or sh in ["ricebowl", "noodle", "sprout", "sticks"] or (sh == "powder" and not jar)
	if jar:
		Mk.put(n, Mk.lathe([0, 0, .038, 0, .041, .004, .041, .085, .036, .1, .034, .104], 24), Mk.glass()); wn = Node3D.new(); n.add_child(wn)
		Mk.put(wn, Mk.lathe([0, .003, .037, .003, .0385, .008, .0385, .06, .02, .063, 0, .064], 20), Mk.food(Db.ing[it.id].c1, 150, .1, .3))
	elif sh == "bottle" and not it.get("bowl", false): wn = Food.whole(it.id, false, 0, true); n.add_child(wn)
	elif bowl:
		Food.bowl(n, .058)
		if it.has("mix"): wn = g._mix_pile(it.mix)
		elif it.f == "" and not sh in ["powder", "noodle", "sprout", "sticks"]:
			wn = Food.whole(it.id, it.peeled and Db.ing[it.id].peel); wn.scale = Vector3.ONE * minf(1.0, .1 / maxf(.05, g._size(wn)))
			if sh == "ricebowl": wn.scale *= .9
		else: wn = Food.pile(it.id, it.f, it.g, .043)
		wn.position.y = .008; n.add_child(wn)
	else: wn = Food.whole(it.id, it.peeled and Db.ing[it.id].peel); n.add_child(wn)
	return [n, Grip.profile(it, bowl and not jar and sh != "bottle", wn), wn]

func grab(n: Node3D, p: Dictionary, lead := "Reach") -> void:
	## ancang-ancang > jari membuka > mendekat > menutup sampai menyentuh > angkat
	var kd: Dictionary = Grip.KIND[p.kind]; var r: Quaternion = A.euler(0, kd.grasp); var c: Vector3 = A.contact(0, p); var C: Vector3 = n.global_position + Vector3(0, p.y, 0)
	A.wrap(0, p, .017, 9.0); var off: Vector3 = Basis(r) * Vector3(.0, .035, .055) + Vector3(0, .012, 0); var T := dur(0, C, p.g * .4)
	A.at(0, "g1%d" % n.get_instance_id(), C + off, r, c, T, lead); await hit(0, T * .93)
	A.at(0, "g2%d" % n.get_instance_id(), C, r, c, .17, "Approach", 0.0); await hit(0, .15, .006)
	A.wrap(0, p, 0.0, 20.0); A.A[0].mo.state = "Grab"; await w(.10); A.attach(n, p); Sfx.play("plating" if p.kind == "bowl" else "put", .25, n.global_position)
	var up := .05 / W.slow(p.g); A.at(0, "lift", C + Vector3(0, up, .02), r, c, .18 * W.slow(p.g), "Lift", 0.0); await w(.14 * W.slow(p.g))

func carry() -> void:
	## menggenggam di depan badan; dipanggil tiap frame saat diam
	var p: Dictionary = A.held_p; var r: Quaternion = Quaternion(Vector3.UP, A.body.yaw) * A.euler(0, Grip.KIND[p.kind].carry); var b := Basis(Vector3.UP, A.body.yaw)
	var dn := clampf(-g.cam.rotation_degrees.x / 55.0, 0.0, 1.0); A.at(0, "carry", g.cam.position + b * Vector3(.135, lerpf(-.225, -.33, dn), lerpf(-.42, -.24, dn)), r, A.contact(0, p), .42 * W.slow(p.g), "Hold")

func put_down(P: Vector3, key := "pd") -> Node3D:
	## turunkan benda sampai alasnya menyentuh permukaan P, buka jari, tarik tangan
	var p: Dictionary = A.held_p; var r: Quaternion = A.euler(0, Grip.KIND[p.kind].grasp); var c: Vector3 = A.contact(0, p); var C := P + Vector3(0, p.y, 0); var T := dur(0, C, p.g)
	A.at(0, key + "1", C + Vector3(0, .045, .01), r, c, T, "Move"); await hit(0, T * .92); A.at(0, key + "2", C, r, c, .17 * W.slow(p.g), "Place", 0.0); await hit(0, .16 * W.slow(p.g), .006)
	var n: Node3D = A.detach(g); n.global_transform = Transform3D(Basis(Vector3.UP, n.global_rotation.y), P); Sfx.play("plate_set" if p.kind in ["bowl", "bottle"] else "put", .5, P); A.wrap(0, p, .018, 16.0); A.at(0, key + "3", C + Basis(r) * Vector3(0, .03, .06), r, c, .2, "Release", 0.0); await w(.09); A.pose(0, "idle", 7.0)
	return n

func discard(n: Node3D) -> void:
	## wadah kosong ditumpuk di samping kompor, bukan menghilang
	var bowl: bool = A.held_p.kind == "bowl"; var k := 0
	for u in used_: if u[1] == bowl: k += 1
	var P := Vector3(-.185, K.TOP + minf(k, 5) * .017, -.60) if bowl else [Vector3(-.165, K.TOP, -.93), Vector3(-.165, K.TOP, -.82), Vector3(-.245, K.TOP, -.98), Vector3(-.245, K.TOP, -.87)][k % 4] as Vector3
	if not bowl: for u in used_.duplicate(): if not u[1] and u[0].position.distance_to(P) < .03: u[0].queue_free(); used_.erase(u)
	if bowl and k > 5: var o = used_.filter(func(u): return u[1])[5]; o[0].queue_free(); used_.erase(o)
	var d := await put_down(P, "dc"); used_.append([d, bowl])

func clear_used() -> void: for u in used_: u[0].queue_free()

# ---------- sasaran tuang ----------
func target(k: String) -> Dictionary:
	match k:
		"pan": return {"c":g.body.pan.global_position + Vector3(0, .008, 0),"r0":.104,"r1":.145,"h":.05,"top":g.VV.pan.height(0.0) * .6,"rim":.056,"off":Vector3(.125, .125, .035)}
		"pot": return {"c":g.body.pot.global_position + Vector3(0, .008 + minf(g.VV.pot.depth(), .1), 0),"r0":.102,"r1":.106,"h":maxf(.02, .122 - g.VV.pot.depth()),"rim":.13,"off":Vector3(.11, .20, .04)}
		"oven": return {"c":g.body.oven.global_position + Vector3(0, .009, 0),"r0":.15,"r1":.15,"h":.02,"rim":.02,"off":Vector3(.12, .10, .03)}
	var sp: bool = g.rec.get("cat", "") == "Sup" or g.rec.get("id", "") == "ramen"
	return {"c":K.PLATE + Vector3(0, .012, 0),"r0":.085 if not sp else .06,"r1":.13 if not sp else .108,"h":.02 if not sp else .062,"top":g.plate_view.height(0.0) * .6 if g.plate.size() > 0 else 0.0,"rim":.03,"off":Vector3(.12, .115, .04)}

func hold_handle(T := .35) -> void:
	A.grip_handle(1, 60.0, .0125); A.follow(1, "panhandle", _handle, T, "Hold")

func _handle() -> Array:
	var x: Transform3D = g.body.pan.global_transform; var hd := Basis(Vector3.UP, deg_to_rad(-38.0)) * Vector3(0, 0, HANDLE.z) + Vector3(0, HANDLE.y, 0)
	return [x * hd, x.basis.get_rotation_quaternion() * q(-8, 24, 8), Vector3(.004, -(.0125 + .0225 * A.sc), -.080 * A.sc)]

func _ear(s: float) -> Array:
	var x: Transform3D = g.body.pot.global_transform; var i := 0 if s > 0 else 1
	return [x * Vector3(s * .139, .112, .0), x.basis.get_rotation_quaternion() * A.euler(i, Vector3(-6, 14, -58)), Vector3(0, -(.0065 + .0225 * A.sc), -.086 * A.sc)]

func hold_ears(both := true) -> void:
	for i in 2:
		if i == 0 and not both: continue
		var s: float = A.A[i].side; var c = Vector3(0, -(.0065 + .0225 * A.sc), -.086 * A.sc) / A.sc; A.pose(i, A.A[i].fing.solve(c - Vector3(.02, 0, 0), c + Vector3(.02, 0, 0), .0065 / A.sc)); A.follow(i, "ear%d" % i, _ear.bind(s), .4, "Hold")

func pour(k: String, it: Dictionary, begin: Callable, land: Callable, tg := {}) -> void:
	## tangan kanan memiringkan wadah dengan pronasi, tangan kiri menahan alat masak
	var p: Dictionary = A.held_p; var n: Node3D = A.held; var t: Dictionary = target(k) if tg.is_empty() else tg; var r0: Quaternion = A.euler(0, Grip.KIND[p.kind].grasp); var c: Vector3 = A.contact(0, p); var liquid: bool = not it.has("mix") and Db.ing[it.id].k in ["w", "l", "o"]; var ball: bool = p.kind == "ball"
	if k == "pan": hold_handle()
	elif k == "pot": hold_ears(false)
	var off: Vector3 = t.off; if p.kind == "bottle": off += Vector3(p.mouth - p.y - .075, .045, 0)
	var C: Vector3 = t.c + off; var T := dur(0, C, p.g)
	if ball:   # benda utuh diturunkan dekat permukaan lalu dilepas
		C = t.c + Vector3(.0, p.y + t.get("rim", .05) + .012, .01); A.at(0, "pr1", C, r0, c, T, "Transfer"); await hit(0, T * .97); A.at(0, "pr2", C - Vector3(0, .02, 0), r0, c, .14, "Place", 0.0); await w(.12)
		begin.call(); var ob: Node3D = A.detach(g); var hold := Node3D.new(); g.add_child(hold); hold.global_transform = Transform3D(Basis(Vector3(0, 0, 1), 2.0), ob.global_position); ob.get_parent().remove_child(ob); var gt := Transform3D(Basis(Vector3.UP, 0.3), C - Vector3(0, p.y + .02, 0)); hold.add_child(ob); ob.global_transform = gt
		var jb = tr.spill(hold, ob, t, Vector3(.0, 0, .001), land, 0.0); jb.P[0].s = 2; A.wrap(0, p, .02, 18.0); A.at(0, "pr3", C + Vector3(.06, .06, .08), r0, c, .3, "Release"); await _drain(jb, 1.2); hold.queue_free(); return
	A.at(0, "pr1", C, r0, c, T, "Transfer"); await hit(0, T * .95)
	# titik tuang: bibir wadah tetap di atas sasaran selama berputar
	var full := deg_to_rad(112.0 if p.kind == "bottle" and liquid else (128.0 if p.kind == "bottle" else 106.0)); var amt: float = 0.0 if it.has("mix") else it.g; var Tr := .5 * W.slow(p.g); var s := [0.0, 0.0]; A.A[0].mo.state = "Pour"
	var fn := func() -> Array: var a: float = s[0] + s[1]; return [C + Vector3(-.018 * sin(a), .012 * sin(a), 0), Quaternion(Vector3(0, 0, 1), a) * r0, c]
	A.follow(0, "pour", fn, .12, "Pour"); var tw = g.create_tween(); tw.tween_method(func(v): s[0] = v, 0.0, full, Tr).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); if not liquid: Sfx.play("rice" if it.get("id", "") in ["beras", "nasi", "beras_merah", "kedelai", "kacang_merah", "tepung", "gula", "garam", "panko", "wijen"] else "plating", .5, C)
	if liquid or (p.kind == "bottle"):
		var span := clampf(.35 + amt / 420.0, .4, 1.5) if liquid else .45; var e := 0.0; var col: Color = Db.ing[it.id].c1; var first := true; var mh: float = p.get("mouth", .052)
		while e < span and is_instance_valid(n):
			var tl: float = tr.tilt_of(n); var fl := clampf((tl - 1.25) / .55, 0.0, 1.0); var dt: float = g.get_process_delta_time(); var mo: Vector3 = n.global_transform * Vector3(0, mh, 0)
			if fl > 0.0:
				if first: first = false; begin.call()
				e += dt * fl; land.call(clampf(e / span, 0, 1), t.c)
			tr.flow(mo, n.global_basis.y.normalized(), t.c.y, fl * (1.0 if liquid else .55), col, "pour_pot" if amt > 60.0 else "pour_sauce"); await g.get_tree().process_frame
			if g.over: break
		if first: begin.call()
		land.call(1.0, t.c)
	else:
		var pile: Node3D = n.get_meta("pile"); var lip := Vector3(-.056, 0, 0); var inv := n.global_basis.inverse() * Vector3(-1, 0, 0); lip = Vector3(inv.x, 0, inv.z).normalized() * .056
		var f := [false]; var ld := _once.bind(f, begin, land)
		var solid := pile.find_children("*", "MultiMeshInstance3D", true, false).is_empty(); var jb2 = tr.spill(n, pile, t, lip, ld, .12 if solid else .42); await w(Tr + .1)
		for i in 5: s[1] = .10 * (1 if i % 2 == 0 else -1); await w(.06)          # sentakan kecil supaya sisa ikut jatuh
		s[1] = 0.0; await _drain(jb2, 1.4)
		if not f[0]: begin.call()
	var tw2 = g.create_tween(); tw2.tween_method(func(v): s[0] = v, full, 0.0, .34).set_trans(Tween.TRANS_SINE)
	while tw2.is_running() and is_instance_valid(n):
		if not tr.stream.is_empty(): tr.stream.f = clampf((tr.tilt_of(n) - 1.25) / .55, 0, 1); tr.stream.m = n.global_transform * Vector3(0, p.get("mouth", .06), 0)
		await g.get_tree().process_frame
	tr.stop_flow(); await discard(n)

func _once(fr: float, o: Vector3, f: Array, begin: Callable, land: Callable) -> void:
	if not f[0]: f[0] = true; begin.call()
	land.call(fr, o)

func _drain(j, mx: float) -> void:
	var e := 0.0
	while j.done < j.n and e < mx: e += g.get_process_delta_time(); await g.get_tree().process_frame
	for p in j.P: if p.s < 3: p.s = 3; j.done += 1

# ---------- memotong ----------
func cut_begin(item: Node3D, f: String, base_x: float) -> void:
	var a := 9.0; var b := -9.0; var h := 0.0
	for m in item.find_children("*", "VisualInstance3D", true, false): var bb: AABB = m.global_transform * m.get_aabb(); a = minf(a, bb.position.x); b = maxf(b, bb.end.x); h = maxf(h, bb.end.y - K.BOARD.y)
	cut = {"q":0,"ph":1.0,"x":b,"x0":a,"x1":b,"top":h,"f":f,"hit":false,"on":true,"z":item.global_position.z,"d":.24}
	var knife: bool = f in ["i", "d", "c", "p", "k", "s"]
	if knife: await equip("pisau"); A.follow(0, "chop", _knife, .22, "Chop"); A.pose(1, "claw", 10.0); A.follow(1, "claw", _claw, .35, "Hold")
	elif f == "h":
		var P = K.BOARD + Vector3(-.0, 0, .01); A.pose(1, "cup"); A.at(1, "mor", mortar.position + Vector3(-.06, .03, 0), A.euler(1, Vector3(4, 10, -60)), Vector3(0, -.03, -.09), .3, "Reach"); await w(.28)
		A.follow(1, "mortar", func(): return [mortar.global_position + Vector3(-.055, .032, .01), A.euler(1, Vector3(4, 10, -62)), Vector3(0, -.026, -.092)], .1, "Hold"); g.create_tween().tween_property(mortar, "position", P, .35).set_trans(Tween.TRANS_SINE); await w(.3); await equip("ulekan"); A.follow(0, "pestle", _pestle, .25, "Scrape")
	else: await unequip(); A.pose(0, "flat"); A.pose(1, "flat" if f != "e" else "cup"); A.follow(0, "press", _press.bind(0), .25, "Rotate"); A.follow(1, "press1", _press.bind(1), .3, "Rotate")

func stroke() -> void: cut.q += 1        # semua ketukan dihitung; antrean panjang dipercepat di cut_tick

func _knife() -> Array:
	var ph: float = cut.ph; var rest: float = cut.top + .012; var y := rest; var z := 0.0; var pt := 0.0
	if ph < .28: var u := sin(ph / .28 * PI / 2); y = rest + .020 * u; z = .014 * u; pt = 5.0 * u
	elif ph < .62: var u2 := (ph - .28) / .34; u2 = u2 * u2 * (3.0 - 2.0 * u2); y = lerpf(rest + .020, .0008, u2); z = lerpf(.014, -.016, u2); pt = lerpf(5.0, -1.0, u2)
	elif ph < .70: y = .0008; z = -.016; pt = -1.0
	else: var u3 := smoothstep(.70, 1.0, ph); y = lerpf(.0008, rest, u3); z = lerpf(-.016, 0.0, u3); pt = lerpf(-1.0, 0.0, u3)
	var r := q(pt, -26, -32); return [Vector3(cut.x + .0015, K.BOARD.y + y, cut.z + z), r, A.mount("pisau") * Hands.TIPS.pisau]

func _claw() -> Array:
	var tp := Vector3.ZERO; for f in [0, 1, 2]: tp += A.A[1].fing._pts(f, Pose.POSE.claw[f])[4] / 3.0
	var tilt := sin(A.clock * 1.7) * 1.2; var hx := maxf(cut.x - .020, cut.x0 + .004); return [Vector3(hx, K.BOARD.y + maxf(cut.top * .92, .012) + .006, cut.z + .004), q(-24 + tilt, -34, 4), tp * A.sc]

func _pestle() -> Array:
	var ph: float = cut.ph; var a: float = A.clock * 2.2; var y := .034 + (.028 * sin(ph / .45 * PI) if ph < .45 else -.014 * sin((ph - .45) / .55 * PI)); var rr := .012
	return [mortar.global_position + Vector3(cos(a) * rr, y - .012, sin(a) * rr), q(4, 16, -80 + 5 * sin(a)), A.mount("ulekan") * Hands.TIPS.ulekan]

func _press(i: int) -> Array:
	var ph: float = cut.ph; var s: float = A.A[i].side; var lag := .0 if i == 0 else .12; var u := sin(clampf(ph - lag, 0, 1) * PI); var top := maxf(cut.top, .012); var x: float = (cut.x0 + cut.x1) * .5 + s * .035
	if cut.f == "e": return [Vector3(x + s * .012, K.BOARD.y + .10 - .03 * u, cut.z + .01), A.euler(i, Vector3(-6, 18, -40)), Vector3(0, -.032, -.12) * A.sc]
	return [Vector3(x, K.BOARD.y + top + .035 * (1.0 - u) + .004, cut.z + .012 * s * u), A.euler(i, Vector3(-4, 12, 4)), Vector3(0, -.026, -.085) * A.sc]

func cut_tick(dt: float) -> void:
	if not cut.on: return
	if cut.ph >= 1.0:
		if cut.q > 0: cut.q -= 1; cut.ph = 0.0; cut.hit = false; cut.d = .25 if cut.q == 0 else (.16 if cut.q < 3 else .11)
		else: return
	cut.ph = minf(1.0, cut.ph + dt / cut.d)
	if not cut.hit and cut.ph >= .62: cut.hit = true; g.cut_event()

func cut_end() -> void:
	cut.on = false
	if cut.f == "h": g.create_tween().tween_property(mortar, "position", Vector3(-.93, K.TOP, -.40), .4).set_trans(Tween.TRANS_SINE).set_delay(.25)

func peel(item: Node3D, under: Node3D, flesh: Color) -> void:
	await equip("pengupas"); var a := 9.0; var b := -9.0; var h := 0.0; var z: float = item.global_position.z
	for m in item.find_children("*", "VisualInstance3D", true, false): var bb: AABB = m.global_transform * m.get_aabb(); a = minf(a, bb.position.x); b = maxf(b, bb.end.x); h = maxf(h, bb.end.y - K.BOARD.y)
	cut = {"q":0,"ph":1.0,"x":b,"x0":a,"x1":b,"top":h,"f":"","hit":false,"on":false,"z":z,"d":.2}; A.pose(1, "claw"); A.follow(1, "claw", func(): return [Vector3(a + .008, K.BOARD.y + h * .8 + .006, z + .004), q(-22, -36, 4), _claw()[2]], .3, "Hold")
	var c: Vector3 = A.mount("pengupas") * Hands.TIPS.pengupas; under.visible = true; Mk.clip(item, b + .01, 1.0, flesh); Mk.clip(under, b + .01, -1.0, flesh); var n := 5; var x := b
	for i in n:
		var x2 := lerpf(b, a, float(i + 1) / n); A.at(0, "pe%da" % i, Vector3(x + .012, K.BOARD.y + h + .012, z - .01 + .006 * (i % 3)), q(-14, -20, 14), c, .13, "Peel", .2); await w(.12)
		A.at(0, "pe%db" % i, Vector3(x2 + .006, K.BOARD.y + h + .001, z - .01 + .006 * (i % 3)), q(-18, -26, 16), c, .15, "Peel", 0.0); Sfx.play("peel", .7, Vector3(x, K.BOARD.y, z))
		for s in 4: await w(.035); var xs := lerpf(x, x2, (s + 1) / 4.0); Mk.clip(item, xs, 1.0, flesh); Mk.clip(under, xs, -1.0, flesh)
		x = x2
	A.at(0, "peup", K.BOARD + Vector3(.09, .10, .06), q(-10, -20, 6), c, .22, "Return"); await w(.12)

# ---------- cuci & lap ----------
func wash(has: bool) -> void:
	var P: Vector3 = K.SINK + Vector3(-.02, .075, -.115); var t0: float = A.clock
	if has:
		var p: Dictionary = A.held_p; var r: Quaternion = A.euler(0, Vector3(6, 24, -52)); var c: Vector3 = A.contact(0, p)
		A.follow(0, "washR", func(): var t: float = A.clock - t0; return [P + Vector3(.018 * sin(t * 4.1), .008 * sin(t * 6.3), .010 * cos(t * 3.7)), r * q(9.0 * sin(t * 3.3), 0, 22.0 * sin(t * 2.6)), c], .4, "Wash"); A.pose(1, "cup")
		A.follow(1, "washL", func(): var t: float = A.clock - t0; return [P + Vector3(-.012 - p.r + .014 * sin(t * 7.0), .014 * cos(t * 5.0), .012 * sin(t * 6.1 + 1.0)), A.euler(1, Vector3(4 + 8 * sin(t * 5.0), 26, -58 + 14 * sin(t * 4.4))), Vector3(0, -.028, -.10) * A.sc], .45, "Wash")
	else:
		A.pose(0, "cup"); A.pose(1, "cup")
		for i in 2: A.follow(i, "wash%d" % i, func(): var t: float = A.clock - t0; var s: float = A.A[i].side; return [P + Vector3(s * .012 + .012 * sin(t * 8.0 + i * PI), .012 * s + .006 * cos(t * 6.0), .016 * sin(t * 8.0 + i * PI)), A.euler(i, Vector3(-4, 44, -34 + s * 26 + 12 * sin(t * 4.0))), Vector3(0, -.030, -.10) * A.sc], .4, "Wash")

func wipe() -> void:
	A.pose(0, "flat"); var cl := Mk.put(A.A[0].rig.palm, Mk.blob(.045, .007, .055, .2, 3, 18, .7), Mk.food(Color("dfe6ea"), 200, .05, .06), Vector3(0, -.036, -.115) * A.sc); var t0: float = A.clock; A.pose(1, "flat")
	A.at(1, "platehold", K.PLATE + Vector3(-.155, .022, .05), A.euler(1, Vector3(-10, 30, -28)), Vector3(0, -.02, -.12), .4, "Hold")
	A.follow(0, "wipe", func(): var a: float = -.9 + (A.clock - t0) * 6.2; return [K.PLATE + Vector3(cos(a) * .124, .030, sin(a) * .118), q(-8, 6 + 10 * sin(a), 2), Vector3(0, -.040, -.115) * A.sc], .35, "Clean"); await w(1.35); cl.queue_free()

# ---------- mengangkat alat masak & menyajikan ----------
func _move_body(n: Node3D, x: Transform3D, T: float, arc: float) -> void:
	var a := n.transform; var f := func(v: float): var s := Motion.mj(v) as float; n.transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(x.basis.get_rotation_quaternion(), s)), a.origin.lerp(x.origin, s) + Vector3(0, arc * sin(PI * s), arc * .8 * sin(PI * s)))
	var tw = g.create_tween(); tw.tween_method(f, 0.0, 1.0, T); await w(T)

func serve_from(k: String, begin: Callable, land: Callable) -> void:
	var b: Node3D = g.body[k]; var home := b.transform; var v = g.V[k]; var vw = g.VV[k]; var mass: float = v.total() + {"pan":1100.0, "pot":1500.0, "oven":700.0}[k]; var sl := W.slow(mass); var t := target("plate")
	if k == "pan": await equip("spatula"); hold_handle(.3)
	elif k == "pot": await unequip(); hold_ears(true)
	else:
		await unequip()
		for i in 2: var s: float = A.A[i].side; var c := Vector3(0, -.010 - .0225 * A.sc, -.09 * A.sc); A.pose(i, A.A[i].fing.solve(c / A.sc - Vector3(.02, 0, 0), c / A.sc + Vector3(.02, 0, 0), .006)); A.follow(i, "tray%d" % i, func(): var x: Transform3D = b.global_transform; return [x * Vector3(s * .225, .004, .06), x.basis.get_rotation_quaternion() * A.euler(i, Vector3(0, 8, -40)), c], .4, "Hold")
	await hit(0, .42) if k != "pan" else await hit(1, .42)
	for a in A.A: a.load = mass * .5
	# angkat dulu, baru pindah: benda berat bergerak lebih pelan
	await _move_body(b, home.translated(Vector3(0, .05, .02)), .24 * sl, 0.0); g.go_focus("plate"); var ride = g.create_tween(); var fx: float = g.tpos.x; g.tpos.x = home.origin.x + .1; ride.tween_property(g, "tpos:x", fx, .5 * sl).set_trans(Tween.TRANS_SINE)
	var lp: Vector3 = {"pan":Vector3(.142, .052, 0), "pot":Vector3(.112, .131, 0), "oven":Vector3(.20, .008, 0)}[k]; var lipw: Vector3 = K.PLATE + Vector3(-.045 if k != "oven" else -.02, .085 if k != "pot" else .10, 0)
	var tilt0 := Basis(Vector3(0, 0, 1), -.12); if k == "pan": A.follow(0, "scoop", func(): return [b.global_transform * Vector3(-.05, .03, .02), q(-20, -10, 8), A.mount("spatula") * Hands.TIPS.spatula], .3, "Scrape")
	await _move_body(b, Transform3D(tilt0, lipw - tilt0 * lp), .55 * sl, .06)
	var full := {"pan":-.86, "pot":-1.28, "oven":-.60}[k] as float; var T1 := .5 * sl; var bs: Array = v.batches; var liq: float = v.water; var col := Color(.85, .62, .28); if vw.raws != Color.WHITE and vw.sauce.a > .1: col = vw.raws
	# isi alat masak diserahkan ke simulasi jatuh
	var src := Node3D.new(); vw.add_child(src); src.position = Vector3.ZERO; var pile := Node3D.new(); src.add_child(pile)
	for gk in vw.groups: var mi: MultiMeshInstance3D = vw.groups[gk].mi; vw.remove_child(mi); pile.add_child(mi)
	vw.groups = {}; if vw.mound: vw.mound.visible = false
	var f := [false]; var ld := _once.bind(f, begin, land)
	var lx := lp.x; var jb = null
	if pile.get_child_count() > 0: jb = tr.spill(src, pile, t, Vector3(lx, 0, 0), ld, .55); jb.tilt = .42
	var tw = g.create_tween(); tw.tween_method(func(a: float): var B := Basis(Vector3(0, 0, 1), a); b.transform = Transform3D(B, lipw - B * lp), -.12, full, T1).set_trans(Tween.TRANS_SINE)
	if k == "pan": A.follow(0, "scoop2", func(): var ph: float = A.clock * 6.0; return [b.global_transform * Vector3(.01 - .075 * cos(ph), .024 + .022 * maxf(0.0, -sin(ph)), .018 * sin(ph * .5)), q(-20, -14, 6), A.mount("spatula") * Hands.TIPS.spatula], .2, "Scrape")
	var e := 0.0; Sfx.play("plating", .6, K.PLATE)
	while e < T1 + (.9 if liq > 60 else .35) or (jb and jb.done < jb.n and e < 2.6):
		e += g.get_process_delta_time(); if liq > 60: tr.flow(b.global_transform * lp, (b.global_basis.x - b.global_basis.y * .2).normalized(), t.c.y + .02, clampf((absf(b.rotation.z) - .55) / .4, 0, 1) * 1.8, col)
		await g.get_tree().process_frame
	if jb: await _drain(jb, .01)
	if not f[0]: begin.call()
	land.call(1.0, t.c); tr.stop_flow(); src.queue_free(); for a in A.A: a.load = 300.0
	await _move_body(b, Transform3D(tilt0, lipw - tilt0 * lp + Vector3(0, .03, 0)), .24, 0.0)
	# kembalikan alat ke tempatnya, mata pemain tetap ke piring
	A.pose(0, "idle", 6.0) if k != "pot" and k != "pan" else null
	await _move_body(b, home, .6, .06); Sfx.play("pan_set" if k != "oven" else "drawer", .7, b.global_position); for a in A.A: a.load = 0.0
	A.pose(1, "open")
	if k == "pan": await unequip()

func scoop(v, vw) -> Array:
	## saringan: celup, sendok, angkat, tiriskan
	await equip("saringan"); var b: Node3D = g.body[g.active]; var y0: float = .06 if g.active == "pot" else .035; var up: float = .20 if g.active == "pot" else .12; var c: Vector3 = A.mount("saringan") * Hands.TIPS.saringan
	if g.active == "pan": hold_handle()
	A.at(0, "sc1", b.global_position + Vector3(-.03, up, .02), q(-26, -14, 6), c, .3, "Move"); await w(.28); A.at(0, "sc2", b.global_position + Vector3(-.03, y0, .02), q(-34, -14, 10), c, .22, "Scrape", 0.0); await w(.2); A.at(0, "sc3", b.global_position + Vector3(.03, y0, .0), q(-20, -14, 6), c, .22, "Scrape", 0.0); Sfx.play("spatula", .4, b.global_position); await w(.2)
	var m: Dictionary = v.take_solids(); vw.sync(); if m.is_empty(): return [m, null]
	var pl: Node3D = g._mix_pile(m.mix); pl.position = Vector3(0, -.026, -.195); A.tool_node.add_child(pl); A.at(0, "sc4", b.global_position + Vector3(.02, up + .03, .02), q(-16, -14, 0), c, .4, "Lift", 0.0); await w(.55); return [m, pl]

# ---------- aduk ----------
func stir(dt: float, piv: Vector3, act: String) -> Vector2:
	## lintasan melingkar yang berubah-ubah; makin berat isi, makin pelan
	var load_: float = g.V[act].total() / 900.0; var om := 5.0 / (1.0 + load_ * .55); g.stir_ang += dt * om * (1.0 + .22 * sin(A.clock * .9)); var a: float = g.stir_ang; var rr := (.050 if act == "pan" else .042) + .012 * sin(a * .31) + .006 * sin(a * .77)
	var p := Vector2(cos(a) * rr + .010 * sin(a * .43), sin(a) * rr * .85 + .012 * cos(a * .29)); var scoop_ := pow(maxf(0.0, sin(a * .5)), 14.0); var h: float = -sin(a); var y := .0095 + .030 * scoop_ if act == "pan" else .04 + .03 * scoop_
	var r := q(-24 - 7 * cos(a) , -8 + 9 * sin(a + .5), 5 + 7 * h * .6 - 26 * scoop_) if act == "pan" else q(-44, -10 + 8 * sin(a), 20 + 5 * h)
	A.at(0, "stir_" + act, piv + Vector3(p.x, y, p.y), r, A.mount("spatula") * Hands.TIPS.spatula, .25, "Flip" if scoop_ > .4 else "Stir"); return p

func pour_strainer(k: String, begin: Callable, land: Callable, tg := {}) -> void:
	var t: Dictionary = target(k) if tg.is_empty() else tg; var tn: Node3D = A.tool_node; var pl: Node3D = tn.get_meta("pile"); var an := Node3D.new(); tn.add_child(an); an.position = Vector3(0, -.03, -.195); var gt := pl.global_transform; tn.remove_child(pl); an.add_child(pl); pl.global_transform = gt
	if k == "pan": hold_handle()
	elif k == "pot": hold_ears(false)
	var c: Vector3 = A.mount("saringan") * Hands.TIPS.saringan; var C: Vector3 = t.c + Vector3(.03, t.get("rim", .04) + .075, .01); var r0 := q(-16, -14, 0); A.at(0, "ps1", C, r0, c, dur(0, C), "Transfer"); await w(dur(0, C) * .95); var s := [0.0]
	A.follow(0, "ps2", func(): return [C, Quaternion((Basis(r0) * A.mount("saringan").basis * Vector3(0, 0, 1)).normalized(), s[0]) * r0, c], .1, "Pour"); var tw = g.create_tween(); tw.tween_method(func(v): s[0] = v, 0.0, 1.75, .5).set_trans(Tween.TRANS_SINE)
	var f := [false]; var jb = tr.spill(an, pl, t, Vector3(-.056, 0, 0), _once.bind(f, begin, land), .4); await w(.6); await _drain(jb, 1.3)
	if not f[0]: begin.call()
	land.call(1.0, t.c); var tw2 = g.create_tween(); tw2.tween_method(func(v): s[0] = v, 1.75, 0.0, .3); await w(.25); an.queue_free(); await unequip()

func gather(pile: Node3D, it: Dictionary) -> void:
	## tangan kiri memegang mangkuk, tangan kanan meraup potongan dan menjatuhkannya ke mangkuk, lalu mangkuk dioper
	await unequip(); var e := it.duplicate(); e.bowl = true; var nd := node_for(e); var n: Node3D = nd[0]; var inner: Node3D = nd[2]; inner.visible = false; g.add_child(n); var bp: Vector3 = K.BOARD + Vector3(-.155, .012, .13); n.global_position = Vector3(-1.13, K.TOP, -.34)
	var cb: Vector3 = Vector3(0, -(.052 + .0215 * A.sc), -.086 * A.sc); A.wrap(1, nd[1], .015); var lp := [n.global_position]; A.follow(1, "gb", func():
		if is_instance_valid(n) and n.is_inside_tree(): lp[0] = n.global_position
		return [lp[0] + Vector3(0, .026, 0), A.euler(1, Vector3(8, 26, -62)), cb]
	, .3, "Reach")
	var P: Vector3 = pile.global_position; var cr = Vector3(0, -.034, -.125) * A.sc; A.pose(0, "cup"); A.at(0, "ga1", P + Vector3(.05, .05, .02), q(-14, 28, 6), cr, .34, "Reach"); await w(.3); A.wrap(1, nd[1]); g.create_tween().tween_property(n, "global_position", bp, .34).set_trans(Tween.TRANS_SINE)
	A.at(0, "ga2", P + Vector3(.012, .012, .0), q(-18, 34, 8), cr, .2, "Scrape", 0.0); await w(.2); A.pose(0, "fist", 6.0); var off := pile.global_position - wrist(0); var hold := [true]
	A.at(0, "ga3", bp + Vector3(.015, .105, -.005), q(-10, 34, 4), cr, .36, "Transfer", .1); var t0: float = A.clock
	while A.clock - t0 < .34: pile.global_position = pile.global_position.lerp(A.A[0].rig.palm.global_transform * (cr + Vector3(0, -.018, 0)), .35); pile.scale = pile.scale.lerp(Vector3(.62, .8, .62), .2); await g.get_tree().process_frame
	A.pose(0, "open", 20.0); var h := Node3D.new(); g.add_child(h); h.global_position = pile.global_position; var gt := pile.global_transform; pile.get_parent().remove_child(pile); h.add_child(pile); pile.global_transform = gt
	var jb = tr.spill(h, pile, {"c":bp + Vector3(0, .008, 0), "r0":.026, "r1":.054, "h":.042, "top":.004}, Vector3(.001, 0, 0), Callable(), .12)
	for x in jb.P: x.s = 2; x.v = Vector3(0, -.05, 0)
	await _drain(jb, .55); h.queue_free(); inner.visible = true; n.set_meta("pile", inner); await grab(n, nd[1], "Grab"); A.pose(1, "open"); idle(1)

func open_door() -> void:
	## tangan kiri memegang gagang dan menarik pintu mengikuti engselnya
	var d: Node3D = K.fridge_door; var c := Vector3(0, -(.011 + .0215 * A.sc), -.088 * A.sc); var cp = c / A.sc; A.pose(1, A.A[1].fing.solve(cp - Vector3(.04, 0, 0), cp + Vector3(.04, 0, 0), .0115))
	A.follow(1, "door", func(): return [d.global_transform * Vector3(-.82, .02, .05), Quaternion(Vector3.UP, d.rotation.y * .45) * A.euler(1, Vector3(4, 4, -84)), c], .42, "Reach"); await hit(1, .42); Sfx.play("fridge", .8, d.global_position); var tw = g.create_tween(); tw.tween_property(d, "rotation_degrees:y", 100.0, .8).set_trans(Tween.TRANS_SINE); await w(.42); A.pose(1, "open"); A.move(1, "dooroff", idle_wrist(1), q(-12, -12, 20), .4, "Release")

func idle_wrist(i: int) -> Vector3:
	var s: float = A.A[i].side; var b := Basis(Vector3.UP, A.body.yaw); var dn := clampf(-g.cam.rotation_degrees.x / 55.0, 0.0, 1.0); var p: Vector3 = g.cpos + b * Vector3(s * lerpf(.185, .20, dn), lerpf(-.35, -.36, dn) + .003 * sin(A.clock * 1.3 + i), lerpf(-.33, -.17, dn) + (.012 if i == 0 else -.008))
	p.y = lerpf(p.y, maxf(p.y, K.TOP + .065), clampf((-.08 - p.z) / .20, 0, 1))
	return p

func idle(i: int) -> void:
	var s: float = A.A[i].side; A.move(i, "idle", idle_wrist(i), Quaternion(Vector3.UP, A.body.yaw) * A.euler(i, Vector3(-14 + (2.0 if i == 0 else -1.0), 14 + (3.0 if i == 1 else 0.0), -34)), .55, "Idle"); A.pose(i, "idle", 6.0)
