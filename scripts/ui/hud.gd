extends Control
## HUD memasak: daftar langkah, resep, tombol aksi kontekstual, api, joystick.
const UI := preload("res://scripts/ui/ui.gd")
var game; var main
var steps_box: VBoxContainer; var rec_box: VBoxContainer; var acts: HBoxContainer; var heat: PanelContainer; var heat_l: Label; var seg: Array = []; var info: Label; var bar_box: HBoxContainer; var hot: Array = []
var toast_l: PanelContainer; var pop: Control; var sci: PanelContainer; var tab := 0; var stick_on := false; var knob: Control; var stick: Control
var left: PanelContainer; var right: PanelContainer; var ord: HBoxContainer; var hintl: Label; var bars := {}; var a_key := ""; var lp_open := true; var rp_open := true; var goal_l: VBoxContainer

func _ready() -> void: UI.full(self); mouse_filter = MOUSE_FILTER_IGNORE

func build() -> void:
	UI.clear(self); bars = {}; a_key = ""; hot = []; seg = []; sci = null; toast_l = null; pop = null; acts = null; heat = null; hintl = null; heat_l = null
	var top := UI.hbox(8); top.set_anchors_preset(PRESET_TOP_WIDE); top.offset_left = 14; top.offset_top = 10; top.offset_right = -14; top.mouse_filter = MOUSE_FILTER_IGNORE; add_child(top)
	top.add_child(UI.button("", func(): confirm_exit(), "dark", "arrow-left")); top.add_child(UI.spacer())
	ord = UI.hbox(8); ord.mouse_filter = MOUSE_FILTER_IGNORE; top.add_child(ord); top.add_child(UI.spacer())
	top.add_child(UI.button("", func(): main.help(), "dark", "info")); top.add_child(UI.button("", func(): main.settings_popup(), "dark", "settings"))
	# panel kiri: langkah
	left = UI.panel(); left.position = Vector2(14, 66); left.custom_minimum_size.x = 292; add_child(left)
	var lv := UI.vbox(6); left.add_child(lv); var m: Dictionary = G.mode.get("m", {})
	var hd := Button.new(); hd.flat = true; hd.focus_mode = FOCUS_NONE; hd.alignment = HORIZONTAL_ALIGNMENT_LEFT; hd.text = m.get("n", game.rec.get("n", "Dapur Bebas")); hd.add_theme_font_override("font", UI.fnt()); hd.add_theme_font_size_override("font_size", 19); hd.add_theme_color_override("font_color", UI.CREAM); hd.pressed.connect(func(): lp_open = not lp_open; steps_box.visible = lp_open; goal_l.visible = lp_open; left.size.y = 0); hd.clip_text = true; lv.add_child(hd)
	goal_l = UI.vbox(3); lv.add_child(goal_l); steps_box = UI.vbox(3); lv.add_child(steps_box)
	# panel kanan: resep
	right = UI.panel(); right.set_anchors_preset(PRESET_TOP_RIGHT); right.offset_left = -318; right.offset_right = -14; right.offset_top = 66; right.grow_horizontal = GROW_DIRECTION_BEGIN; add_child(right); var rv := UI.vbox(6); right.add_child(rv)
	if not game.rec.is_empty():
		var h := UI.hbox(10); rv.add_child(h); h.add_child(main.thumbs.rect("r:" + game.rec.id, 52)); var hv := UI.vbox(0); hv.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(hv); hv.add_child(UI.label(game.rec.n, 18, UI.CREAM, true, true)); hv.add_child(UI.label("%d porsi · %d menit" % [game.rec.por, game.rec.prep + game.rec.cook], 14, Color(1, 1, 1, .65)))
		var tb := UI.hbox(6); rv.add_child(tb)
		for i in 2: var b := UI.button(["Bahan", "Langkah"][i], func(): tab = i; build_rec(), "dark", "", 15); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.custom_minimum_size.y = 36; tb.add_child(b)
	else: rv.add_child(UI.label("Masak bebas" if m.get("r", "free") != "" else "Tugas dapur", 18, UI.CREAM, true)); rv.add_child(UI.label("Ketuk bahan di rak atau kulkas untuk mengambilnya.", 15, Color(1, 1, 1, .7), false, true))
	rec_box = UI.vbox(2); rv.add_child(rec_box); build_rec()
	# joystick
	stick = Control.new(); stick.set_anchors_preset(PRESET_BOTTOM_LEFT); stick.offset_left = 26; stick.offset_top = -142; stick.offset_right = 142; stick.offset_bottom = -26; add_child(stick)
	var sbg := Panel.new(); sbg.add_theme_stylebox_override("panel", UI.sb(Color(.1, .12, .14, .5), 58, 1, Color(1, 1, 1, .3))); UI.full(sbg); sbg.mouse_filter = MOUSE_FILTER_IGNORE; stick.add_child(sbg)
	knob = Panel.new(); knob.add_theme_stylebox_override("panel", UI.sb(Color(1, 1, 1, .75), 21)); knob.size = Vector2(42, 42); knob.position = Vector2(37, 37); knob.mouse_filter = MOUSE_FILTER_IGNORE; stick.add_child(knob); stick.gui_input.connect(_stick)
	# hotbar
	bar_box = UI.hbox(6); var bp := UI.panel(UI.PANEL, 16, 7); bp.set_anchors_preset(PRESET_CENTER_BOTTOM); bp.grow_horizontal = GROW_DIRECTION_BOTH; bp.grow_vertical = GROW_DIRECTION_BEGIN; bp.offset_bottom = -10; add_child(bp); bp.add_child(bar_box)
	var T := [["Talenan","slice"],["Wajan","utensils"],["Panci","cooking-pot"],["Oven","flame"],["Cuci","droplets"],["Piring","soup"],["Rak","store"],["Kulkas","refrigerator"]]
	for i in T.size():
		var b2 := Button.new(); b2.focus_mode = FOCUS_NONE; b2.custom_minimum_size = Vector2(64, 62); b2.icon = Mk.icon(T[i][1], 28); b2.text = T[i][0]; b2.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b2.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b2.add_theme_font_size_override("font_size", 14); b2.pressed.connect(func(): Sfx.play("click", .4); game.select_tool(i)); bar_box.add_child(b2); hot.append(b2)
	# info & aksi
	hintl = UI.label("", 17, UI.CREAM, true); hintl.set_anchors_preset(PRESET_CENTER_BOTTOM); hintl.grow_horizontal = GROW_DIRECTION_BOTH; hintl.offset_top = -124; hintl.offset_bottom = -96; hintl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hintl.add_theme_constant_override("outline_size", 7); hintl.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8)); add_child(hintl)
	acts = UI.hbox(8); acts.set_anchors_preset(PRESET_BOTTOM_RIGHT); acts.grow_horizontal = GROW_DIRECTION_BEGIN; acts.grow_vertical = GROW_DIRECTION_BEGIN; acts.offset_right = -14; acts.offset_bottom = -10; acts.alignment = BoxContainer.ALIGNMENT_END; acts.mouse_filter = MOUSE_FILTER_IGNORE; add_child(acts)
	heat = UI.panel(UI.PANEL, 22, 8); heat.set_anchors_preset(PRESET_BOTTOM_RIGHT); heat.grow_horizontal = GROW_DIRECTION_BEGIN; heat.grow_vertical = GROW_DIRECTION_BEGIN; heat.offset_right = -14; heat.offset_bottom = -128; add_child(heat)
	var hh := UI.hbox(6); heat.add_child(hh); var mn := UI.button("", func(): game.set_level(game.active, game.V[game.active].level - 1), "ghost", "minus"); hh.add_child(mn); hh.add_child(UI.icon("flame", 26, UI.GOLD))
	for i in 6:
		var s := Button.new(); s.focus_mode = FOCUS_NONE; s.custom_minimum_size = Vector2(22, 24); s.size_flags_vertical = SIZE_SHRINK_CENTER; s.pressed.connect(func(): game.set_level(game.active, i + 1)); hh.add_child(s); seg.append(s)
	hh.add_child(UI.button("", func(): game.set_level(game.active, game.V[game.active].level + 1), "ghost", "plus")); heat_l = UI.label("", 17, UI.CREAM, true); heat_l.custom_minimum_size.x = 62; hh.add_child(heat_l)
	info = UI.label("", 15, UI.CREAM); info.set_anchors_preset(PRESET_TOP_RIGHT); info.grow_horizontal = GROW_DIRECTION_BEGIN; info.offset_right = -330; info.offset_top = 70; info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; info.add_theme_constant_override("outline_size", 6); info.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8)); add_child(info)
	update()

