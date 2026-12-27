extends Node
## Uji 10 skenario gerak lengan: mengukur sendi, kontak, dan kehalusan, serta mengambil rangkaian gambar.
## godot --path . --fixed-fps 60 res://tests/arms_qa.tscn   (SHOT=dir untuk gambar, ONLY=3,5)
# render_loop dimatikan di antara gambar: hanya aman bersama --fixed-fps
var M; var g; var rec := false; var m := {}; var dir := ""; var shots := 0; var every := 9; var fc := 0; var cp0 := Vector3.ZERO; var pw := [Vector3.ZERO, Vector3.ZERO]; var pv := [Vector3.ZERO, Vector3.ZERO]; var names: Array = []
func _ready() -> void:
	dir = OS.get_environment("SHOT"); G.s.seen_help = true; G.s.kitchen = "rumah"; G.s.chef = OS.get_environment("CHEF") if OS.has_environment("CHEF") else "f"; G.s.sleeve = "pendek"
	M = load("res://scripts/main.gd").new(); add_child(M); if dir != "": RenderingServer.render_loop_enabled = false
	await w(.3); var only := OS.get_environment("ONLY"); var bad := 0
	var T := ["Ambil tomat dari rak","Ambil pisau","Potong bawang putih","Potong wortel","Tuang bahan ke wajan","Tuang minyak","Aduk di wajan","Angkat panci dua tangan","Cuci sayuran","Sajikan ke piring","Kulkas & kupas"]
	for i in range(1, T.size() + 1):
		if only != "" and not str(i) in only.split(","): continue
		M.start_mode({"t":"free","r":"free"}); g = M.cook; g.ever_clean = true; g.clean = true; if dir != "": M.hud.modulate.a = 0.0
		m = {"flex":0.0,"dev":0.0,"twmin":9.0,"twmax":-9.0,"elb":0.0,"elbmin":9.0,"stretch":0.0,"err":0.0,"cont":0.0,"counter":0.0,"vmax":0.0,"jump":0.0,"amax":0.0,"pen":0.0,"through":0}; await w(.9); for kk in ["flex","dev","elb","stretch","counter","jump","vmax","cont"]: m[kk] = 0.0
		m.twmin = 9.0; m.twmax = -9.0; m.elbmin = 9.0; names = []; fc = 0; shots = 0
		await call("t%d" % i); rec = false; await w(.1); m.through = g.I.tr.stats.through
		var ok: bool = m.flex < 1.25 and m.dev < .60 and m.twmin > -.4 and m.twmax < 3.1 and m.elb < 2.65 and m.stretch < .035 and m.cont < .002 and m.jump < .09 and m.counter < .012 and m.through == 0 and m.pen < .006
		if not ok: bad += 1
		printerr("%s %2d %-24s pergelangan %d/%d°  putar %d..%d°  siku %d..%d°  celah %.1fmm  regang %.0fmm  tembus-meja %.0fmm  jari-tembus %.1fmm  v %.1fm/s  lompat %.0fmm" % ["OK  " if ok else "GAGAL", i, T[i - 1], rad_to_deg(m.flex), rad_to_deg(m.dev), rad_to_deg(m.twmin), rad_to_deg(m.twmax), rad_to_deg(m.elbmin), rad_to_deg(m.elb), m.cont * 1000, m.stretch * 1000, m.counter * 1000, m.pen * 1000, m.vmax, m.jump * 1000])
	printerr("QA selesai gagal=", bad); get_tree().quit(bad)
func w(t: float): return get_tree().create_timer(t).timeout
func on(n: int) -> void: rec = true; every = n; fc = 0
func idle() -> void:
	await w(.05)
	while g.busy or g.tooling: await get_tree().process_frame
