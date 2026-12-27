extends Node3D
## ArmRigController: satu Skeleton3D utuh per lengan.
## shoulder > upper_arm > elbow > forearm > forearm_twist > wrist > hand > 24 tulang jari.
## Kulit, lengan baju, dan tangan menempel (skinning) pada rangka yang sama, jadi tidak ada celah antar-sendi.
const FINGERS := ["index-finger","middle-finger","ring-finger","pinky-finger"]
var side := 1.0; var female := true; var sc := 1.0
var U := .30; var F := .262
var sk: Skeleton3D; var ix := {}; var hand_rest := {}   # nama tulang -> Transform3D di ruang tangan
var chain: Array = []                                    # [[idx,...] x5] telunjuk..kelingking, ibu jari
var names: Array = []
var palm: BoneAttachment3D
var top := Transform3D.IDENTITY

func build(right: bool, is_f: bool) -> void:
	side = 1.0 if right else -1.0; female = is_f; sc = .94 if female else 1.05; U *= sc; F *= sc
	sk = Skeleton3D.new(); add_child(sk); top_level = true; global_transform = Transform3D.IDENTITY
	_bone("shoulder", "", Transform3D.IDENTITY)
	_bone("upper_arm", "shoulder", Transform3D.IDENTITY)
	_bone("elbow", "upper_arm", Transform3D(Basis(), Vector3(0, 0, -U)))
	_bone("forearm", "elbow", Transform3D.IDENTITY)
	_bone("forearm_twist", "forearm", Transform3D(Basis(), Vector3(0, 0, -F * .55)))
	_bone("wrist", "forearm_twist", Transform3D(Basis(), Vector3(0, 0, -F * .45)))
	_bone("hand", "wrist", Transform3D(Basis().scaled(Vector3.ONE * sc), Vector3.ZERO))
	var src := Mk.model("hand_r" if right else "hand_l"); var os: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]; var om: MeshInstance3D = src.find_children("*", "MeshInstance3D", true, false)[0]
	var B := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)) if right else Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))
	var M := Transform3D(B, -(B * os.get_bone_global_rest(os.find_bone("wrist")).origin))
	for i in os.get_bone_count(): hand_rest[os.get_bone_name(i)] = M * os.get_bone_global_rest(i)
	for f in FINGERS: _finger([f + "-metacarpal", f + "-phalanx-proximal", f + "-phalanx-intermediate", f + "-phalanx-distal", f + "-tip"])
	_finger(["thumb-metacarpal", "thumb-phalanx-proximal", "thumb-phalanx-distal", "thumb-tip"])
	var sn := Skin.new(); var os2 := om.skin
	for i in os2.get_bind_count():
		var b := os2.get_bind_bone(i); var nm := os.get_bone_name(b) if b >= 0 else str(os2.get_bind_name(i))
		var t := os2.get_bind_pose(i)
		if nm == "wrist": sn.add_bind(ix["hand"], hand_rest["wrist"] * t)
		else: sn.add_bind(ix[nm], t)
	var hm := MeshInstance3D.new(); hm.mesh = om.mesh; hm.skin = sn; sk.add_child(hm); hm.skeleton = NodePath("..")
	var skin_m := Mk.food(Color("e0ab86") if female else Color("cf9468"), 120, .28, .07); hm.material_override = skin_m; hm.custom_aabb = AABB(Vector3.ONE * -4, Vector3.ONE * 8)
	src.free(); _arm_mesh(skin_m)
	palm = BoneAttachment3D.new(); sk.add_child(palm); palm.bone_name = "wrist"

func _bone(n: String, p: String, r: Transform3D) -> void:
	var i := sk.add_bone(n); ix[n] = i; names.append(n)
	if p != "": sk.set_bone_parent(i, ix[p])
	sk.set_bone_rest(i, r); sk.set_bone_pose(i, r)

