extends Node3D
## HandController: dua tangan ber-tulang, kurva jari prosedural + IK lengan bawah, dicampur halus antar-pose.
## Hanya tangan dan lengan bawah yang pernah tampil; wajah & badan tidak pernah dirender.
const POSES := {"idle":[.25,.3,.35,.4,.15],"grip":[1.15,1.2,1.25,1.3,.55],"hold":[.85,.9,.95,1.0,.42],"pinch":[.75,.8,.55,.5,.62],"flat":[.12,.12,.14,.18,.1],"claw":[.95,1.0,1.0,.95,.3],"bowl":[.55,.6,.65,.7,.3]}
var H := []                # [kanan, kiri]
var female := true
var tool := ""
var tool_node: Node3D
var held: Node3D

func setup() -> void:
	female = G.s.chef == "f"
	for side in 2:
		var root := Node3D.new(); add_child(root)
		var flip := Node3D.new(); root.add_child(flip); flip.scale = Vector3.ONE * (.93 if female else 1.04)
		var m := Mk.model("hand_r" if side == 0 else "hand_l"); flip.add_child(m)
		# sumbu model -> jari ke -Z, punggung tangan +Y, ibu jari ke dalam
		m.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)) if side == 0 else Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)), Vector3.ZERO)
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		m.position = -(m.basis * sk.get_bone_global_rest(sk.find_bone("wrist")).origin)
		var mi: MeshInstance3D = m.find_children("*", "MeshInstance3D", true, false)[0]
		var skin := Mk.food(Color("e0ab86") if female else Color("cf9468"), 120, .28, .07, Color(0, 0, 0, 0)); mi.material_override = skin; mi.extra_cull_margin = 1.0
		var ch := []; var gr := []
		for i in sk.get_bone_count(): gr.append(sk.get_bone_global_rest(i))
		for f in ["index-finger", "middle-finger", "ring-finger", "pinky-finger"]: ch.append([sk.find_bone(f + "-metacarpal"), sk.find_bone(f + "-phalanx-proximal"), sk.find_bone(f + "-phalanx-intermediate"), sk.find_bone(f + "-phalanx-distal"), sk.find_bone(f + "-tip")])
		ch.append([sk.find_bone("thumb-metacarpal"), sk.find_bone("thumb-phalanx-proximal"), sk.find_bone("thumb-phalanx-distal"), sk.find_bone("thumb-tip")])
		var arm := Node3D.new(); add_child(arm); _arm(arm, skin)
		var h := {"root":root,"sk":sk,"ch":ch,"gr":gr,"arm":arm,"curl":POSES.idle.duplicate(),"want":POSES.idle,"pos":Vector3(.3 if side == 0 else -.3, 1.0, .2),"rot":Vector3.ZERO,"tp":Vector3.ZERO,"tr":Vector3.ZERO,"side":1.0 if side == 0 else -1.0,"sp":9.0}
		h.tp = h.pos; H.append(h)

func _arm(a: Node3D, skin: Material) -> void:
	## lengan: pergelangan di titik asal, memanjang ke +Z
	var col: Array = G.COLORS[G.s.color]; var cloth := Mk.food(Color(str(col[1])), 260, .02, .05); var trim := Mk.food(Color(str(col[2])), 200, .05, .06)
	var full: bool = female or G.s.sleeve == "panjang"
	Mk.put(a, Mk.loft([[Vector3(0, 0, -.012), .024, .018], [Vector3(0, 0, .02), .0255, .02], [Vector3(0, 0, .07), .029, .025], [Vector3(0, 0, .16), .038, .036], [Vector3(0, 0, .26), .044, .043]], 20), skin)
	var s := .0 if full else .15
	if female: Mk.put(a, Mk.loft([[Vector3(0, 0, -.004), .0262, .0215], [Vector3(0, 0, .0), .0285, .0238], [Vector3(0, 0, .05), .031, .027], [Vector3(0, 0, .08), .033, .03]], 22), trim)
	var o := .022 if female else 0.0
	var cuff := [[Vector3(0, 0, s + o - .001), .036 + s * .06, .031 + s * .08], [Vector3(0, 0, s + o - .002), .0405 + s * .07, .036 + s * .09], [Vector3(0, 0, s + o + .045), .042 + s * .07, .038 + s * .09], [Vector3(0, 0, s + o + .047), .040 + s * .07, .036 + s * .09]]
	Mk.put(a, Mk.loft(cuff, 24), trim if not female else cloth)
	var R := []
	for i in 14:
		var t := i / 13.0; var w := .0016 * sin(i * 2.3)
		R.append([Vector3(.003 * sin(i * 1.7), .003 * cos(i * 1.3), s + o + .04 + t * (.42 - s)), .042 + s * .07 + t * .014 + w, .038 + s * .09 + t * .014 - w])
	Mk.put(a, Mk.loft(R, 26), cloth)

