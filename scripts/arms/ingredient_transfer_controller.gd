extends Node3D
## IngredientTransferController: bahan meluncur keluar wadah karena gravitasi, memantul kecil di alat masak, lalu diam.
## Cairan mengalir hanya saat mulut botol miring. Fisika dihitung di _physics_process.
const Gv := 9.8
class Job:
	var src: Node3D; var mm: Array = []; var P: Array = []; var tgt := {}; var land: Callable; var t := 0.0; var n := 0; var done := 0; var lip := Vector3.ZERO; var tilt := .75; var span := .45; var solid: Node3D; var end := false
var jobs: Array = []
var st_mesh: MeshInstance3D; var st_im := ImmediateMesh.new(); var stream := {}; var stats := {"pieces":0,"landed":0,"through":0}

func _ready() -> void:
	st_mesh = MeshInstance3D.new(); st_mesh.mesh = st_im; st_mesh.cast_shadow = 0; add_child(st_mesh)

func spill(src: Node3D, pile: Node3D, tgt: Dictionary, lip: Vector3, land: Callable, span := .45) -> Job:
	## src: wadah yang dipegang; pile: isi (anak src); tgt: {c, r0, r1, h}; lip: arah bibir di ruang wadah
	var j := Job.new(); j.src = src; j.tgt = tgt; j.lip = lip; j.land = land; j.span = span
	var inv := src.global_transform.affine_inverse(); var ms := pile.find_children("*", "MultiMeshInstance3D", true, false)
	if pile is MultiMeshInstance3D: ms.append(pile)
	var big := 0.0
	for m in ms:
		var gt: Transform3D = m.global_transform; m.get_parent().remove_child(m); add_child(m); m.transform = Transform3D.IDENTITY; m.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 6))
		for i in m.multimesh.instance_count:
			var x: Transform3D = inv * (gt * m.multimesh.get_instance_transform(i)); j.P.append({"m":m,"i":i,"l":x,"s":0,"v":Vector3.ZERO,"x":src.global_transform * x,"b":0,"w":Vector3(sin(i * 3.1), cos(i * 1.7), sin(i * 2.3)) * 9.0,"r":.004})
	if ms.is_empty():
		var gt2 := pile.global_transform; pile.get_parent().remove_child(pile); add_child(pile); pile.global_transform = gt2; j.solid = pile
		j.P.append({"m":null,"i":0,"l":inv * gt2,"s":0,"v":Vector3.ZERO,"x":gt2,"b":0,"w":Vector3(0, 0, -5),"r":.012})
	j.mm = ms; j.n = j.P.size(); stats.pieces += j.n
	# urutan keluar: yang paling dekat bibir & paling atas lebih dulu
	j.P.sort_custom(func(a, b): return a.l.origin.dot(lip) + a.l.origin.y * .7 > b.l.origin.dot(lip) + b.l.origin.y * .7)
	for i in j.n: j.P[i].d = span * float(i) / maxf(j.n, 1)
	jobs.append(j); return j

func tilt_of(n: Node3D) -> float: return n.global_basis.y.normalized().angle_to(Vector3.UP)

func _physics_process(dt: float) -> void:
	for j in jobs: _step(j, dt * .5); _step(j, dt * .5); _draw_job(j)
	for j in jobs.duplicate():
		if j.done >= j.n and not j.end: j.end = true; jobs.erase(j); get_tree().create_timer(.05).timeout.connect(_free_job.bind(j))

func _free_job(j: Job) -> void:
	for m in j.mm: if is_instance_valid(m): m.queue_free()
	if is_instance_valid(j.solid): j.solid.queue_free()

