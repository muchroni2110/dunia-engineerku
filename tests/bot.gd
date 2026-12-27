extends Node
## Robot pemain: menjalankan game asli lewat tombol yang disarankan sampai hidangan dinilai.
## BOT="id[,id]" godot --path . ; SHOT=dir untuk tangkapan layar
var m; var ids: Array = []; var shots := 0; var dir := ""
func snap(n: String) -> void:
	if dir == "": return
	RenderingServer.render_loop_enabled = true
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir + "/" + n + ".png")
	RenderingServer.render_loop_enabled = false
func _ready() -> void:
	m = get_parent(); dir = OS.get_environment("SHOT"); G.s.seen_help = true; Engine.max_fps = 0
	if OS.has_environment("CHEF"): G.s.chef = OS.get_environment("CHEF")
	if OS.has_environment("KIT"): G.s.kitchen = OS.get_environment("KIT")
	if dir != "": RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(.5).timeout
	for s in OS.get_environment("SCR").split(",", false):
		m.show_screen(s); RenderingServer.render_loop_enabled = true
		for i in 170: await get_tree().process_frame; if m.thumbs.queue.is_empty() and i > 4: break
		await snap("scr_" + s)
	var bad := 0
	for id in OS.get_environment("BOT").split(",", false):
		var md := {"t":"recipe","r":id}
		if id.contains("."):
			for c in Db.chapters: for q in c.m: if q.id == id: md = {"t":"mission","r":q.r,"m":q}
		if id == "resto": md = {"t":"resto","r":""}
		m.start_mode(md); await play(id); var g = m.cook
		printerr(("OK " if g.over else "MACET "), id, " nilai=", int(g.last.get("total", -1)), " waktu=", int(g.t_real), "d goals=", g.check_goals(g.last) if md.has("m") else "", " kurang=", g.last.get("why", []).map(func(x): return x[0]) if g.last.get("total", 0) < 85 else "")
		if not g.over: bad += 1; printerr("   langkah: ", g.run.steps[g.run.i] if g.run and not g.run.done() else "-", " sug=", g.sug, " hand=", g.hand.get("id", ""), " board=", g.board.get("id", ""), " pan=", g.V.pan.T, " ", g.V.pan.water, " pot=", g.V.pot.T)
		await snap("done_" + id)
	if Sfx.log_on: printerr("BUNYI ", Sfx.history.reduce(func(a, x): a[x] = a.get(x, 0) + 1; return a, {}))
	printerr("BOT selesai, macet=", bad); get_tree().quit(bad)
func play(id: String) -> void:
	var g = m.cook; var n := 0; var last := ""; var stirc := 0
	while not g.over and g.t_real < 900:
		await get_tree().create_timer(.12).timeout
		if g != m.cook or g.over: break
		if g.busy: continue
		g.speed = 4.0; g.refresh(); var a: Dictionary = g.sug; var s: String = a.get("act", ""); var v: String = a.get("v", g.active)
		if g.rec.is_empty():
			if s == "shelf": g.take(["wortel","tomat","timun","kentang","b_merah","cabai","kol"][n % 7])
			elif s == "heat": g.V.pan.level = clampf((165 - 28.0) * 4.5 / 260.0 + (165 - g.V.pan.T) / 14.0, 0, 6)
			elif s != "": g.act(s)
			n += 1; continue
		for k in ["pan","pot","oven"]:
			var want := 0.0; var st: Dictionary = g.run.steps[g.run.i] if not g.run.done() else {}
			if st.get("v", "") == k:
				match st.a:
					"heat": want = st.x + 12
					"boil", "reduce": want = 400
					"add": want = 110 if g.V[k].T > 60 else 0
					"emul": want = 110
					"cook": want = 235 if k == "oven" else (300 if g.V[k].bath() else {"c":165,"b":185,"t":150}[st.m])
			var lv: float = (want - 28.0) / 232.0 * 6.0 if k == "oven" else ((want - 28.0) * 4.5 / 260.0 + (want - g.V[k].T) / 14.0 if want > 0 else 0.0)
			if st.get("a", "") == "cook" and g.V[k].bath() and g.V[k].T > 98: lv = 2.2
			g.V[k].level = clampf(lv, 0, 6)
		if s in ["stir", "heat"]:
			stirc += 1; if g.active in ["pan", "pot"]: g.stirring = g.focus in ["pan", "pot"] and (stirc % 4 < 3)
			if stirc % 4 == 1: g.tip_once_stir()
			if dir != "" and s == "stir" and stirc % 14 == 6 and shots < 9: g.live_shot = true; await snap("cook_%s_%d" % [id, shots]); shots += 1
			continue
		g.stirring = false
		if dir != "" and s != last and (s in ["serve","finish"] or (s.begins_with("to_") and stirc < 3 and s != "to_board")): await get_tree().create_timer(.5).timeout; await snap("st_%s_%s" % [id, s])
		last = s
		if s == "row": if dir != "" and shots == 0 and n > 4: await snap("prep_" + id); shots += 1
		if s == "row": g.fetch(a.row)
		elif s == "strain": g.active = v; g.strain()
		elif s == "serve": g.active = v; g.act("serve")
		elif s != "":
			g.act(s)
			if s == "chop" and dir != "" and n % 9 == 4 and shots < 6: await snap("chop_%s_%d" % [id, n])
		n += 1