func _finger(L: Array) -> void:
	var c: Array = []
	for i in L.size():
		var par: String = "hand" if i == 0 else L[i - 1]; var pr: Transform3D = Transform3D.IDENTITY if i == 0 else hand_rest[L[i - 1]]
		_bone(L[i], par, pr.affine_inverse() * hand_rest[L[i]]); c.append(ix[L[i]])
	chain.append(c)

func _w(z: float) -> Array:
	## bobot halus: bahu-siku-lengan bawah-puntiran-pergelangan
	var e := -U; var d := (e - z) / (.055 * sc)          # -1 di atas siku, +1 di bawah siku
	if z > e + .055 * sc: return [[ix.upper_arm, 1.0]]
	if d <= 0.0: var t := smoothstep(-1.0, 0.0, d); return [[ix.upper_arm, 1.0 - t], [ix.elbow, t]]
	if d < 1.0: var t2 := smoothstep(0.0, 1.0, d); return [[ix.elbow, 1.0 - t2], [ix.forearm, t2]]
	var tz := (e - z) / F
	if tz < .72: var t3 := smoothstep(.28, .72, tz); return [[ix.forearm, 1.0 - t3], [ix.forearm_twist, t3]]
	var t4 := smoothstep(.78, 1.0, tz); return [[ix.forearm_twist, 1.0 - t4], [ix.wrist, t4]]

func _tube(rings: Array, m: Material, seg := 24) -> void:
	## rings: [z, rx, ry, cy] -> tabung ber-skin
	var V := PackedVector3Array(); var N := PackedVector3Array(); var UV := PackedVector2Array(); var BI := PackedInt32Array(); var W := PackedFloat32Array(); var I := PackedInt32Array(); var n := rings.size()
	for r in n:
		var q: Array = rings[r]; var a: Array = rings[maxi(r - 1, 0)]; var b: Array = rings[mini(r + 1, n - 1)]; var ww := _w(q[0]); var dz: float = b[0] - a[0]
		for s in seg + 1:
			var t := TAU * s / seg; var c := cos(t); var sn := sin(t); var fold := 0.0
			if q.size() > 4: fold = q[4] * sin(t * 3.0 + q[0] * 90.0)
			V.append(Vector3(c * (q[1] + fold), sn * (q[2] + fold) + q[3], q[0])); var dr: float = ((b[1] - a[1]) + (b[2] - a[2])) * .5
			N.append(Vector3(c / maxf(q[1], .001), sn / maxf(q[2], .001), 0).normalized() * absf(dz) + Vector3(0, 0, -dr * signf(dz)) if absf(dz) > .0001 else Vector3(0, 0, signf(-dr))); N[-1] = N[-1].normalized()
			UV.append(Vector2(float(s) / seg, float(r) / n))
			for k in 4: BI.append(ww[k][0] if k < ww.size() else 0); W.append(ww[k][1] if k < ww.size() else 0.0)
	for r in n - 1:
		for s in seg:
			var a2 := r * (seg + 1) + s; var b2 := a2 + seg + 1
			for i in [a2, a2 + 1, b2, b2, a2 + 1, b2 + 1]: I.append(i)
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = UV; A[Mesh.ARRAY_BONES] = BI; A[Mesh.ARRAY_WEIGHTS] = W; A[Mesh.ARRAY_INDEX] = I
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = m; mi.skin = _skin(); mi.custom_aabb = AABB(Vector3.ONE * -4, Vector3.ONE * 8); sk.add_child(mi); mi.skeleton = NodePath("..")

var _sk: Skin
func _skin() -> Skin:
	if _sk == null:
		_sk = Skin.new()
		for i in sk.get_bone_count(): _sk.add_bind(i, sk.get_bone_global_rest(i).affine_inverse())
	return _sk

