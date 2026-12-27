extends Node3D
## Tampilan isi alat masak: potongan bergerak saat diaduk, cairan, uap, asap, percikan.
const Food := preload("res://scripts/ingredients/food.gd")
var v                       # vessel
var R := .125; var base := .012
var groups := {}            # kunci batch -> {mm, pos, tgt, n, ...}
var liquid: MeshInstance3D; var lm: ShaderMaterial
var mound: MeshInstance3D
var steam: CPUParticles3D; var smoke: CPUParticles3D; var spat: CPUParticles3D
var stirv := 0.0; var dirty := 0.0
var sauce := Color(1, 1, 1, 0); var raws := Color.WHITE; var pizza := false; var incoming := false; var fill := 1.0; var settle := 0.0

func setup(vs, r: float, b: float) -> void:
	v = vs; R = r; base = b
	lm = ShaderMaterial.new(); lm.shader = load("res://shaders/liquid.gdshader")
	liquid = Mk.put(self, Mk.cyl(1, 1, .0005, 40), lm, Vector3.ZERO, Vector3.ZERO, false); liquid.visible = false
	steam = _part(Color(1, 1, 1, .13), .9, .34, 26); smoke = _part(Color(.32, .32, .34, .22), 1.4, .5, 22); spat = _part(Color(1, .86, .5, .9), .35, .5, 10)
	spat.gravity = Vector3(0, -3.2, 0); spat.initial_velocity_max = .9; spat.initial_velocity_min = .5; spat.scale_amount_min = .03; spat.scale_amount_max = .05; spat.scale_amount_curve = null; spat.spread = 40

func _part(c: Color, life: float, vel: float, n: int) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = n if G.quality() > 0 else n / 2; p.lifetime = life * 1.6; p.emitting = false; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = R * .55
	p.direction = Vector3.UP; p.spread = 12; p.gravity = Vector3(0, .12, 0); p.initial_velocity_min = vel * .3; p.initial_velocity_max = vel * .6
	var q := QuadMesh.new(); q.size = Vector2(.16, .16); var m := StandardMaterial3D.new(); m.shading_mode = 0; m.transparency = 1; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = Mk.soft(); m.vertex_color_use_as_albedo = true; m.billboard_keep_scale = true; m.proximity_fade_enabled = false; q.material = m; p.mesh = q
	var cv := Curve.new(); cv.add_point(Vector2(0, .3)); cv.add_point(Vector2(1, 1)); p.scale_amount_curve = cv
	var g := Gradient.new(); g.colors = PackedColorArray([Color(c.r, c.g, c.b, 0), c, Color(c.r, c.g, c.b, 0)]); g.offsets = PackedFloat32Array([0, .25, 1]); p.color_ramp = g
	p.position.y = base + .02; add_child(p); return p

func depth() -> float: return (v.water + v.oil) / 1e6 / (PI * R * R)

func key(b: Dictionary) -> String: return b.id + b.f

func sync() -> void:
	## samakan grup visual dengan isi vessel
	var seen := {}; pizza = not v.find("adonan").is_empty()
	for b in v.batches:
		if b.d.k in ["q","l","o","w"]: continue
		var k := key(b); seen[k] = true
		var m := Food.piece_mass(b.id, b.f); var cap := (900 if G.quality() >= 2 else 520) if m < .3 else 130
		if m < .1: cap = 160
		var n := clampi(int(ceil(b.g / m)), 1, cap)
		if groups.has(k) and groups[k].n >= n: groups[k].b = b; continue
		var old = groups.get(k); var g := {"b":b,"n":n,"m":m}
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = Food.piece(b.id, b.f) if not (pizza and b.id == "keju") else Food.melt(); mm.instance_count = n
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Food.pmat(b.id, b.f); mi.custom_aabb = AABB(Vector3(-.3, -.1, -.3), Vector3(.6, .6, .6)); add_child(mi)
		if m < .3: mi.cast_shadow = 0
		var ab := mm.mesh.get_aabb(); g.big = maxf(ab.size.x, ab.size.z) * .5; g.h = ab.size.y; g.lo = -ab.position.y; g.mi = mi
		g.p = PackedVector2Array(); g.u = PackedFloat32Array(); g.a = PackedFloat32Array(); g.fall = PackedFloat32Array()
		for i in n:
			var q := sqrt((i + .5) / n); var a = i * 2.39996 + v.batches.find(b) * 1.1; var rr := maxf(0.0, (R - g.big * .8)) * q
			if n == 1: rr = 0.0
			elif n <= 6: rr = maxf(R - g.big, g.big * .9) * .62; a = TAU * i / n
			g.p.append(Vector2(cos(a), sin(a)) * rr); g.u.append(fmod(i * .618034 + v.batches.size() * .37, 1.0)); g.a.append(i * 2.1); g.fall.append(.10 + .10 * fmod(i * .37, 1.0))
		if old: old.mi.queue_free(); for i in old.n: g.p[i] = old.p[i]; g.fall[i] = 0.0
		g.home = g.p.duplicate(); g.rev = n if not incoming else (old.rev if old else 0)
		groups[k] = g
	for k in groups.keys():
		if not seen.has(k): groups[k].mi.queue_free(); groups.erase(k)
	dirty = 1.2

