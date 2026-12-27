extends Node
## GameManager tampilan: menu, pilih chef, dapur, karier, buku resep, bahan, profil, toko, pengaturan.
const UI := preload("res://scripts/ui/ui.gd")
const Kitchen := preload("res://scripts/kitchen/kitchen.gd")
const Chef := preload("res://scripts/player/chef.gd")
const Cook := preload("res://scripts/gameplay/cook.gd")
const Hud := preload("res://scripts/ui/hud.gd")
var layer: CanvasLayer; var root: Control; var thumbs; var K; var k_style := ""; var cam: Camera3D; var chefs: Array = []; var cook; var hud; var screen := "home"; var body: Control; var t := 0.0; var chap := 0; var rid := ""; var edit := {}
var fill_l: DirectionalLight3D

func _ready() -> void:
	thumbs = load("res://scripts/ui/thumbs.gd").new(); add_child(thumbs)
	cam = Camera3D.new(); cam.fov = 38; cam.near = .05; add_child(cam)
	for i in 2: var c := Chef.new(); add_child(c); chefs.append(c)
	fill_l = DirectionalLight3D.new(); fill_l.rotation_degrees = Vector3(-22, 25, 0); fill_l.light_energy = .28; fill_l.light_color = Color(1, .95, .88); add_child(fill_l)
	layer = CanvasLayer.new(); add_child(layer); root = Control.new(); UI.full(root); layer.add_child(root); root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new(); th.default_font_size = 17; root.theme = th
	apply_quality(); get_window().size_changed.connect(fit_ui); show_screen("home")
	if OS.has_feature("web"): JavaScriptBridge.eval("window.rcsReady && window.rcsReady()", true)
	if OS.has_environment("SHELF"): add_child(load("res://tests/shelf_shot.gd").new())
	if OS.has_environment("BOT"): add_child(load("res://tests/bot.gd").new())

func apply_quality() -> void:
	var q := G.quality(); var v := get_viewport(); v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][q]; v.scaling_3d_scale = [.6, .8, 1.0, 1.0][q]
	fit_ui()

func fit_ui() -> void:
	# teks lebih besar di layar sentuh, tetapi lebar virtual minimal 1160 supaya bilah atas muat
	var z := Vector2(get_window().size); var w := maxf(1280.0, 720.0 * z.x / maxf(z.y, 1.0))
	get_window().content_scale_factor = clampf(w / 1160.0, 1.0, 1.3) if G.is_touch() else 1.0

func ensure_kitchen() -> void:
	if K and k_style == G.s.kitchen + str("tanaman" in G.s.owned): return
	if K: K.free()
	K = Kitchen.new(); add_child(K); K.build("pro" if G.s.kitchen == "pro" else "rumah"); k_style = G.s.kitchen + str("tanaman" in G.s.owned)

func pose_chefs() -> void:
	for i in 2:
		var f := i == 1; var me: bool = G.s.chef == ("f" if f else "m"); chefs[i].build(f, G.s.color if me else "putih", G.s.apron if me else "pinggang", G.s.sleeve if me else "pendek", G.s.acc if me else "topi", f)
	place()

func place() -> void:
	var both := screen in ["chef"]; var mine := 1 if G.s.chef == "f" else 0
	for i in 2:
		chefs[i].visible = both or (screen in ["home", "profile"] and i == mine)
		chefs[i].position = Vector3([-.44, .22][i] if both else .42, 0, .45 if both else .5); chefs[i].rotation_degrees.y = [9, -5][i] if both else -9

func show_screen(s: String) -> void:
	screen = s; ensure_kitchen(); cam.current = true; pose_chefs(); fill_l.visible = true
	UI.clear(root); var full: bool = not s in ["home", "chef", "kitchen"]
	if full: var dim := ColorRect.new(); dim.color = Color(.09, .11, .14, .80); UI.full(dim); root.add_child(dim); dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_topbar(); body = Control.new(); UI.full(body, 18, 86, 18, 14); body.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(body)
	call("_scr_" + s)