func _stick(e: InputEvent) -> void:
	if e is InputEventMouseButton: stick_on = e.pressed
	if (e is InputEventMouseMotion and stick_on) or (e is InputEventMouseButton and e.pressed):
		var d: Vector2 = (e.position - Vector2(58, 58)).limit_length(44); knob.position = Vector2(37, 37) + d; game.walk = d / 44.0
	if not stick_on: knob.position = Vector2(37, 37); game.walk = Vector2.ZERO

func build_rec() -> void:
	UI.clear(rec_box); bars = {}
	if game.rec.is_empty(): return
	if tab == 0:
		var rows := clampf((get_viewport_rect().size.y - 390.0) / 35.0, 3.6, 8.4); var many: bool = game.rec.ing.size() > rows; var host := UI.vbox(1)
		for x in game.rec.ing:
			var b := Button.new(); b.focus_mode = FOCUS_NONE; b.custom_minimum_size.y = 34; b.pressed.connect(func(): Sfx.play("click", .4); game.fetch(x[0])); host.add_child(b)
			var h := UI.hbox(6); UI.full(h, 6, 0, 8, 0); h.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(h); h.add_child(main.thumbs.rect("i:" + x[0], 28))
			var f: String = x[2] if x.size() > 2 else ""; var l := UI.label(Db.ing[x[0]].n + (" " + Db.FORM_ADJ[f] if f != "" else ""), 15); l.size_flags_horizontal = SIZE_EXPAND_FILL; l.clip_text = true; h.add_child(l); h.add_child(UI.label(Db.amount(x[0], x[1]), 14, Color(1, 1, 1, .75))); var ck := UI.icon("check", 18, Color(1, 1, 1, .1)); h.add_child(ck); bars[x[0]] = [b, ck]
		if many: var s := UI.scroll(host); s.custom_minimum_size.y = 35 * rows; rec_box.add_child(s)
		else: rec_box.add_child(host)
	else:
		var host2 := UI.vbox(6); var i := 0
		for st in game.run.steps:
			host2.add_child(UI.label("%d. %s" % [i + 1, st.t], 15, UI.GOLD.lightened(.2) if i == game.run.i else UI.CREAM, i == game.run.i, true)); if st.get("hint", "") != "": host2.add_child(UI.label(st.hint, 14, Color(1, 1, 1, .6), false, true))
			i += 1
		host2.add_child(UI.label("Keamanan: " + game.rec.safe, 14, Color("a9c9ae"), false, true)); var s2 := UI.scroll(host2); s2.custom_minimum_size.y = clampf(get_viewport_rect().size.y - 390.0, 130.0, 290.0); rec_box.add_child(s2)
	update()