func _process(dt: float) -> void:
	if g == null or not is_instance_valid(g) or m.is_empty(): return
	for i in 2:
		var a = g.hands.A[i]; var k: Dictionary = a.ik.m; var sk: Skeleton3D = a.rig.sk; var x: Dictionary = a.rig.ix
		m.flex = maxf(m.flex, absf(k.flex)); m.dev = maxf(m.dev, absf(k.dev)); m.twmin = minf(m.twmin, k.twist); m.twmax = maxf(m.twmax, k.twist); m.elb = maxf(m.elb, k.elbow); m.elbmin = minf(m.elbmin, k.elbow); m.stretch = maxf(m.stretch, k.stretch); m.err = maxf(m.err, k.err)
		var S := sk.get_bone_global_pose(x.upper_arm).origin; var E := sk.get_bone_global_pose(x.forearm).origin; var W := sk.get_bone_global_pose(x.wrist).origin
		m.cont = maxf(m.cont, maxf(absf(S.distance_to(E) - a.rig.U), absf(E.distance_to(W) - a.rig.F)))
		for t in [0.0, .33, .66, 1.0]: var p := E.lerp(W, t); if p.z < -.36 and p.z > -1.1 and (p.x > -1.45): m.counter = maxf(m.counter, g.K.TOP + .02 - p.y)
		if pw[i] != Vector3.ZERO and rec:
			var d: float = (W - pw[i] - (g.cpos + g.hands.body.lean - cp0)).length(); m.jump = maxf(m.jump, d); m.vmax = maxf(m.vmax, d / maxf(dt, .001))
			if d > .06 and names.size() < 5: names.append(1); printerr("   lompat ", snappedf(d, .001), " tangan", i, " ", a.mo.key, " t=", snappedf(a.mo.t, .01), "/", snappedf(a.mo.T, .01), " stretch=", snappedf(k.stretch, .01), " vel=", a.mo.vel.snapped(Vector3.ONE * .1))
		pw[i] = W
	cp0 = g.cpos + g.hands.body.lean
	if g.hands.held and not g.busy: var c = g.hands.cap(0, g.hands.held_p); m.pen = maxf(m.pen, g.hands.A[0].fing.penetration(g.hands.A[0].pose.cur, c[0], c[1], c[2]) if g.hands.A[0].mo.done() else 0.0)
	if rec and dir != "":
		fc += 1
		if fc % every == 0 and shots < 16: shots += 1; _snap("t%s_%02d" % [OS.get_environment("ONLY") if not "," in OS.get_environment("ONLY") else "x", shots])
func _snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true; RenderingServer.force_draw(false); var im := get_viewport().get_texture().get_image(); im.resize(640, 360); im.save_jpg(dir + "/" + n + ".jpg", .85); RenderingServer.render_loop_enabled = false
func have(id: String, f := "", b := true) -> int:
	var i: int = g.free_bowl(); var it: Dictionary = g.item(id, {"minyak":28.0,"wortel":120.0,"nasi":300.0}.get(id, 40.0)); it.f = f; it.washed = true; it.peeled = true; if b: it.bowl = true
	g.K.bowls[i].it = it; g._bowl_view(i); return i
func t1() -> void: on(7); g.take("tomat"); await idle(); await w(.5)
func t2() -> void: g.go_focus("board"); await w(.5); on(4); g._equip("pisau"); await idle(); await w(.4)
func _cut(id: String, f: String, n: int) -> void:
	g.board = g.item(id, 80.0 if id == "wortel" else 8.0); g.board.washed = true; g.board.peeled = true; g._board_view(); g.go_focus("board"); await w(.4); on(n); g.choose_form(f); await idle()
	while g.board.has("cf"): g.chop(); await w(.30)
	await idle(); await w(.2)
func t3() -> void: await _cut("b_putih", "c", 14)
func t4() -> void: await _cut("wortel", "i", 13)
func t5() -> void: var i := have("b_bombay", "d"); g.grab_bowl(i); await idle(); await w(.2); on(6); g.to_vessel("pan"); await idle(); await w(.2)
func t6() -> void: var i := have("minyak", "", false); g.go_focus("board"); on(8); g.grab_bowl(i); await idle(); g.to_vessel("pan"); await idle()
func t7() -> void:
	for q in [["minyak", 28.0, ""], ["nasi", 350.0, ""], ["wortel", 80.0, "d"]]: var it: Dictionary = g.item(q[0], q[1]); it.f = q[2]; g.V.pan.add(it)
	g.VV.pan.sync(); g.V.pan.level = 3; g.active = "pan"; g.go_focus("pan"); await w(.4); on(11); g.stirring = true; await w(3.2); g.stirring = false; await idle()
func t8() -> void:
	for q in [["air", 700.0, ""], ["kunyit", 3.0, ""], ["ayam", 200.0, "p"], ["wortel", 100.0, "i"]]: var it: Dictionary = g.item(q[0], q[1]); it.f = q[2]; g.V.pot.add(it)
	g.VV.pot.sync(); g.active = "pot"; g.go_focus("pot"); await w(.4); on(16); g.serve(); await idle(); await w(.3)
func t9() -> void: g.take("tomat"); await idle(); on(9); g.wash(); await idle(); await w(.2)
func t10() -> void:
	for q in [["minyak", 28.0, ""], ["nasi", 350.0, ""], ["wortel", 80.0, "d"], ["kecap", 30.0, ""]]: var it: Dictionary = g.item(q[0], q[1]); it.f = q[2]; g.V.pan.add(it)
	g.VV.pan.sync(); g.active = "pan"; g.go_focus("pan"); await w(.4); on(16); g.serve(); await idle(); await w(.3)
func t11() -> void: on(12); g.take("ayam"); await idle(); await g.stow(); g.board = g.item("wortel", 80.0); g._board_view(); g.go_focus("board"); await w(.3); await g.peel(); await w(.2)