func pose(i: int, name: String) -> void: H[i].want = POSES[name]

func go(i: int, p: Vector3, r := Vector3.ZERO, sp := 9.0) -> void:
	H[i].tp = p; H[i].tr = r; H[i].sp = sp

const TIPS := {"spatula":Vector3(0, -.022, -.25),"pisau":Vector3(0, -.034, -.12),"pengupas":Vector3(0, -.002, -.078),"termometer":Vector3(0, 0, -.17)}
const PALM := Vector3(0, -.031, -.078)
var roll := 0.0; var tilt := 0.0; var held_up := false

func basis_of(r: Vector3) -> Basis: return Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)))

func go_tip(tip: Vector3, r: Vector3, sp := 20.0) -> void:
	## letakkan ujung alat di titik tip, posisi tangan mengikuti (IK sederhana)
	if tool_node == null: return
	go(0, tip - basis_of(r) * (tool_node.transform * TIPS[tool]), r, sp)

func go_palm(i: int, p: Vector3, r: Vector3, sp := 14.0) -> void: go(i, p - basis_of(r) * PALM, r, sp)

func set_tool(t: String) -> void:
	if t == tool: return
	tool = t
	if tool_node: tool_node.queue_free(); tool_node = null
	if t != "": tool_node = make_tool(t); tool_node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(74.0 if t != "pisau" else 64.0)), PALM); H[0].root.add_child(tool_node)

func set_held(n: Node3D, up := true) -> void:
	held_up = n != null and up; tilt = 0.0
	if held: held.queue_free()
	held = n
	if n and up: add_child(n)
	elif n: H[0].root.add_child(n); n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(60.0)), PALM)

static func make_tool(t: String) -> Node3D:
	## Alat dimodelkan sepanjang -Z dari genggaman (titik asal = telapak)
	var r := Node3D.new(); var blk := Mk.mat(Color("1b1b1d"), .42); var st := Mk.steel(.2)
	match t:
		"pisau":
			Mk.put(r, Mk.loft([[Vector3(0, 0, .058), .008, .010], [Vector3(0, 0, .05), .0095, .0135], [Vector3(0, 0, 0), .0085, .0115], [Vector3(0, 0, -.045), .0092, .0125], [Vector3(0, 0, -.052), .007, .011]], 14), blk)
			Mk.box(r, Vector3(.012, .026, .012), st, Vector3(0, -.003, -.058), .003)
			for z in [.035, .0, -.03]: Mk.put(r, Mk.cyl(.003, .003, .0195, 10), st, Vector3(0, 0, z), Vector3(0, 0, 90))
			var P := []
			for i in 13:
				var q := i / 12.0; var z := -.062 - q * .2; var topy := .010 - .012 * q * q; var bot := -.036 + .034 * pow(q, 2.6)
				P.append(PackedVector3Array([Vector3(.0011 * (1 - q * .6), topy, z), Vector3(.0010 * (1 - q * .6), (topy + bot) * .5, z), Vector3(0, bot, z), Vector3(-.0010 * (1 - q * .6), (topy + bot) * .5, z), Vector3(-.0011 * (1 - q * .6), topy, z), Vector3(.0011 * (1 - q * .6), topy, z)]))
			var bm := Mk.steel(.16).duplicate(); bm.cull_mode = 2; Mk.put(r, Mk.grid_mesh(P, false), bm)
		"spatula":
			var w := Mk.tmat("Wood050_C", 5.0, .5, Color(.86, .68, .5), "", false)
			Mk.put(r, Mk.loft([[Vector3(0, 0, .07), .004, .004], [Vector3(0, 0, .065), .009, .008], [Vector3(0, 0, -.03), .0085, .007], [Vector3(0, -.004, -.12), .0095, .006], [Vector3(0, -.008, -.15), .018, .0045], [Vector3(0, -.012, -.18), .031, .0034], [Vector3(0, -.018, -.23), .034, .0026], [Vector3(0, -.022, -.255), .032, .0016], [Vector3(0, -.0225, -.257), .028, .0004]], 18), w)
		"pengupas":
			Mk.put(r, Mk.loft([[Vector3(0, 0, .05), .006, .006], [Vector3(0, 0, .045), .01, .009], [Vector3(0, 0, -.03), .008, .008]], 14), blk)
			for s in [-1, 1]: Mk.box(r, Vector3(.003, .008, .045), st, Vector3(s * .021, 0, -.06), .001)
			Mk.box(r, Vector3(.045, .006, .008), st, Vector3(0, 0, -.037), .002); Mk.box(r, Vector3(.04, .0015, .012), st, Vector3(0, -.002, -.078), .0005)
		"termometer":
			Mk.box(r, Vector3(.026, .02, .075), Mk.mat(Color("c9352b"), .35), Vector3(0, .004, .0), .006); Mk.box(r, Vector3(.019, .002, .03), Mk.emit(Color(.55, .75, .6), .6), Vector3(0, .0145, .006), .001); Mk.put(r, Mk.cyl(.0016, .0008, .14, 8), st, Vector3(0, 0, -.105), Vector3(90, 0, 0))
		"saringan":
			Mk.put(r, Mk.cyl(.005, .005, .17, 10), st, Vector3(0, -.002, -.05), Vector3(90, 0, 0)); Mk.put(r, Mk.lathe([.02, -.03, .045, -.018, .06, .0, .062, .003, .058, .003, .044, -.014, .018, -.026], 28), Mk.steel(.35), Vector3(0, -.006, -.195))
	return r