func _topbar() -> void:
	var h := UI.hbox(8); h.set_anchors_preset(Control.PRESET_TOP_WIDE); h.offset_left = 14; h.offset_right = -14; h.offset_top = 10; root.add_child(h); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lg := UI.panel(UI.PANEL, 14, 8); h.add_child(lg); var lh := UI.hbox(6); lg.add_child(lh)
	var lo := UI.hbox(7); lo.add_child(UI.icon("chef-hat", 34, UI.GOLD)); var lv := UI.vbox(-6); lv.add_child(UI.label("Real Cooking", 17, UI.CREAM, true)); lv.add_child(UI.label("Simulator", 17, UI.CREAM, true)); lo.add_child(lv); lh.add_child(lo); lh.add_child(VSeparator.new())
	for q in [["home", "Beranda", "house"], ["recipes", "Resep", "book-open"], ["career", "Misi", "clipboard-list"], ["challenge", "Tantangan", "trophy"], ["shop", "Toko", "store"]]:
		var b := Button.new(); b.text = q[1]; b.icon = Mk.icon(q[2], 24); b.focus_mode = Control.FOCUS_NONE; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b.custom_minimum_size = Vector2(82, 50); b.add_theme_font_size_override("font_size", 14); b.add_theme_font_override("font", UI.fnt())
		var on: bool = screen == q[0]
		for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, UI.sb(Color(UI.GOLD, .85) if on else Color(1, 1, 1, .0 if st == "normal" else .08), 10, 0, UI.GOLD, 3))
		for st in ["font_color", "font_hover_color", "icon_normal_color", "icon_hover_color"]: b.add_theme_color_override(st, Color("1d2836") if on else UI.CREAM)
		b.pressed.connect(func(): Sfx.play("click", .5); show_screen(q[0])); lh.add_child(b)
	h.add_child(UI.spacer())
	var pb := Button.new(); pb.focus_mode = Control.FOCUS_NONE; pb.custom_minimum_size = Vector2(208, 62); pb.pressed.connect(func(): show_screen("profile"))
	for st in ["normal", "hover", "pressed"]: pb.add_theme_stylebox_override(st, UI.sb(UI.PANEL, 14, 1, Color(1, 1, 1, .12), 8))
	var ph := UI.hbox(8); UI.full(ph, 10, 6, 10, 6); ph.mouse_filter = Control.MOUSE_FILTER_IGNORE; pb.add_child(ph); ph.add_child(UI.icon("star", 32, UI.GOLD)); var pv := UI.vbox(1); pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ph.add_child(pv); var pl := UI.hbox(4); pv.add_child(pl); pl.add_child(UI.label("Lv. %d" % G.level(), 16, UI.CREAM, true)); pl.add_child(UI.label(G.rank(), 13, Color(1, 1, 1, .7))); pv.add_child(UI.bar(G.xp_in() / G.need(G.level()), UI.GOLD, 8)); pv.add_child(UI.label("%d / %d XP" % [int(G.xp_in()), int(G.need(G.level()))], 12, Color(1, 1, 1, .6))); h.add_child(pb)
	var cp := UI.panel(UI.PANEL, 14, 10); var ch := UI.hbox(6); cp.add_child(ch); ch.add_child(UI.icon("coins", 26, UI.GOLD)); ch.add_child(UI.label(str(int(G.s.coins)), 18, UI.CREAM, true)); h.add_child(cp); var sb := UI.button("", func(): show_screen("settings"), "dark", "settings"); h.add_child(sb)

func _title(p: Control, a: String, b := "") -> void:
	p.add_child(UI.label(a, 30, UI.CREAM, true)); if b != "": p.add_child(UI.label(b, 16, Color(1, 1, 1, .75), false, true))

func _outline(l: Control) -> Control:
	for c in l.find_children("*", "Label", true, false): c.add_theme_constant_override("outline_size", 8); c.add_theme_color_override("font_outline_color", Color(.08, .1, .12, .7))
	return l

func _scr_home() -> void:
	var v := UI.vbox(12); v.set_anchors_preset(Control.PRESET_LEFT_WIDE); v.offset_right = 430; v.offset_left = 14; v.alignment = BoxContainer.ALIGNMENT_CENTER; body.add_child(v)
	_title(v, "Real Cooking Simulator", "Belajar memasak dengan suhu, takaran, dan teknik yang sungguhan."); _outline(v)
	var nx := _next_mission(); v.add_child(UI.button(("Lanjutkan: " + nx[1].n) if not nx.is_empty() else "Buka Perjalanan Karier", func(): if not nx.is_empty(): start_mission(nx[1]) else: show_screen("career"), "gold", "play", 19))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); v.add_child(g)
	for q in [["Resep Asli", func(): show_screen("recipes"), "book-open"], ["Masak Bebas", func(): start_mode({"t":"free","r":"free"}), "utensils"], ["Restoran", func(): start_mode({"t":"resto","r":""}), "store"], ["Bahan", func(): show_screen("ingredients"), "egg"], ["Pilih Chef", func(): show_screen("chef"), "user"], ["Pilih Dapur", func(): show_screen("kitchen"), "house"]]:
		var b := UI.button(q[0], q[1], "dark", q[2]); b.custom_minimum_size = Vector2(198, 54); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; g.add_child(b)
	var d := G.daily(); var dn: bool = G.s.daily == G.today(); var db := UI.button("Harian: %s%s" % [d.n, " (selesai)" if dn else ""], func(): start_mission(d), "green", "calendar"); v.add_child(db)

