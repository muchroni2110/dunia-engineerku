extends RefCounted
## Komponen antarmuka bersama: panel gelap tembus pandang, aksen emas.
const NAVY := Color("243447"); const CREAM := Color("f4efe6"); const GOLD := Color("d9a441"); const GREEN := Color("64866a"); const RED := Color("b5503c")
const PANEL := Color(.105, .125, .15, .86)
static var bold: Font

static func fnt() -> Font:
	if bold == null: var f := FontVariation.new(); f.base_font = ThemeDB.fallback_font; f.variation_embolden = .75; bold = f
	return bold

static func sb(c: Color, r := 14, bw := 0, bc := GOLD, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_border_width_all(bw); s.border_color = bc; s.set_content_margin_all(pad); s.anti_aliasing = true
	return s

static func panel(c := PANEL, r := 16, pad := 14, bw := 1, bc := Color(1, 1, 1, .12)) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", sb(c, r, bw, bc, pad)); return p

static func label(t: String, sz := 18, c := CREAM, b := false, wrap := false) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", c); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if b: l.add_theme_font_override("font", fnt())
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func button(t: String, cb: Callable, kind := "dark", ic := "", sz := 18) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", sz); b.add_theme_font_override("font", fnt())
	var bg := {"dark":Color(.16, .185, .22, .92),"gold":GOLD,"ghost":Color(1, 1, 1, .06),"green":GREEN,"red":RED}[kind] as Color
	var fg := NAVY.darkened(.35) if kind == "gold" else CREAM
	for st in ["normal", "hover", "pressed", "disabled"]:
		var c := bg; if st == "hover": c = bg.lightened(.08)
		if st == "pressed": c = bg.darkened(.15)
		if st == "disabled": c = Color(bg.r, bg.g, bg.b, bg.a * .4)
		b.add_theme_stylebox_override(st, sb(c, 12, 1, Color(1, 1, 1, .14) if kind != "gold" else Color(1, .9, .6, .8), 10))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color"]: b.add_theme_color_override(st, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, .45)); b.add_theme_color_override("icon_disabled_color", Color(fg.r, fg.g, fg.b, .4))
	if ic != "": b.icon = Mk.icon(ic, 26); b.add_theme_constant_override("h_separation", 8)
	b.custom_minimum_size.y = 46; b.pressed.connect(func(): Sfx.play("click", .5); cb.call()); return b

static func round_btn(t: String, ic: String, cb: Callable, gold := false, sz := 84) -> Control:
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 2)
	var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(sz, sz); b.icon = Mk.icon(ic, 34); b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, sb(Color(.12, .14, .17, .88) if st != "pressed" else Color(.4, .32, .16, .95), sz / 2, 3 if gold else 1, GOLD if gold else Color(1, 1, 1, .3), 4))
	for st in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]: b.add_theme_color_override(st, GOLD.lightened(.3) if gold else CREAM)
	v.add_child(b); var l := label(t, 15, CREAM if not gold else GOLD.lightened(.25), true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_constant_override("outline_size", 5); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .75)); v.add_child(l)
	b.button_down.connect(cb.bind(true)); b.button_up.connect(cb.bind(false)); return v

static func icon(n: String, sz := 22, c := CREAM) -> TextureRect:
	var t := TextureRect.new(); t.texture = Mk.icon(n, 48); t.custom_minimum_size = Vector2(sz, sz); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.modulate = c; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; return t

static func bar(v: float, c := GOLD, h := 10) -> ProgressBar:
	var p := ProgressBar.new(); p.max_value = 1.0; p.step = .001; p.value = v; p.show_percentage = false; p.custom_minimum_size.y = h; p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("background", sb(Color(0, 0, 0, .4), h / 2, 0, GOLD, 0)); p.add_theme_stylebox_override("fill", sb(c, h / 2, 0, GOLD, 0)); return p

static func hbox(sep := 8) -> HBoxContainer: var h := HBoxContainer.new(); h.add_theme_constant_override("separation", sep); return h
static func vbox(sep := 8) -> VBoxContainer: var h := VBoxContainer.new(); h.add_theme_constant_override("separation", sep); return h
static func spacer() -> Control: var c := Control.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func clear(n: Node) -> void: for c in n.get_children(): n.remove_child(c); c.queue_free()

static func scroll(content: Control) -> ScrollContainer:
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(content); return s

static func full(c: Control, l := 0.0, t := 0.0, r := 0.0, b := 0.0) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT); c.offset_left = l; c.offset_top = t; c.offset_right = -r; c.offset_bottom = -b; return c

static func stars(n: int, sz := 22) -> HBoxContainer:
	var h := hbox(2)
	for i in 5: h.add_child(icon("star", sz, GOLD if i < n else Color(1, 1, 1, .22)))
	return h