func expect() -> void: incoming = true; fill = 0.0

func land(f: float, wp: Vector3) -> void:
	## potongan ke-i muncul tepat di titik jatuhnya, lalu bergeser mengisi tempat
	var lp := to_local(wp); fill = f; dirty = .8; settle = 1.4
	for k in groups:
		var g: Dictionary = groups[k]; var m := int(ceil(g.n * f))
		for i in range(g.rev, m):
			var o := Vector2(lp.x, lp.z) + Vector2(cos(i * 2.4), sin(i * 2.4)) * .012; g.p[i] = o.limit_length(maxf(R - g.big * .75, 0.0)) if g.n > 6 else g.p[i]; g.fall[i] = 0.0
		g.rev = maxi(g.rev, m)

func landed() -> void: incoming = false; land(1.0, global_position)

func height(r: float) -> float:
	var H: float = minf(v.solids() / 1.05e6 / (PI * R * R * .5), .055) * lerpf(.35, 1.0, fill)
	return H * (1.0 - pow(r / R, 2.0) * .85)

func tick(dt: float, tip: Vector2, vel: Vector2, stirring: bool) -> void:
	stirv = lerpf(stirv, 1.0 if stirring else 0.0, 1.0 - exp(-6.0 * dt))
	var liq: float = v.water + v.oil; var dep := depth()
	var tint := Color(.80, .87, .88, .30); var q := Vector3.ZERO; var w := 0.0; var op := 0.0
	for b in v.batches:
		var pw := 0.0
		if b.d.k == "l": pw = b.raw * (3.0 if b.id != "santan" else 1.4 * clampf(v.water / 300.0, .06, 1.0))
		elif b.id in ["kunyit","paprika","gochujang"]: pw = b.g * 14.0
		elif b.f == "h": pw = b.g * 1.2
		elif b.id in ["kaldu","ketumbar"]: pw = b.g * 3.0
		elif b.id == "tomat" and b.c > .6: pw = b.g * .8
		if pw > 0:
			var c: Color = Food.color(b) if b.f == "h" else b.d.c2
			q += Vector3(c.r, c.g, c.b) * pw; w += pw
	if w > 0: var s := q / w; sauce = Color(pow(s.x, .62), pow(s.y, .62), pow(s.z, .62), clampf(w / maxf(v.total(), 1.0) * 4.2, 0, .86)); raws = Color(s.x, s.y, s.z); op = clampf(w / maxf(v.water + 1.0, 1.0) * 5.0, 0, 1)
	else: sauce.a = 0
	if v.oil > v.water: tint = Color(.93, .70, .20, .42)
	if w > 0: tint = tint.lerp(Color(raws.r, raws.g, raws.b, .93), op)
	liquid.visible = liq > 8.0
	if liquid.visible:
		var rr: float = R * clampf(sqrt(liq / 60.0), .35, 1.0) * (1.0 + minf(dep, .06) * .8); if pizza: rr = .1
		liquid.scale = Vector3(rr, 1, rr); liquid.position.y = base + maxf(dep, .0012) if not pizza else base + .0082
		lm.set_shader_parameter("tint", tint); lm.set_shader_parameter("boil", maxf(v.boil, clampf(v.sizzle, 0, 1) * .8 if v.oil > 100 else 0.0)); lm.set_shader_parameter("stirv", stirv); lm.set_shader_parameter("oilv", clampf(v.oil / 30.0, 0, 1) if v.water > 40 else 0.0)
	steam.emitting = v.boil > .15 or v.sizzle > .12 or (v.T > 75 and v.total() > 60); smoke.emitting = v.smoke > .15; spat.emitting = v.sizzle > .3 and v.oil > 8 and not v.bath()
	steam.position.y = base + dep + .02
	if stirring: dirty = .7
	dirty -= dt; settle -= dt
	var recolor: bool = Engine.get_process_frames() % 20 == 0
	if dirty > 0.0 or recolor: _pieces(dt, tip, vel, stirring, dep)