func _next_mission() -> Array:
	for i in Db.chapters.size(): if G.unlocked(i): for m in Db.chapters[i].m: if not G.s.done.has(m.id): return [i, m]
	return []

func _scr_chef() -> void:
	var l := UI.vbox(12); l.position = Vector2(8, 6); l.custom_minimum_size.x = 300; body.add_child(l); _title(l, "Pilih Chef Kamu", "Tentukan karakter chef yang menemani perjalanan memasakmu."); _outline(l)
	var f: bool = G.s.chef == "f"; var p := UI.panel(); p.set_anchors_preset(Control.PRESET_CENTER_RIGHT); p.grow_horizontal = Control.GROW_DIRECTION_BEGIN; p.grow_vertical = Control.GROW_DIRECTION_BOTH; p.custom_minimum_size.x = 344; body.add_child(p); var v := UI.vbox(9); p.add_child(v)
	v.add_child(UI.label("Chef Perempuan" if f else "Chef Laki-laki", 21, UI.CREAM, true)); v.add_child(UI.label("Berhijab, seragam lengan panjang sampai pergelangan, nyaman untuk memasak." if f else "Seragam dapur profesional dengan pilihan lengan.", 15, Color(1, 1, 1, .7), false, true))
	v.add_child(UI.label("Warna seragam", 16, UI.CREAM, true)); var g := GridContainer.new(); g.columns = 6; g.add_theme_constant_override("h_separation", 8); v.add_child(g)
	for c in G.COLORS:
		var own: bool = "warna_" + c in G.s.owned; var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(44, 44); b.tooltip_text = G.COLORS[c][0]
		for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, UI.sb(Color(str(G.COLORS[c][1])), 10, 3 if G.s.color == c else 1, UI.GOLD if G.s.color == c else Color(1, 1, 1, .3), 2))
		if not own: b.icon = Mk.icon("lock", 20); b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(func(): if own: G.s.color = c; G.save(); show_screen("chef") else: show_screen("shop")); g.add_child(b)
	_opts(v, "Celemek", "apron", [["pinggang", "Pinggang"], ["bib", "Penuh"]], {"bib":"celemek_bib"})
	if f: v.add_child(UI.label("Lengan: panjang, menutup sampai pergelangan", 15, Color("a9c9ae"), false, true))
	else: _opts(v, "Lengan", "sleeve", [["panjang", "Panjang"], ["pendek", "Digulung"]])
	_opts(v, "Topi", "acc", [["topi", "Toque"], ["bandana", "Kupluk"], ["tanpa", "Tanpa"]]); v.add_child(UI.button("Mulai Memasak", func(): show_screen("kitchen"), "gold", "play", 19))
	var bh := UI.hbox(12); bh.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); bh.grow_horizontal = Control.GROW_DIRECTION_BOTH; bh.grow_vertical = Control.GROW_DIRECTION_BEGIN; bh.offset_bottom = -4; body.add_child(bh)
	for q in [["m", "Chef Laki-laki"], ["f", "Chef Perempuan"]]: var b2 := UI.button(q[1], func(): G.s.chef = q[0]; G.save(); show_screen("chef"), "gold" if G.s.chef == q[0] else "dark", "user"); b2.custom_minimum_size = Vector2(196, 58); bh.add_child(b2)

func _opts(v: Control, t: String, key: String, L: Array, lock := {}) -> void:
	v.add_child(UI.label(t, 16, UI.CREAM, true)); var h := UI.hbox(8); v.add_child(h)
	for q in L:
		var lk: bool = lock.has(q[0]) and not lock[q[0]] in G.s.owned; var b := UI.button(q[1], func(): if lk: show_screen("shop") else: G.s[key] = q[0]; G.save(); show_screen(screen), "gold" if G.s[key] == q[0] else "dark", "lock" if lk else "", 15); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 40; h.add_child(b)

