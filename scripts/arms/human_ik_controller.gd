extends RefCounted
## HumanIKController: IK dua tulang analitik dengan arah siku (pole) dan batas sendi manusia.
## Sudut putar siku dicari terus-menerus supaya pergelangan tetap dalam rentang alaminya.
const FLEX := 1.22; const DEV := .56; const TW_IN := .35; const TW_OUT := 3.05; const COUNTER := .955
var side := 1.0; var U := .3; var F := .26; var swivel := 0.0; var out := {}
var m := {"flex":0.0,"dev":0.0,"twist":0.0,"elbow":0.0,"stretch":0.0,"err":0.0}   # diagnosa untuk uji

static func along(d: Vector3, x: Vector3) -> Basis:
	var z := -d; var y := z.cross(x).normalized(); return Basis(y.cross(z).normalized(), y, z)

func _eval(S: Vector3, W: Vector3, n: Vector3, p: Vector3, dU: float, hU: float, hb: Basis, al: float) -> Dictionary:
	var q := n.cross(p); var E := S + n * dU + (p * cos(al) + q * sin(al)) * hU
	var ud := (E - S).normalized(); var fd := (W - E).normalized(); var h := ud.cross(fd)
	if h.length() < .02: h = n.cross(p * cos(al) + q * sin(al)) * -1.0
	h = h.normalized(); var fb := along(fd, h); var r := (fb.inverse() * hb).get_rotation_quaternion()
	if r.w < 0.0: r = -r
	var tw := 2.0 * atan2(r.z, r.w); var ctr := -side * 1.35; tw = ctr + wrapf(tw - ctr, -PI, PI)
	var T := Quaternion(Vector3(0, 0, 1), tw); var s := T.inverse() * r
	if s.w < 0.0: s = -s
	var fx := 2.0 * asin(clampf(s.x, -1, 1)); var dv := 2.0 * asin(clampf(s.y, -1, 1)); var tn := -tw * side
	var c := pow(maxf(0.0, absf(fx) - .75), 2.0) * 9.0 + pow(maxf(0.0, absf(dv) - .3), 2.0) * 14.0 + pow(maxf(0.0, tn - 2.6), 2.0) * 6.0 + pow(maxf(0.0, -tn), 2.0) * 9.0 + al * al * .16
	# lengan bawah tidak boleh memotong tepi meja
	var lo := COUNTER + .045; var c0 := c
	if E.z < -.34 and E.y < lo: c += (lo - E.y) * 40.0
	elif E.z > -.34 and W.z < -.36 and W.y > .9: var ye := lerpf(E.y, W.y, (E.z + .35) / maxf(E.z - W.z, .001)); if ye < lo: c += (lo - ye) * 40.0
	return {"c":c,"low":c - c0,"E":E,"ub":along(ud, h),"fb":fb,"tw":tw,"fx":fx,"dv":dv,"h":h}

func solve(S: Vector3, W: Vector3, hb: Basis, pole: Vector3, dt: float) -> Dictionary:
	var v := W - S; var d := v.length(); var mx := (U + F) * .992; m.stretch = maxf(0.0, d - mx)
	d = clampf(d, .15, mx); var n := v.normalized(); W = S + n * d
	var dU := (U * U - F * F + d * d) / (2.0 * d); var hU := sqrt(maxf(U * U - dU * dU, .00001)); var p := (pole - n * pole.dot(n)).normalized()
	var best := {}; var ba := swivel
	for k in [0.0, -.05, .05, -.16, .16, -.4, .4, -.9, .9]:
		var a := clampf(swivel + k, -1.7, 1.7); var e := _eval(S, W, n, p, dU, hU, hb, a); e.c += absf(k) * .05
		if best.is_empty() or e.c < best.c: best = e; ba = a
	var now := _eval(S, W, n, p, dU, hU, hb, swivel); swivel = lerpf(swivel, ba, 1.0 - exp(-(9.0 + minf(now.low * 14.0, 16.0)) * dt)); var r := _eval(S, W, n, p, dU, hU, hb, swivel)
	var fx := _soft(r.fx, FLEX); var dv := _soft(r.dv, DEV); var tn: float = clampf(-r.tw * side, -TW_IN, TW_OUT); var tw := -tn * side
	var T := Quaternion(Vector3(0, 0, 1), tw); var sx := sin(fx * .5); var sy := sin(dv * .5); var sq := Quaternion(sx, sy, 0, sqrt(maxf(0.0, 1.0 - sx * sx - sy * sy)))
	var fb: Basis = r.fb; var wb := fb * Basis(T * sq); var eb: Basis = r.ub; var mid := Basis(eb.get_rotation_quaternion().slerp(fb.get_rotation_quaternion(), .5))
	var E: Vector3 = r.E; var fd := (W - E).normalized()
	out = {"shoulder":Transform3D(eb, S),"upper_arm":Transform3D(eb, S),"elbow":Transform3D(mid, E),"forearm":Transform3D(fb, E),"forearm_twist":Transform3D(fb * Basis(Vector3(0, 0, 1), tw * .6), E + fd * F * .55),"wrist":Transform3D(wb, W)}
	m.flex = fx; m.dev = dv; m.twist = tn; m.elbow = (E - S).angle_to(W - E); m.err = wb.get_rotation_quaternion().angle_to(hb.get_rotation_quaternion())
	return out

func _soft(a: float, l: float) -> float:
	var s := l * .8
	return a if absf(a) < s else signf(a) * (s + (l - s) * (1.0 - exp(-(absf(a) - s) / (l - s))))