func update() -> void:
	if steps_box == null or heat_l == null or acts == null or info == null: return
	UI.clear(goal_l); UI.clear(steps_box)
	if G.mode.has("m") and not G.mode.m.is_empty():
		for g in game.check_goals({}): _row(goal_l, g[0], 2 if g[1] else 0)
	if game.run:
		var n: int = game.run.steps.size(); var a := clampi(game.run.i - 2, 0, maxi(0, n - 5))
		for i in range(a, mini(n, a + 5)): _row(steps_box, game.run.steps[i].t, 2 if i < game.run.i else (1 if i == game.run.i else 0), i)
	var sr: String = game.sug.get("row", "") if game.sug.get("act", "") == "row" else ""
	for id in bars:
		var rd: bool = game.ready(id); bars[id][1].modulate = Color("8fc497") if rd else Color(1, 1, 1, .12)
		for st in ["normal", "hover", "pressed"]: bars[id][0].add_theme_stylebox_override(st, UI.sb(Color(UI.GOLD, .22) if id == sr else Color(1, 1, 1, .0 if st == "normal" else .08), 8, 2 if id == sr else 0, UI.GOLD, 4))
	var ix := {"board":0,"pan":1,"pot":2,"oven":3,"sink":4,"plate":5,"shelf":6,"fridge":7}.get(game.focus, -1) as int
	for i in hot.size():
		for st in ["normal", "hover", "pressed"]: hot[i].add_theme_stylebox_override(st, UI.sb(Color(1, 1, 1, .05) if i != ix else Color(UI.GOLD, .2), 11, 2 if i == ix else 1, UI.GOLD if i == ix else Color(1, 1, 1, .1), 4))
	var A: Array = game.actions(); var s: String = game.sug.get("act", ""); var key := str(A) + s
	if key != a_key and not (game.stirring and s == "stir"):
		a_key = key; UI.clear(acts)
		for a2 in A:
			var id2: String = a2[0]; var big: bool = id2 in ["stir", "chop"]
			acts.add_child(UI.round_btn(a2[1], a2[2], func(dn): game.act(id2, dn), id2 == s, 92 if big else 72))
	var ov := maxf(0.0, acts.get_child_count() * 80.0 + 26.0 - (get_viewport_rect().size.x * .5 - 288.0)); var nb: Control = bar_box.get_parent(); nb.offset_left = -minf(ov, get_viewport_rect().size.x * .5 - 288.0 - 128.0); nb.offset_right = nb.offset_left      # bilah navigasi bergeser supaya tidak tertutup tombol aksi
	heat.visible = game.focus in ["pan", "pot", "oven"]; live(); quick()