func tick(dt: float, cam: Camera3D) -> void:
	for h in H:
		var k: float = 1.0 - exp(-h.sp * dt)
		h.pos = h.pos.lerp(h.tp, k)
		for a in 3: h.rot[a] = lerp_angle(h.rot[a], deg_to_rad(h.tr[a]), k)
		h.root.position = h.pos; h.root.rotation = h.rot
		if h.side > 0:
			roll = lerpf(roll, PI * .97 if held_up else 0.0, 1.0 - exp(-10.0 * dt)); h.root.rotation.z += roll
			if held and held_up:
				held.position = h.root.position + h.root.basis * (PALM + Vector3(0, .006, .004)); held.rotation = Vector3(0, cam.rotation.y, lerp_angle(held.rotation.z, deg_to_rad(tilt), k))
		for f in 5: h.curl[f] = lerpf(h.curl[f], h.want[f], 1.0 - exp(-12.0 * dt))
		_fk(h)
		# lengan bawah mengarah ke siku di bawah kamera
		var elbow: Vector3 = cam.global_position + cam.global_basis * Vector3(.27 * h.side, 0, .1) + Vector3(0, -.47, 0)
		var wr: Vector3 = h.root.position + h.root.basis * Vector3(0, .0, .008)
		var dir := (elbow - wr).normalized(); var up: Vector3 = h.root.basis.y
		if absf(dir.dot(up)) > .95: up = Vector3.UP if absf(dir.y) < .95 else Vector3.FORWARD
		var x := up.cross(dir).normalized()
		h.arm.transform = Transform3D(Basis(x, dir.cross(x), dir), wr)

func _fk(h: Dictionary) -> void:
	var sk: Skeleton3D = h.sk
	for f in 5:
		var c: Array = h.ch[f]; var g: Transform3D = h.gr[c[0]]; var prev: Transform3D = g
		if f == 4:
			prev = g * Transform3D(Basis(Vector3(0, 1, 0), -h.curl[4] * .35) * Basis(Vector3(1, 0, 0), -h.curl[4] * .55), Vector3.ZERO); sk.set_bone_pose(c[0], prev)
		for i in range(1, c.size()):
			var loc: Transform3D = h.gr[c[i - 1]].affine_inverse() * h.gr[c[i]]
			var ang: float = h.curl[f] * ([0, .85, 1.05, .7, 0][i] if f < 4 else [0, .5, .6, 0][i])
			prev = prev * loc * Transform3D(Basis(Vector3(1, 0, 0), -ang), Vector3.ZERO); sk.set_bone_pose(c[i], prev)