func _scr_kitchen() -> void:
	var v := UI.vbox(10); v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); v.grow_vertical = Control.GROW_DIRECTION_BEGIN; v.offset_bottom = -6; body.add_child(v); var t1 := UI.vbox(2); _title(t1, "Pilih Dapur"); _outline(t1); v.add_child(t1); var h := UI.hbox(14); v.add_child(h)
	for q in [["rumah", "Dapur Rumah Modern", "Kabinet kayu hangat, meja marmer, cahaya siang."], ["pro", "Dapur Restoran Profesional", "Meja baja tahan karat, terang, dan efisien."]]:
		var p := UI.panel(UI.PANEL, 16, 14, 3 if G.s.kitchen == q[0] else 1, UI.GOLD if G.s.kitchen == q[0] else Color(1, 1, 1, .15)); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(p); var pv := UI.vbox(6); p.add_child(pv); pv.add_child(UI.label(q[1], 19, UI.CREAM, true)); pv.add_child(UI.label(q[2], 15, Color(1, 1, 1, .7), false, true)); pv.add_child(UI.button("Dipakai" if G.s.kitchen == q[0] else "Pilih", func(): G.s.kitchen = q[0]; G.save(); show_screen("kitchen"), "gold" if G.s.kitchen == q[0] else "dark"))
	var c := UI.vbox(8); c.alignment = BoxContainer.ALIGNMENT_END; h.add_child(c); c.add_child(UI.button("Mulai", func(): var n := _next_mission(); if n.is_empty(): show_screen("recipes") else: start_mission(n[1]), "gold", "play", 20))

func _scr_career() -> void:
	var h := UI.hbox(14); UI.full(h); body.add_child(h); var l := UI.vbox(7); l.custom_minimum_size.x = 300; h.add_child(l); _title(l, "Perjalanan Karier")
	for i in Db.chapters.size():
		var c: Dictionary = Db.chapters[i]; var n := 0
		for m in c.m: if G.s.done.has(m.id): n += 1
		var ok: bool = G.unlocked(i); var b := UI.button("%d. %s   %d/%d" % [i + 1, c.n, n, c.m.size()], func(): chap = i; show_screen("career"), "gold" if chap == i else "dark", "" if ok else "lock", 15); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.clip_text = true; l.add_child(b)
	if not G.unlocked(chap): l.add_child(UI.label("Selesaikan 60% misi bab sebelumnya untuk membuka bab ini.", 15, UI.GOLD, false, true))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10)
	for m in Db.chapters[chap].m: g.add_child(_card(m.r if m.r != "free" else "", m.id + " " + m.n, m.d, func(): start_mission(m), int(G.s.done.get(m.id, -1)), not G.unlocked(chap), "+%d XP · +%d koin" % [m.xp, m.c]))
	h.add_child(UI.scroll(g))

func _card(r: String, a: String, b: String, cb: Callable, stars := -1, lock := false, foot := "") -> Control:
	var p := Button.new(); p.focus_mode = Control.FOCUS_NONE; p.custom_minimum_size = Vector2(300, 104); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.disabled = lock; p.mouse_filter = Control.MOUSE_FILTER_PASS
	for st in ["normal", "hover", "pressed", "disabled"]: p.add_theme_stylebox_override(st, UI.sb(Color(.15, .175, .21, .95) if st != "hover" else Color(.2, .23, .27, .95), 14, 1, Color("8fc497") if stars >= 0 else Color(1, 1, 1, .12), 10))
	p.pressed.connect(func(): Sfx.play("click", .5); cb.call()); var h := UI.hbox(12); UI.full(h, 10, 8, 10, 8); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(h)
	if r != "" and not Db.recipe(r).is_empty(): h.add_child(thumbs.rect("r:" + r, 78))
	else: h.add_child(UI.icon("lock" if lock else "chef-hat", 48, UI.GOLD))
	var v := UI.vbox(1); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(v); var l := UI.label(a, 17, UI.CREAM, true); l.clip_text = true; v.add_child(l); var l2 := UI.label(b, 14, Color(1, 1, 1, .68), false, true); l2.max_lines_visible = 2; l2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(l2)
	if stars >= 0: v.add_child(UI.stars(stars, 16))
	elif foot != "": v.add_child(UI.label(foot, 13, UI.GOLD.lightened(.15)))
	if lock: p.modulate.a = .55
	return p

func _scr_recipes() -> void:
	if rid != "" and not Db.recipe(rid).is_empty(): _recipe_detail(); return
	var v := UI.vbox(8); UI.full(v); body.add_child(v); _title(v, "Buku Resep"); var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10)
	for r in G.s.custom: g.add_child(_card(r.id, r.n, "Resep pribadi · %d bahan" % r.ing.size(), func(): rid = r.id; show_screen("recipes"), -1, false, "Buatanmu"))
	for id in Db.order: var r2: Dictionary = Db.recipes[id]; var bs: float = G.s.best.get(id, 0); g.add_child(_card(id, r2.n, "%s · %d menit" % [r2.o, r2.prep + r2.cook], func(): rid = id; show_screen("recipes"), -1, false, "Nilai terbaik %d" % int(bs) if bs > 0 else "Tingkat %d" % r2.lv))
	v.add_child(UI.scroll(g))