func _row(par: Control, t: String, st: int, _i := -1) -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.sb(Color(UI.GOLD, .18) if st == 1 else Color(1, 1, 1, .03), 8, 2 if st == 1 else 0, UI.GOLD, 5)); var h := UI.hbox(8); p.add_child(h)
	h.add_child(UI.icon("check" if st == 2 else ("play" if st == 1 else "clipboard-list"), 18, Color("8fc497") if st == 2 else (UI.GOLD if st == 1 else Color(1, 1, 1, .35)))); h.add_child(UI.label(t, 15, UI.CREAM if st < 2 else Color(1, 1, 1, .6), st == 1, true)); par.add_child(p)
	if st == 1 and _i >= 0: p.set_meta("cur", true)

func quick() -> void:
	if hintl == null: return
	var t := ""
	if not game.hand.is_empty(): t = "Di tangan: " + Db.item_name(game.hand) + ("" if game.hand.has("mix") else " · " + Db.amount(game.hand.id, game.hand.g))
	elif game.focus == "board" and not game.board.is_empty(): t = Db.item_name(game.board) + (" · potong %d%%" % int(game.board.get("prog", 0) * 100) if game.board.has("cf") else "")
	elif game.sug.get("act", "") == "row": t = "Ambil: " + Db.ing[game.sug.row].n
	elif game.sug.get("act", "") == "shelf": t = "Ketuk bahan di rak untuk mengambilnya"
	elif game.sug.get("act", "") == "heat" and game.rec.is_empty(): t = "Atur api dan jaga suhunya"
	elif game.sug.get("act", "") == "wash": t = "Cuci tangan dulu sebelum lanjut"
	elif game.run and not game.run.done() and game.focus in ["pan", "pot", "oven"]: t = game.run.steps[game.run.i].t
	hintl.text = t

func live() -> void:
	if heat_l == null: return
	for p0 in [left, right]: if p0.size.y > p0.get_combined_minimum_size().y + 1.0: p0.size.y = 0
	var v = game.V[game.active]; heat_l.text = "%d°C" % int(v.T)
	for i in 6:
		for st in ["normal", "hover", "pressed"]: seg[i].add_theme_stylebox_override(st, UI.sb(Color("e0701f").lerp(UI.GOLD, i / 5.0) if i < v.level else Color(1, 1, 1, .12), 5, 0, UI.GOLD, 0))
	var L: Array = []
	if game.focus in ["pan", "pot", "oven"]:
		var bs: Array = v.batches.filter(func(b): return not b.d.k in ["q", "l", "o", "w"]); bs.sort_custom(func(a, b): return a.g > b.g)
		for b in bs.slice(0, 4): L.append("%s · %s%s" % [Db.ing[b.id].n, v.state(b), " · %d°C" % int(b.T) if b.d.k == "p" else ""])
		if v.water > 5: L.append("Cairan %d ml" % int(v.water))
		if game.run and not game.run.done():
			var pr: float = game.run.progress(game.plate); L.append("Langkah ini %d%%" % int(pr * 100))
	elif game.focus == "plate" and game.plate.size() > 0: L.append("%d g di piring" % int(game.plate_v.total()))
	info.text = "\n".join(L)
	if game.orders:
		UI.clear(ord)
		for i in game.orders.list.size():
			var o: Dictionary = game.orders.list[i]; var p := UI.panel(UI.PANEL if i > 0 else Color(.2, .17, .1, .9), 12, 7, 1, UI.GOLD if i == 0 else Color(1, 1, 1, .15)); var vb := UI.vbox(3); p.add_child(vb); vb.add_child(UI.label("%s · %s" % [o.who, Db.recipes[o.r].n], 14, UI.CREAM, i == 0)); vb.add_child(UI.bar(clampf(o.t / o.max, 0, 1), UI.GREEN if o.t / o.max > .4 else UI.RED, 7)); ord.add_child(p)
			if i >= 2: break

