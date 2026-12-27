extends Node3D
## HandController: fasad untuk kedua lengan manusia utuh. Menyatukan rig, IK, pose jari, gerak, genggaman, dan kamera.
## Bahu selalu menempel pada tubuh di luar layar; wajah & badan tidak pernah dirender.
const Rig := preload("res://scripts/arms/arm_rig_controller.gd")
const IK := preload("res://scripts/arms/human_ik_controller.gd")
const Pose := preload("res://scripts/arms/hand_pose_controller.gd")
const Fing := preload("res://scripts/arms/finger_animation_controller.gd")
const Motion := preload("res://scripts/arms/arm_motion_controller.gd")
const Grip := preload("res://scripts/arms/object_grip_controller.gd")
const Weight := preload("res://scripts/arms/object_weight_controller.gd")
const Body := preload("res://scripts/arms/first_person_arm_camera_controller.gd")
const HR := .0105                                            # jari-jari gagang alat
const MOUNT := {"pisau":Vector3(0, 36, 32),"spatula":Vector3(-14, 60, 0),"pengupas":Vector3(-8, 50, 0),"termometer":Vector3(-10, 40, 0),"saringan":Vector3(-6, 50, 0),"ulekan":Vector3(0, -90, 0)}   # kemiringan, arah, putaran alat di telapak
const TIPS := {"spatula":Vector3(0, -.022, -.25),"pisau":Vector3(0, -.034, -.15),"pengupas":Vector3(0, -.002, -.078),"termometer":Vector3(0, 0, -.17),"saringan":Vector3(0, -.03, -.195),"ulekan":Vector3(0, 0, -.085)}
var A: Array = []            # [kanan, kiri]
var body := Body.new(); var female := true; var sc := 1.0; var clock := 0.0; var bp := Vector3.INF
var tool := ""; var tool_node: Node3D
var held: Node3D; var held_p := {}

func setup() -> void:
	female = G.s.chef == "f"
	for i in 2:
		var r := Rig.new(); add_child(r); r.build(i == 0, female); sc = r.sc; var k := IK.new(); k.side = r.side; k.U = r.U; k.F = r.F
		var m := Motion.new(); m.pos = Vector3(.2 * r.side, 1.05, .25); m.tp = m.pos
		A.append({"rig":r,"ik":k,"pose":Pose.new(r.side),"fing":Fing.new(r),"mo":m,"side":r.side,"follow":Callable(),"sag":0.0,"load":0.0,"c":Vector3.ZERO,"raw":m.pos,"fix":Vector3.ZERO})

# ---------- perintah gerak ----------
static func q(x: float, y: float, z: float) -> Quaternion: return Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))

func move(i: int, key: String, wrist: Vector3, r: Quaternion, T := .4, st := "", arc := .12) -> void:
	A[i].follow = Callable(); A[i].raw = wrist; A[i].mo.set_goal(key, wrist, r, T, arc, st); A[i].c = Vector3.ZERO

func at(i: int, key: String, p: Vector3, r: Quaternion, c: Vector3, T := .4, st := "", arc := .12) -> void:
	## gerakkan tangan sehingga titik c (ruang tangan) tepat berada di p
	move(i, key, p - Basis(r) * c, r, T, st, arc); A[i].c = c

func follow(i: int, key: String, f: Callable, T := .35, st := "") -> void:
	## f() -> [titik, rotasi, c]; tangan terus menempel pada benda yang bergerak
	if A[i].mo.key != key: var v: Array = f.call(); A[i].mo.set_goal(key, v[0] - Basis(v[1]) * v[2], v[1], T, .10, st)
	A[i].follow = f

func gap(i: int) -> float: return A[i].mo.pos.distance_to(A[i].raw)

func pose(i: int, n, rate := 11.0) -> void: A[i].pose.to(n, rate)
func state(i: int) -> String: return A[i].mo.state

func wrap(i: int, p: Dictionary, open := 0.0, rate := 14.0) -> void:
	## bentuk jari mengikuti ukuran benda
	var c := cap(i, p); pose(i, A[i].fing.solve(c[0], c[1], c[2], open), rate)

func cap(i: int, p: Dictionary) -> Array:
	var d := p.duplicate(); d.r = p.r / sc; if d.has("h"): d.h = p.h / sc
	return Grip.capsule(d, A[i].side)

func contact(i: int, p: Dictionary) -> Vector3: var d := p.duplicate(); d.r = p.r / sc; return Grip.contact(d, A[i].side) * sc
func euler(i: int, v: Vector3) -> Quaternion: return Grip.euler(v, A[i].side)

# ---------- alat ----------
func mount(t: String, i := 0) -> Transform3D:
	var s: float = A[i].side; var e: Vector3 = MOUNT[t]; return Transform3D(Basis(Vector3.UP, deg_to_rad(e.y) * s) * Basis(Vector3.RIGHT, deg_to_rad(e.x)) * Basis(Vector3.BACK, deg_to_rad(e.z) * s), Vector3(-.004 * s, -(HR + .0225 * sc), -.080 * sc))