func _recipe_detail() -> void:
	var r := Db.recipe(rid); var h := UI.hbox(16); UI.full(h); body.add_child(h); var l := UI.vbox(8); l.custom_minimum_size.x = 330; h.add_child(l); l.add_child(thumbs.rect("r:" + rid, 190)); l.add_child(UI.label(r.n, 25, UI.CREAM, true, true)); l.add_child(UI.label("%s · %s\n%d porsi · persiapan %d menit · masak %d menit\nAlat: %s" % [r.o, r.cat, r.por, r.prep, r.cook, r.eq], 15, Color(1, 1, 1, .75), false, true)); l.add_child(UI.button("Masak Sekarang", func(): start_mode({"t":"recipe","r":rid}), "gold", "play", 19))
	if rid.begins_with("c"): if r.has("best"): var e := UI.hbox(8); l.add_child(e); e.add_child(UI.button("Ubah", func(): show_screen("creator"), "dark", "pencil", 15)); e.add_child(UI.button("Salin", func(): var c: Dictionary = r.duplicate(true); c.id = "c%d" % Time.get_ticks_usec(); c.n += " (salinan)"; G.s.custom.append(c); G.save(); rid = c.id; show_screen("recipes"), "dark", "copy", 15)); e.add_child(UI.button("Hapus", func(): G.s.custom.erase(r); G.save(); rid = ""; show_screen("recipes"), "red", "trash-2", 15))
	l.add_child(UI.button("Kembali", func(): rid = ""; show_screen("recipes"), "dark", "arrow-left"))
	var v := UI.vbox(6); v.add_child(UI.label("Bahan", 19, UI.GOLD, true))
	for x in r.ing: var ih := UI.hbox(8); ih.add_child(thumbs.rect("i:" + x[0], 30)); ih.add_child(UI.label(Db.ing[x[0]].n + (" " + Db.FORM_ADJ[x[2]] if x.size() > 2 and x[2] != "" else ""), 16)); ih.add_child(UI.spacer()); ih.add_child(UI.label(Db.amount(x[0], x[1]), 16, Color(1, 1, 1, .8))); v.add_child(ih)
	h.add_child(UI.scroll(v)); var w := UI.vbox(7); w.add_child(UI.label("Langkah", 19, UI.GOLD, true)); var run = load("res://scripts/cooking/recipe_run.gd").new(r, {}); var i := 1
	for s in run.steps: w.add_child(UI.label("%d. %s" % [i, s.t], 16, UI.CREAM, true, true)); i += 1; if s.get("hint", "") != "": w.add_child(UI.label(s.hint, 15, Color(1, 1, 1, .7), false, true))
	for q in [["Keamanan pangan", "safe"], ["Penyajian", "serve"], ["Hasil yang diharapkan", "res"], ["Variasi", "var"]]: if r.get(q[1], "") != "": w.add_child(UI.label(q[0], 16, UI.GOLD, true)); w.add_child(UI.label(r[q[1]], 15, Color(1, 1, 1, .8), false, true))
	h.add_child(UI.scroll(w))