func _pieces(dt: float, tip: Vector2, vel: Vector2, stirring: bool, dep: float) -> void:
	var push := vel.limit_length(.9) * dt * .9; var fr := .062
	for k in groups:
		var g: Dictionary = groups[k]; var mm: MultiMesh = g.mi.multimesh; var b: Dictionary = g.b
		var col := Food.color(b); var a0 := col.a
		if sauce.a > 0 and not pizza and v.batches.size() > 1: col = col.lerp(Color(col.r * sauce.r, col.g * sauce.g, col.b * sauce.b), sauce.a * (.6 if b.d.k == "p" else 1.0) if b.f != "b" else 0.0); col.a = a0
		var big: float = g.big; var lim := maxf(R - big * .75, 0.0); var n: int = g.n; var few := n <= 6
		var fl: bool = dep > g.h * 1.6 and dep > .012
		var top = base + dep - g.h * .55
		var buf := PackedFloat32Array(); buf.resize(n * 16)
		var P: PackedVector2Array = g.p; var A: PackedFloat32Array = g.a; var U: PackedFloat32Array = g.u; var F: PackedFloat32Array = g.fall
		var bobt := Time.get_ticks_msec() * .001
		var hm: PackedVector2Array = g.home; var rv: int = g.rev
		for i in n:
			if i >= rv: continue
			var p := P[i]
			if settle > 0.0 and not stirring and not few: p = p.lerp(hm[i], minf(dt * 3.0, .5)); P[i] = p
			if stirring:
				var d := p - tip; var l := d.length()
				if l < fr + big * .5:
					var kf := 1.0 - l / (fr + big * .5)
					p += push * (kf * 1.4) * (.35 if few else 1.0) + d.normalized() * kf * .0007
					A[i] += kf * .22; U[i] = fmod(U[i] + kf * .13, 1.0)
				elif not few: p = p.rotated(dt * .35)
				var pl := p.length()
				if not few and pl > .001: p *= lerpf(1.0, lim * sqrt(fmod(U[i] * 7.31, 1.0)) / pl, minf(dt * 4.0, .3)); pl = p.length()
				if pl > lim: p = p * (lim / pl) * (1.0 - .25 * U[i] * dt * 8.0)
				P[i] = p
			if F[i] > 0.0: F[i] = maxf(0.0, F[i] - dt * .9)
			var r := p.length(); var y: float
			if few: y = base + .0008 + g.lo
			elif pizza: y = base + .0085 + g.lo + .003 * U[i]; p = p * minf(1.0, .096 / maxf(r, .001)) if r > .096 else p
			else: y = base + g.lo + height(r) * U[i]
			if fl and (few or U[i] > .45): y = maxf(y, top + .0015 * sin(bobt * 2.0 + i) * (1.0 + v.boil * 2.0) + g.lo * .2)
			if stirring and not few and (p - tip).length() < fr: y += .006 * U[i]
			y += F[i]
			var tl := 0.0 if few else (.55 if g.m < 3.0 else .3); var tx := sin(A[i] * 1.7 + i) * tl; var tz := cos(A[i] * 1.3 + i * 2.0) * tl
			var ca := cos(A[i]); var sa := sin(A[i]); var o := i * 16
			# basis rotasi kecil: Y lalu kemiringan
			buf[o] = ca; buf[o + 1] = -tz; buf[o + 2] = sa; buf[o + 3] = p.x
			buf[o + 4] = ca * tz + sa * tx; buf[o + 5] = 1.0; buf[o + 6] = sa * tz - ca * tx; buf[o + 7] = y
			buf[o + 8] = -sa; buf[o + 9] = tx; buf[o + 10] = ca; buf[o + 11] = p.y
			var br := .93 + .14 * fmod(i * .7548, 1.0)
			buf[o + 12] = col.r * br; buf[o + 13] = col.g * br; buf[o + 14] = col.b * br; buf[o + 15] = clampf(col.a + (.08 * (U[i] - .5) if a0 < .97 else 0.0), 0, 1)
		g.p = P; g.a = A; g.u = U; g.fall = F
		mm.buffer = buf
	# gundukan dalam supaya tumpukan terlihat penuh
	var sol: float = v.solids()
	if mound == null: mound = Mk.put(self, Mk.lathe([1, 0, .96, .22, .8, .52, .5, .82, .2, .97, 0, 1], 28), Mk.food(Color(1, 1, 1), 160, .4, .3).duplicate(), Vector3.ZERO, Vector3.ZERO, false)
	var hh := height(0.0) * .72; mound.visible = fill > .7 and sol > 150.0 and dep < hh and v.kind != "oven" and _grainy()
	if mound.visible:
		mound.scale = Vector3(R * .93, hh, R * .93); mound.position.y = base
		var c := Vector3.ZERO; var tw := 0.0
		for b in v.batches:
			if b.d.k in ["q","l","o","w"]: continue
			var cc := Food.color(b); c += Vector3(cc.r, cc.g, cc.b) * b.g; tw += b.g
		c /= maxf(tw, 1.0); var mc := Color(c.x, c.y, c.z) * .82; if sauce.a > 0: mc = mc.lerp(Color(mc.r * sauce.r, mc.g * sauce.g, mc.b * sauce.b), sauce.a)
		mc.a = 1; mound.material_override.set_shader_parameter("tint", mc)

func _grainy() -> bool:
	for b in v.batches: if b.id in ["nasi","beras"]: return true
	return false
