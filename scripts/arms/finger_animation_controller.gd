extends RefCounted
## FingerAnimationController: menutup jari sendi demi sendi sampai menyentuh permukaan benda.
## Benda didekati dengan kapsul (titik a-b, jari-jari r) di ruang tangan.
const RF := .0088
var rig; var cache := {}

func _init(r) -> void: rig = r

func _pts(f: int, a: Array) -> Array:
	## posisi sendi (ruang tangan) untuk sudut a
	var nm: Array = []; for i in rig.chain[f]: nm.append(rig.names[i])
	var g: Transform3D = rig.hand_rest[nm[0]]; var s: float = rig.side
	if f == 4: g = Transform3D(Basis(Vector3(0, 0, 1), s * a[3]) * Basis(Vector3(0, 1, 0), -s * a[4]) * g.basis * Basis(Vector3(1, 0, 0), -a[0]), g.origin)
	var o := [g.origin]
	for j in range(1, nm.size()):
		var l: Transform3D = rig.hand_rest[nm[j - 1]].affine_inverse() * rig.hand_rest[nm[j]]; g = g * l; o.append(g.origin)
		if j < nm.size() - 1:
			var sp: float = a[3] if j == 1 and f < 4 else 0.0
			g = Transform3D(g.basis * Basis(Vector3(0, 1, 0), sp) * Basis(Vector3(1, 0, 0), -a[j if f == 4 else j - 1]), g.origin)
	return o

static func dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a; var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), .0000001), 0, 1); return p.distance_to(a + ab * t)

func _gap(P: Array, from: int, a: Vector3, b: Vector3, r: float) -> float:
	var m := 9.0
	for j in range(from, P.size() - 1): for t in [.35, .7, 1.0]: m = minf(m, dist(P[j].lerp(P[j + 1], t), a, b) - r - RF)
	return m

func solve(a: Vector3, b: Vector3, r: float, open := 0.0) -> Array:
	## open: celah tambahan (meter) untuk ancang-ancang sebelum memegang
	var k := "%.3f,%.3f,%.3f|%.3f,%.3f,%.3f|%.3f|%.3f" % [a.x, a.y, a.z, b.x, b.y, b.z, r, open]
	if cache.has(k): return cache[k]
	var out: Array = []; var rr := r + open
	for f in 4:
		var q := [0.0, 0.0, 0.0, 0.0]
		for j in 3:
			var lim: float = [1.55, 1.75, 1.15][j]
			while q[j] < lim:
				q[j] += .06
				if j == 0: q[1] = q[0] * .35
				if j < 2: q[2] = q[1] * .45
				if _gap(_pts(f, q), j + 1, a, b, rr) < 0.0: q[j] -= .06; break
		out.append(q)
	var best := [0.0, .2, .2, .3, 0.0]; var bc := 9.0
	for op in [0.0, .25, .5, .75, 1.0]:
		for sw in [-.3, 0.0, .3]:
			for fx in [0.0, .25, .5, .8, 1.1]:
				var q2 := [fx * .3, fx * .6, fx, op, sw]; var P := _pts(4, q2); var gp := _gap(P, 1, a, b, rr); var tipd := absf(dist(P[3], a, b) - rr - RF)
				var c := tipd + maxf(0.0, -gp) * 8.0 + absf(sw) * .003
				if c < bc: bc = c; best = q2
	out.append(best); cache[k] = out; return out

func penetration(p: Array, a: Vector3, b: Vector3, r: float) -> float:
	var m := 0.0
	for f in 5: m = maxf(m, -_gap(_pts(f, p[f]), 1, a, b, r))
	return m