func _scr_creator() -> void:
	if edit.get("id", "") != rid: edit = Db.recipe(rid).duplicate(true)
	var v := UI.vbox(8); UI.full(v); body.add_child(v); var h := UI.hbox(10); v.add_child(h); var e := LineEdit.new(); e.text = edit.n; e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.add_theme_font_size_override("font_size", 20); e.text_changed.connect(func(x): edit.n = x); h.add_child(e)
	h.add_child(UI.button("Simpan", func():
		for i in G.s.custom.size(): if G.s.custom[i].id == edit.id: _rebuild_steps(); G.s.custom[i] = edit
		G.save(); edit = {}; show_screen("recipes"), "gold", "save")); h.add_child(UI.button("Batal", func(): edit = {}; show_screen("recipes")))
	var two := UI.hbox(14); two.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(two); var L := UI.vbox(6)
	for x in edit.ing:
		if x.size() < 3: x.append("")
		var d: Dictionary = Db.ing[x[0]]; var r := UI.hbox(6); r.add_child(thumbs.rect("i:" + x[0], 32)); var nm := UI.label(d.n, 16); nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nm.clip_text = true; r.add_child(nm); var al := UI.label(Db.amount(x[0], x[1]), 15); al.custom_minimum_size.x = 84; var st: float = d.step * d.gpu
		r.add_child(UI.button("", func(): x[1] = maxf(st, x[1] - st); al.text = Db.amount(x[0], x[1]), "dark", "minus")); r.add_child(al); r.add_child(UI.button("", func(): x[1] += st; al.text = Db.amount(x[0], x[1]), "dark", "plus"))
		var fb := UI.button("", func(): pass, "dark", "", 14); fb.custom_minimum_size.x = 118; fb.text = Db.FORM_ADJ[x[2]]; fb.disabled = d.forms == ""; fb.pressed.connect(func(): var o: String = d.forms; var ix := o.find(x[2]) if x[2] != "" else -1; x[2] = "" if ix == o.length() - 1 else o[ix + 1]; fb.text = Db.FORM_ADJ[x[2]]); r.add_child(fb)
		var vs := _vessel_of(x[0]); var vb := UI.button("", func(): pass, "dark", "", 14); vb.custom_minimum_size.x = 84; vb.text = vs; vb.pressed.connect(func(): var o2 := ["wajan", "panci", "oven", "piring"]; vb.text = o2[(o2.find(vb.text) + 1) % 4]; edit.get_or_add("vs", {})[x[0]] = vb.text); r.add_child(vb)
		r.add_child(UI.button("", func(): edit.ing.erase(x); show_screen("creator"), "red", "trash-2")); L.add_child(r)
	two.add_child(UI.scroll(L)); var gv := UI.vbox(6); var g := GridContainer.new(); g.columns = 2
	for id in Db.ing:
		var has := false
		for x2 in edit.ing: if x2[0] == id: has = true
		if not has: var ab := UI.button(Db.ing[id].n, func(): edit.ing.append([id, Db.ing[id].gpu * maxf(1.0, Db.ing[id].step), ""]); show_screen("creator"), "ghost", "plus", 14); ab.custom_minimum_size = Vector2(170, 38); ab.clip_text = true; g.add_child(ab)
	gv.add_child(UI.label("Tambah bahan", 17, UI.GOLD, true)); gv.add_child(g); var sc := UI.scroll(gv); sc.size_flags_stretch_ratio = .62; two.add_child(sc)

func _vessel_of(id: String) -> String:
	if edit.has("vs") and edit.vs.has(id): return edit.vs[id]
	for s in edit.st:
		var w: PackedStringArray = str(s).split("|")[0].split(" ")
		if w[0] == "add" and id in w[2].split(","): return {"pan":"wajan","pot":"panci","oven":"oven"}[w[1]]
		if w[0] == "garnish" and id in w[1].split(","): return "piring"
	return "wajan"

func _rebuild_steps() -> void:
	var b := {"panci":[],"oven":[],"wajan":[],"piring":[]}
	for x in edit.ing: b[_vessel_of(x[0])].append(x[0])
	var st: Array = []
	for q in [["panci", "pot"], ["oven", "oven"], ["wajan", "pan"]]: if b[q[0]].size() > 0: st.append("add %s %s" % [q[1], ",".join(b[q[0]])])
	st.append("plate"); if b.piring.size() > 0: st.append("garnish " + ",".join(b.piring))
	edit.st = st; edit.erase("vs")

func _scr_ingredients() -> void:
	var v := UI.vbox(8); UI.full(v); body.add_child(v); _title(v, "Koleksi Bahan"); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10)
	for id in Db.ing:
		var d: Dictionary = Db.ing[id]; var fm: Array = []
		for c in d.forms: fm.append(Db.FORM_ADJ[c])
		var p := UI.panel(Color(.15, .175, .21, .95), 14, 10); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var h := UI.hbox(8); p.add_child(h); h.add_child(thumbs.rect("i:" + id, 58)); var w := UI.vbox(0); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(w); w.add_child(UI.label(d.n, 16, UI.CREAM, true, true)); w.add_child(UI.label(d.cat + (" · aman %d°C" % int(d.safe) if d.safe > 0 else ""), 13, Color(1, 1, 1, .65), false, true)); if fm.size() > 0: w.add_child(UI.label(", ".join(fm), 13, UI.GOLD.lightened(.15), false, true))
		g.add_child(p)
	v.add_child(UI.scroll(g))