func _arm_mesh(skin_m: Material) -> void:
	var c: Array = G.COLORS[G.s.color]; var cloth := Mk.food(Color(str(c[1])), 260, .02, .05); var trim := Mk.food(Color(str(c[2])), 200, .05, .06)
	var L := U + F; var full: bool = female or G.s.sleeve == "panjang"
	var P := [[.02, .046, .046], [-.10, .045, .047], [-U + .06, .040, .043], [-U + .02, .0385, .042], [-U - .01, .039, .042], [-U - .05, .0415, .040], [-U - .10, .040, .037], [-L + .10, .0335, .0285], [-L + .05, .0285, .0225], [-L + .02, .0268, .0195], [-L, .0264, .0187], [-L - .014, .0262, .0184]]
	var R := []
	for p in P:
		if full and p[0] > -L + .055: continue      # lengan panjang: tidak ada kulit sama sekali di balik kain, jadi mustahil menembus
		R.append([p[0], p[1] * sc, p[2] * sc, -.0004])
	_tube(R, skin_m)
	var stop := -L + (.016 if full else .150); var S := []; var n := 34
	for i in n + 1:
		var t := float(i) / n; var z := lerpf(.05, stop, t); var be := absf(z + U) / .07
		var rr := lerpf(.064, .0465, smoothstep(.05, -U, z)) if z > -U else lerpf(.0465, .0365 if full else .046, smoothstep(-U, -L, z))
		var wr := .0011 * sin(i * 2.1) + .0021 * maxf(0.0, 1.0 - be) * sin(i * 3.1)
		S.append([z, (rr + wr) * sc, (rr * (.98 if z > -U else lerpf(.98, .84, smoothstep(-U, -L, z))) - wr) * sc, -.0005, .0013])
	S.append([stop - .001, S[-1][1] * .93, S[-1][2] * .93, -.0005]); _tube(S, cloth, 28)
	if full:
		var k := -L + .058; var cf := []
		for q in [[k + .001, .0385, .0335], [k, .0445, .0395], [-L + .035, .0432, .0372], [-L + .012, .0422, .0352], [-L + .010, .0400, .0332], [-L + .012, .030, .0232]]: cf.append([q[0], q[1] * sc, q[2] * sc, -.0005])
		_tube(cf, trim if not female else cloth, 28)
		if female: _tube([[-L + .05, .0325 * sc, .027 * sc, 0.0], [-L + .012, .0305 * sc, .0232 * sc, -.0005], [-L - .001, .0292 * sc, .0215 * sc, -.0005], [-L - .003, .0276 * sc, .0198 * sc, -.0005]], trim, 28)
	else:
		_tube([[stop + .05, .049 * sc, .0465 * sc, 0.0], [stop + .049, .053 * sc, .0505 * sc, 0.0], [stop - .004, .052 * sc, .049 * sc, 0.0], [stop - .006, .0465 * sc, .0435 * sc, 0.0]], trim, 28)

func apply(g: Dictionary, fp: Array) -> void:
	## g: transform dunia tiap tulang utama; fp: sudut jari hasil FingerAnimationController
	var prev := Transform3D.IDENTITY
	for n in ["shoulder", "upper_arm", "elbow", "forearm", "forearm_twist", "wrist"]:
		sk.set_bone_pose(ix[n], prev.affine_inverse() * g[n]); prev = g[n]
	for f in 5:
		var c: Array = chain[f]; var a: Array = fp[f]
		for j in c.size() - 1:
			var rest := sk.get_bone_rest(c[j])
			if j == 0:
				if f == 4: sk.set_bone_pose(c[0], Transform3D(Basis(Vector3(0, 0, 1), side * a[3]) * Basis(Vector3(0, 1, 0), -side * a[4]) * rest.basis * Basis(Vector3(1, 0, 0), -a[0]), rest.origin))
				continue
			var sp: float = a[3] if j == 1 and f < 4 else 0.0
			sk.set_bone_pose(c[j], Transform3D(rest.basis * Basis(Vector3(0, 1, 0), sp) * Basis(Vector3(1, 0, 0), -a[j if f == 4 else j - 1]), rest.origin))