func grip_handle(i: int, yaw: float, r := HR, open := 0.0) -> void:
	var s: float = A[i].side; var c := Vector3(-.004 * s, -(r + .0225 * sc), -.080 * sc) / sc; var d := Basis(Vector3.UP, deg_to_rad(yaw) * s) * Vector3(0, 0, -1) * .065
	pose(i, A[i].fing.solve(c - d, c + d, r / sc, open), 16.0)

func tip(key: String, p: Vector3, r: Quaternion, T := .3, st := "", arc := .08) -> void: at(0, key, p, r, mount(tool) * TIPS[tool], T, st, arc)

func set_tool_node(t: String, n: Node3D) -> void:
	tool = t; tool_node = n
	if n: _reparent(n, A[0].rig.palm); var tw := create_tween(); tw.tween_property(n, "transform", mount(t), .10)

func release_tool(world: Node3D) -> Node3D:
	var n := tool_node; tool = ""; tool_node = null; if n: _reparent(n, world); n.scale = Vector3.ONE
	return n

func _reparent(n: Node3D, p: Node3D) -> void:
	var g := n.global_transform; if n.get_parent(): n.get_parent().remove_child(n)
	p.add_child(n); n.global_transform = g

# ---------- benda di tangan ----------
func attach(n: Node3D, p: Dictionary) -> void:
	held = n; held_p = p; _reparent(n, A[0].rig.palm); A[0].load = p.g
	# geser halus supaya titik pegang tepat di telapak, orientasi benda dipertahankan
	var tgt := contact(0, p) - n.transform.basis * Vector3(0, p.y, 0); create_tween().tween_property(n, "position", tgt, .12)

func detach(world: Node3D) -> Node3D:
	var n := held; held = null; A[0].load = 0.0; if n: _reparent(n, world)
	return n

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
		"ulekan":
			Mk.put(r, Mk.loft([[Vector3(0, 0, .055), .008, .008], [Vector3(0, 0, .05), .014, .014], [Vector3(0, 0, -.02), .0125, .0125], [Vector3(0, 0, -.06), .019, .019], [Vector3(0, 0, -.08), .017, .017], [Vector3(0, 0, -.088), .006, .006]], 18), Mk.food(Color("4b4a48"), 120, .15, .3))
		"saringan":
			Mk.put(r, Mk.cyl(.005, .005, .17, 10), st, Vector3(0, -.002, -.05), Vector3(90, 0, 0)); Mk.put(r, Mk.lathe([.02, -.03, .045, -.018, .06, .0, .062, .003, .058, .003, .044, -.014, .018, -.026], 28), Mk.steel(.35), Vector3(0, -.006, -.195))
	return r


func tick(dt: float, cam_yaw: float, base: Vector3, pitch: float) -> void:
	clock += dt; var want: Array = [null, null]; var bd := base - bp if bp != Vector3.INF else Vector3.ZERO; bp = base
	for a in A: if a.mo.t < a.mo.T: a.mo.o0 += bd        # titik awal gerakan ikut berjalan bersama tubuh
	for i in 2:
		var a: Dictionary = A[i]
		if a.follow.is_valid(): var v: Array = a.follow.call(); a.raw = v[0] - Basis(v[1]) * v[2]; a.mo.tr = v[1]; a.c = v[2]
		want[i] = a.raw
	body.tick(dt, cam_yaw, base, pitch, want, A[0].rig.U + A[0].rig.F, sc)
	for i in 2:
		var a: Dictionary = A[i]
		# sasaran yang masih jauh didekati bersama tubuh; lengan tidak pernah melar
		var S0 := body.shoulder(base + body.lean, pitch, a.side, sc); var rc: float = (a.rig.U + a.rig.F) * .96
		a.mo.tp = a.raw; a.mo.tick(dt)
		var fp: Vector3 = a.mo.pos - S0; if fp.length() > rc * 1.02: a.mo.pos = S0 + fp.limit_length(rc * 1.02)
		a.sag = lerpf(a.sag, Weight.sag(a.load), 1.0 - exp(-5.0 * dt))
		var W: Vector3 = a.mo.pos - Vector3(0, a.sag, 0); var S := body.shoulder(base + body.lean, pitch, a.side, sc)
		# tulang selangka: bahu maju / naik saat menjangkau
		var d := (W - S).length(); S += (W - S).normalized() * smoothstep(.40, .62, d) * .045 + Vector3(0, .03 * smoothstep(.0, .5, W.y - S.y), 0)
		var yb := Basis(Vector3.UP, body.yaw); var pole := yb * Vector3(a.side * .50, -1.0, .18)
		var g: Dictionary = a.ik.solve(S, W, Basis(a.mo.rot), pole, dt)
		# batas sendi bisa memutar tangan sedikit: koreksi agar titik kontak tetap tepat
		var fx: Vector3 = Basis(a.mo.rot) * a.c - g.wrist.basis * a.c if a.c != Vector3.ZERO else Vector3.ZERO
		a.fix = a.fix.lerp(fx.limit_length(.07), 1.0 - exp(-16.0 * dt)); if a.fix.length() > .001: g = a.ik.solve(S, W + a.fix, Basis(a.mo.rot), pole, 0.0)
		a.pose.press = 1.0 if a.load > 0.0 or (i == 0 and tool != "") else 0.0
		a.rig.apply(g, a.pose.tick(dt, clock))