func _scr_challenge() -> void:
	var v := UI.vbox(10); UI.full(v); body.add_child(v); _title(v, "Tantangan", "Misi harian berganti setiap hari. Tantangan chef selalu terbuka."); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10)
	var d := G.daily(); g.add_child(_card(d.r, "Harian: " + d.n, "Masak " + Db.recipes[d.r].n + ".", func(): start_mission(d), 5 if G.s.daily == G.today() else -1, false, "+120 XP · +80 koin"))
	g.add_child(_card("", "Shift Restoran", "Layani tiga pesanan dengan batas waktu.", func(): start_mode({"t":"resto","r":""}), -1, false, "XP dari tiap pesanan"))
	for q in [["x1", "Tumis Kilat", "Tumis kangkung bernilai 80 dalam 4 menit.", "tumis_kangkung", [["dish", 1], ["score", 80], ["time", 240]]], ["x2", "Tanpa Sisa", "Sayur sop dengan sisa bahan di bawah 10%.", "sayur_sop", [["dish", 1], ["waste", 10]]], ["x3", "Koki Presisi", "Nasi goreng spesial, semua kategori 85.", "nasgor_spesial", [["dish", 1], ["allcat", 85]]], ["x4", "Suhu Sempurna", "Katsu dengan minyak 165–185°C selama 3 menit masak.", "katsu", [["hold", "pan", 165, 185, 180], ["dish", 1]]]]:
		var m := {"id":q[0], "n":q[1], "d":q[2], "r":q[3], "g":q[4], "xp":150, "c":90}; g.add_child(_card(q[3], q[1], q[2], func(): start_mission(m), int(G.s.done.get(q[0], -1)), false, "+150 XP · +90 koin"))
	v.add_child(UI.scroll(g))

func _scr_shop() -> void:
	var v := UI.vbox(10); UI.full(v); body.add_child(v); _title(v, "Toko", "Koin didapat dari memasak. Tidak ada pembelian dengan uang sungguhan."); var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10)
	for q in [["wajan_hitam", "Wajan hitam", 0, "cooking-pot"], ["piring_putih", "Piring putih", 0, "utensils"]] + G.SHOP:
		var own: bool = q[0] in G.s.owned; var kv: PackedStringArray = q[0].split("_"); var eq: bool = own and ((kv[0] == "wajan" and G.s.pan == kv[1]) or (kv[0] == "piring" and G.s.plate == kv[1]) or (kv[0] == "warna" and G.s.color == kv[1]) or (kv[0] == "celemek" and G.s.apron == "bib") or kv[0] == "tanaman")
		var p := UI.panel(Color(.15, .175, .21, .95), 14, 12); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var w := UI.vbox(8); p.add_child(w); var h := UI.hbox(10); w.add_child(h); h.add_child(UI.icon(q[3], 34, UI.GOLD)); h.add_child(UI.label(q[1], 17, UI.CREAM, true, true))
		var b := UI.button("Dipakai" if eq else ("Pakai" if own else "%d koin" % q[2]), func():
			if not own: G.s.coins -= q[2]; G.s.owned.append(q[0])
			match kv[0]:
				"wajan": G.s.pan = kv[1]
				"piring": G.s.plate = kv[1]
				"warna": G.s.color = kv[1]
				"celemek": G.s.apron = "bib"
			G.save(); show_screen("shop"), "dark" if own else "gold"); b.disabled = eq or (not own and G.s.coins < q[2]); w.add_child(b); g.add_child(p)
	v.add_child(UI.scroll(g))

func _scr_profile() -> void:
	var h := UI.hbox(18); UI.full(h); body.add_child(h); var v := UI.vbox(8); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v); _title(v, "Profil Chef", "%s · Level %d · %d hidangan · %d pesanan restoran" % [G.rank(), G.level(), G.s.dishes, G.s.orders]); v.add_child(UI.label("Lencana", 19, UI.GOLD, true)); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g)
	for k in G.ACH: var on: bool = k in G.s.ach; var p := UI.panel(Color(.15, .175, .21, .95), 12, 10); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var ph := UI.hbox(8); p.add_child(ph); ph.add_child(UI.icon("trophy" if on else "lock", 28, UI.GOLD if on else Color(1, 1, 1, .3))); var pv := UI.vbox(0); pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ph.add_child(pv); pv.add_child(UI.label(G.ACH[k][0], 16, UI.CREAM, true)); pv.add_child(UI.label(G.ACH[k][1], 14, Color(1, 1, 1, .65), false, true)); g.add_child(p)
	var w := UI.vbox(6); w.add_child(UI.label("Riwayat memasak", 19, UI.GOLD, true)); if G.s.hist.is_empty(): w.add_child(UI.label("Belum ada masakan. Mulai dari telur mata sapi.", 15, Color(1, 1, 1, .7), false, true))
	for x in G.s.hist: var r := UI.hbox(6); r.add_child(UI.label(x.n, 16)); r.add_child(UI.spacer()); r.add_child(UI.label("%d" % x.s, 16, UI.GOLD, true)); w.add_child(r)
	var s := UI.scroll(w); s.size_flags_stretch_ratio = .5; h.add_child(s)