func toast(t: String) -> void:
	if is_instance_valid(toast_l): toast_l.queue_free()
	toast_l = UI.panel(Color(.12, .14, .17, .95), 14, 12, 1, Color(UI.GOLD, .6)); toast_l.set_anchors_preset(PRESET_CENTER_TOP); toast_l.grow_horizontal = GROW_DIRECTION_BOTH; toast_l.offset_top = 70; toast_l.mouse_filter = MOUSE_FILTER_IGNORE; toast_l.add_child(UI.label(t, 17, UI.CREAM, true)); add_child(toast_l); toast_l.create_tween().tween_callback(toast_l.queue_free).set_delay(3.2)

func science(a: String, b: String) -> void:
	if is_instance_valid(sci): sci.queue_free()
	sci = UI.panel(Color(.957, .937, .902, .96), 14, 14, 1, UI.GOLD); sci.set_anchors_preset(PRESET_CENTER_TOP); sci.grow_horizontal = GROW_DIRECTION_BOTH; sci.offset_top = 128; sci.custom_minimum_size.x = 400; sci.mouse_filter = MOUSE_FILTER_IGNORE; var v := UI.vbox(4); sci.add_child(v); v.add_child(UI.label(a, 17, UI.NAVY, true)); v.add_child(UI.label(b, 15, UI.NAVY, false, true)); add_child(sci); sci.create_tween().tween_callback(sci.queue_free).set_delay(9.0)

func popup(w := 440) -> VBoxContainer:
	if pop: pop.queue_free()
	pop = Control.new(); UI.full(pop); add_child(pop); var dim := ColorRect.new(); dim.color = Color(0, 0, 0, .35); UI.full(dim); pop.add_child(dim)
	var cc := CenterContainer.new(); UI.full(cc); pop.add_child(cc); var p := UI.panel(Color(.12, .14, .17, .97), 18, 20); p.custom_minimum_size.x = w; cc.add_child(p); var v := UI.vbox(12); p.add_child(v); return v

func close_pop() -> void: if pop: pop.queue_free(); pop = null

func qty(id: String) -> void:
	var d: Dictionary = Db.ing[id]; var need: float = Db.need(game.rec, id) if not game.rec.is_empty() else 0.0; var st: float = d.step * d.gpu; var cur := [need if need > 0 else (100.0 if d.u in ["g", "ml"] else d.gpu)]
	var v := popup(); var h := UI.hbox(14); v.add_child(h); h.add_child(main.thumbs.rect("i:" + id, 76)); var hv := UI.vbox(2); h.add_child(hv); hv.size_flags_horizontal = SIZE_EXPAND_FILL; hv.add_child(UI.label(d.n, 22, UI.CREAM, true)); hv.add_child(UI.label(d.cat + " · " + {"f":"simpan di kulkas","j":"toples kering","d":"wadah kedap","b":"suhu ruang, tertutup","c":"rak sejuk"}[d.st], 15, Color(1, 1, 1, .6)))
	hv.add_child(UI.label("Stok %s · segar %d%% · tahan %s" % [Db.amount(id, game.store.left(id)), int(game.store.freshness(id, d)), game.store.shelf_life(d)], 14, Color(1, 1, 1, .62)))
	hv.add_child(UI.label("Resep: " + Db.amount(id, need) if need > 0 else "Takaran bebas", 15, UI.GOLD.lightened(.2)))
	var r := UI.hbox(12); r.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(r); var l := UI.label(Db.amount(id, cur[0]), 24, UI.CREAM, true); l.custom_minimum_size.x = 150; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r.add_child(UI.button("", func(): cur[0] = maxf(st, cur[0] - st); l.text = Db.amount(id, cur[0]), "dark", "minus")); r.add_child(l); r.add_child(UI.button("", func(): cur[0] += st; l.text = Db.amount(id, cur[0]), "dark", "plus"))
	var b := UI.hbox(10); v.add_child(b); var c := UI.button("Batal", close_pop); c.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_child(c); var o := UI.button("Ambil", func(): close_pop(); game.take(id, cur[0]), "gold", "hand"); o.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_child(o)