func _step(j: Job, dt: float) -> void:
	var ok := is_instance_valid(j.src); var tl := tilt_of(j.src) if ok else 2.0
	if tl > j.tilt: j.t += dt
	var B := j.src.global_transform if ok else Transform3D.IDENTITY; var c: Vector3 = j.tgt.c
	for p in j.P:
		match p.s:
			0:
				if ok: p.x = B * p.l
				if j.t > p.d and tl > j.tilt: p.s = 1; p.u = 0.0; p.uv = .05
			1:   # meluncur di dinding wadah menuju bibir
				p.uv += Gv * sin(minf(tl, 1.5)) * dt * .8; p.u += p.uv * dt; var q: Vector3 = p.l.origin; var e: float = j.lip.length(); var go = q + j.lip.normalized() * p.u; var y0: float = q.y
				go.y = lerpf(y0, maxf(y0, .036), clampf(p.u / maxf(e - q.dot(j.lip.normalized()), .01), 0, 1)); go -= Vector3(go.x, 0, go.z).slide(j.lip.normalized()) * minf(p.u * 5.0, .55); p.x = B * Transform3D(p.l.basis, go)
				if go.dot(j.lip.normalized()) >= e: p.s = 2; p.v = B.basis.orthonormalized() * (j.lip.normalized() * p.uv * .7) + Vector3(sin(p.i * 5.1), 0, cos(p.i * 3.7)) * .07
			2:
				p.v.y -= Gv * dt; var o: Vector3 = p.x.origin + p.v * dt; var h := o - c; var hr := Vector2(h.x, h.z).length(); var k := clampf(h.y / maxf(j.tgt.h, .001), 0, 1); var wall: float = lerpf(j.tgt.r0, j.tgt.r1, k) - p.r
				if h.y < j.tgt.h and hr > wall and hr > .0001:                                    # dinding wajan/panci
					var nr := Vector3(h.x, 0, h.z) / hr; o -= nr * (hr - wall); var vn: float = p.v.dot(nr); if vn > 0.0: p.v -= nr * vn * 1.25
					if h.y > j.tgt.h * .9 and hr > j.tgt.r1 + .05: stats.through += 1
				var fl: float = c.y + p.r + j.tgt.get("top", 0.0)
				if o.y < fl:
					o.y = fl; p.b += 1; p.v = Vector3(p.v.x * .5, absf(p.v.y) * .22, p.v.z * .5); p.w *= .4
					if p.b >= 2 or p.v.y < .12: p.s = 3; j.done += 1; stats.landed += 1; if j.land.is_valid(): j.land.call(float(j.done) / j.n, o)
				var wl: float = p.w.length(); if wl > .01: p.x.basis = Basis(p.w / wl, wl * dt) * p.x.basis
				p.x.origin = o

func _draw_job(j: Job) -> void:
	for p in j.P:
		if p.m: p.m.multimesh.set_instance_transform(p.i, p.x if p.s < 3 else Transform3D(Basis().scaled(Vector3.ZERO), p.x.origin))
		elif is_instance_valid(j.solid): j.solid.global_transform = p.x; j.solid.visible = p.s < 3

# ---------- cairan ----------
func flow(mouth: Vector3, dir: Vector3, y: float, f: float, c: Color, snd := "pour_sauce") -> void:
	stream = {"m":mouth,"d":dir,"y":y,"f":f,"c":c,"n":snd}

func _process(_dt: float) -> void:
	st_im.clear_surfaces()
	if stream.is_empty() or stream.f < .03: Sfx.loop("pour_pot", 0.0); Sfx.loop("pour_sauce", 0.0); return      # bunyi tuang hanya saat cairan benar-benar mengalir
	var deep: bool = stream.get("n", "") == "pour_pot"; Sfx.loop("pour_pot" if deep else "pour_sauce", clampf(.25 + stream.f * .5, 0, .8), stream.m); Sfx.loop("pour_sauce" if deep else "pour_pot", 0.0)
	var s := stream; var v: Vector3 = s.d * .28; var m: Vector3 = s.m; var hh := maxf(m.y - s.y, .001); var T := (v.y + sqrt(maxf(v.y * v.y + 2.0 * Gv * hh, .0001))) / Gv; var N := 12; var R: Array = []; var ti := Time.get_ticks_msec() * .001
	for i in N + 1:
		var t := T * i / N; var p := m + v * t - Vector3(0, .5 * Gv * t * t, 0); var sp := (v - Vector3(0, Gv * t, 0)).length(); var r: float = .0062 * sqrt(s.f) * sqrt(.45 / maxf(sp, .45)) * (1.0 + .12 * sin(i * 1.9 - ti * 30.0)); R.append([p, r])
	st_mesh.material_override = Mk.mat(Color(s.c.r, s.c.g, s.c.b, .82 if s.c.s > .1 else .55), .08); st_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N:
		for k in 8:
			var a := TAU * k / 8; var b := TAU * (k + 1) / 8; var na := Vector3(cos(a), 0, sin(a)); var nb := Vector3(cos(b), 0, sin(b)); var A0: Vector3 = R[i][0] + na * R[i][1]; var B0: Vector3 = R[i][0] + nb * R[i][1]; var A1: Vector3 = R[i + 1][0] + na * R[i + 1][1]; var B1: Vector3 = R[i + 1][0] + nb * R[i + 1][1]
			for q in [[A0, na], [B0, nb], [A1, na], [B0, nb], [B1, nb], [A1, na]]: st_im.surface_set_normal(q[1]); st_im.surface_add_vertex(q[0])
	st_im.surface_end()

func stop_flow() -> void: stream = {}