func _settings(v: Control, re: Callable) -> void:
	for q in [["Kualitas grafis", "q", [[-1, "Otomatis"], [0, "Rendah"], [1, "Sedang"], [2, "Tinggi"], [3, "Ultra"]]], ["Volume suara", "vol", [[0.0, "Mati"], [.4, "Pelan"], [.8, "Normal"], [1.0, "Keras"]]], ["Kecepatan kamera", "sens", [[.6, "Pelan"], [1.0, "Normal"], [1.6, "Cepat"]]]]:
		v.add_child(UI.label(q[0], 17, UI.CREAM, true)); var h := UI.hbox(8); v.add_child(h)
		for o in q[2]: var b := UI.button(o[1], func(): G.s[q[1]] = o[0]; G.save(); apply_quality(); re.call(), "gold" if is_equal_approx(float(G.s[q[1]]), float(o[0])) else "dark", "", 15); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	v.add_child(UI.label("Game ini tanpa musik. Hanya suara dapur.", 14, Color(1, 1, 1, .6)))

func _scr_settings() -> void:
	var v := UI.vbox(12); v.custom_minimum_size.x = 620; body.add_child(v); _title(v, "Pengaturan"); _settings(v, func(): show_screen("settings")); var c := [0]; var b := UI.button("Hapus semua kemajuan", func(): pass, "red", "trash-2")
	b.pressed.connect(func(): c[0] += 1; if c[0] < 2: b.text = "Yakin? Ketuk sekali lagi" else: DirAccess.remove_absolute(G.PATH); G._ready(); G.save(); show_screen("home")); v.add_child(b)
	v.add_child(UI.label("Aset: Poly Haven & ambientCG (CC0), WebXR Input Profiles (MIT), Lucide (ISC), Godot Engine 4.8 (MIT).", 14, Color(1, 1, 1, .6), false, true))

func settings_popup() -> void:
	var v = hud.popup(600); v.add_child(UI.label("Pengaturan", 22, UI.CREAM, true)); _settings(v, settings_popup); v.add_child(UI.button("Tutup", hud.close_pop, "gold"))

func help() -> void:
	var v = hud.popup(660); v.add_child(UI.label("Cara bermain", 22, UI.CREAM, true))
	for x in ["Ikuti tombol dan baris yang menyala emas. Itu langkah berikutnya.", "Ketuk bahan di panel resep, di rak, atau di kulkas untuk mengambilnya.", "Geser layar untuk melihat sekeliling, pakai joystick untuk berjalan.", "Ketuk Potong dengan tempo teratur supaya potongan seragam.", "Atur api lewat angka 1–6 dan lihat suhunya. Tahan tombol Aduk untuk mengaduk.", "Keyboard: 1–8 pindah tempat, E F R T tombol aksi, – dan = mengatur api, WASD berjalan, Q kembali."]: var h := UI.hbox(8); h.add_child(UI.icon("check", 20, UI.GOLD)); h.add_child(UI.label(x, 16, UI.CREAM, false, true)); v.add_child(h)
	v.add_child(UI.button("Mengerti", hud.close_pop, "gold"))

func start_mission(m: Dictionary) -> void: start_mode({"t":"mission","r":m.r,"m":m})

func start_mode(m: Dictionary) -> void:
	_stop(); G.mode = m; screen = "cook"; ensure_kitchen(); UI.clear(root); for c in chefs: c.visible = false
	fill_l.visible = false
	for b in K.bowls: b.it = {}; b.n.visible = false; UI.clear(b.n)
	hud = Hud.new(); hud.main = self; root.add_child(hud); cook = Cook.new(); add_child(cook); cook.start(K, hud)
	if not G.s.seen_help: G.s.seen_help = true; G.save(); help()

func _stop() -> void:
	Sfx.quiet()
	if cook: cook.queue_free(); cook = null
	for f in K.flames.values(): f.set_shader_parameter("power", 0.0)
	K.oven_glow.visible = false; K.water_jet.visible = false; K.fridge_door.rotation_degrees.y = 0; K.oven_door.rotation_degrees.x = 0

func leave() -> void:
	var m := G.mode; _stop(); hud = null
	if m.t == "mission" and m.m.id[0] in "123456": chap = int(m.m.id[0]) - 1; show_screen("career")
	else: show_screen("home")

func _process(dt: float) -> void:
	if screen == "cook": return
	t += dt; var s := sin(t * .25) * .05
	match screen:
		"chef": cam.look_at_from_position(Vector3(s, 1.42, 2.72), Vector3(.0, 1.20, .4))
		"kitchen": cam.look_at_from_position(Vector3(.1 + sin(t * .2) * .5, 1.75, 2.3), Vector3(.0, 1.12, -.8))
		_: cam.look_at_from_position(Vector3(s, 1.45, 2.55), Vector3(-.02, 1.28, .4))
	for i in 2: chefs[i].scale.y = chefs[i].scale.x * (1.0 + .0022 * sin(t * 1.6 + i))