func confirm_exit() -> void:
	var v := popup(400); v.add_child(UI.label("Keluar dari dapur?", 22, UI.CREAM, true)); v.add_child(UI.label("Masakan yang sedang dibuat tidak tersimpan.", 16, Color(1, 1, 1, .7), false, true)); var b := UI.hbox(10); v.add_child(b)
	for q in [["Lanjut masak", close_pop, "gold"], ["Keluar", func(): main.leave(), "dark"]]: var x := UI.button(q[0], q[1], q[2]); x.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_child(x)

func results(r: Dictionary) -> void:
	UI.clear(self); pop = null; toast_l = null; sci = null; steps_box = null; hintl = null; heat_l = null; acts = null
	var v := popup(860); var sc: bool = r.has("s"); var m: Dictionary = G.mode.get("m", {})
	var h := UI.hbox(16); v.add_child(h)
	if sc and not game.rec.is_empty(): h.add_child(main.thumbs.rect("r:" + game.rec.id, 92))
	var hv := UI.vbox(2); hv.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(hv); hv.add_child(UI.label(m.get("n", game.rec.get("n", "Kreasi bebas")), 25, UI.CREAM, true)); hv.add_child(UI.label(("Misi selesai!" if r.win else "Misi belum tercapai. Coba lagi, ya.") if not m.is_empty() else game.rec.get("res", "Hidangan ciptaanmu sendiri."), 16, Color("a9d3b0") if r.win else Color(1, 1, 1, .7), false, true))
	if sc: hv.add_child(UI.stars(r.stars, 26)); var big := UI.label(str(int(r.total)), 56, UI.GOLD, true); h.add_child(big)
	for g in r.goals: _row(v, g[0], 2 if g[1] else 0)
	if sc:
		var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 22); gr.add_theme_constant_override("v_separation", 7)
		for i in 8:
			var c := UI.vbox(1); c.size_flags_horizontal = SIZE_EXPAND_FILL; var t := UI.hbox(6); c.add_child(t); t.add_child(UI.label(game.Score.CATS[i], 15, UI.CREAM, true)); t.add_child(UI.spacer()); t.add_child(UI.label(str(int(r.s[i])), 15, UI.GOLD, true)); c.add_child(UI.bar(r.s[i] / 100.0, UI.GREEN if r.s[i] >= 75 else (UI.GOLD if r.s[i] >= 50 else UI.RED), 7)); c.add_child(UI.label(" ".join(r.why[i].slice(0, 2)), 13, Color(1, 1, 1, .68), false, true)); gr.add_child(c)
		var s := UI.scroll(gr); s.custom_minimum_size.y = clampf(get_viewport_rect().size.y - 300.0 - r.goals.size() * 36.0, 90.0, 236.0); v.add_child(s)
	var rw := "+%d XP   +%d koin" % [r.get("xp", 0) + r.get("bonus", [0, 0])[0], r.get("coins", 0) + r.get("bonus", [0, 0])[1]]
	if r.get("ach", []).size() > 0: rw += "   Lencana: " + ", ".join(r.ach)
	v.add_child(UI.label(rw, 17, UI.GOLD.lightened(.2), true)); var b := UI.hbox(10); v.add_child(b)
	if sc and game.rec.is_empty(): b.add_child(UI.button("Simpan resep", func(): _name_recipe(r), "dark", "save"))
	for q in [["Ulangi", func(): main.start_mode(G.mode), "dark", "rotate-cw"], ["Selesai", func(): main.leave(), "gold", "check"]]: var x := UI.button(q[0], q[1], q[2], q[3]); x.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_child(x)

func _name_recipe(r: Dictionary) -> void:
	var v := popup(460); v.add_child(UI.label("Nama resepmu", 22, UI.CREAM, true)); var e := LineEdit.new(); e.text = "Resep Kreasi %d" % (G.s.custom.size() + 1); e.max_length = 32; e.add_theme_font_size_override("font_size", 20); e.custom_minimum_size.y = 48; v.add_child(e)
	v.add_child(UI.button("Simpan", func():
		game.save_custom(e.text.strip_edges() if e.text.strip_edges() != "" else "Resep Kreasi"); r.goals = game.check_goals(r); var all: bool = r.goals.size() > 0
		for g in r.goals: if not g[1]: all = false
		if all and not r.win: r.win = true; game.award(r)
		results(r); toast("Resep tersimpan di Buku Resep."), "gold", "save"))
