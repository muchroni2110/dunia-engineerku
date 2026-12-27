extends RefCounted
## ArmMotionController: gerak tangan minimum-jerk (percepatan & perlambatan alami),
## lintasan melengkung, ancang-ancang, pergelangan menyusul, dan mesin status gerak.
const STATES := ["Idle","Reach","Approach","Grab","Hold","Lift","Move","Rotate","Place","Release","Chop","Slice","Peel","Wash","Stir","Pour","Scrape","Flip","Transfer","Clean","Return"]
var state := "Idle"; var key := ""; var pos := Vector3.ZERO; var rot := Quaternion.IDENTITY; var vel := Vector3.ZERO
var tp := Vector3.ZERO; var tr := Quaternion.IDENTITY; var tv := Vector3.ZERO
var o0 := Vector3.ZERO; var ov := Vector3.ZERO; var r0 := Quaternion.IDENTITY; var t := 1.0; var T := 1.0; var lift := 0.0; var dir := Vector3.ZERO; var len_ := 0.0; var sway := 0.0
var peak := 0.0; var amax := 0.0; var pv := Vector3.ZERO; var snap := 0.0

func set_goal(k: String, p: Vector3, r: Quaternion, dur := .4, arc := .12, st := "") -> void:
	## kunci baru = gerakan baru dari posisi & kecepatan sekarang; kunci sama = target diikuti
	if k != key:
		key = k; o0 = pos - p; ov = vel; r0 = (r.inverse() * rot).normalized(); if r0.w < 0.0: r0 = -r0
		t = 0.0; len_ = o0.length(); T = maxf(dur, maxf(.05, 1.875 * len_ / 3.3)); ov = ov.limit_length(1.6); lift = arc * len_; dir = o0.normalized() if len_ > .001 else Vector3.ZERO; tp = p
	if st != "": state = st
	tp = p; tr = r

static func mj(x: float) -> float: x = clampf(x, 0, 1); return x * x * x * (10.0 - 15.0 * x + 6.0 * x * x)

func tick(dt: float) -> void:
	if dt <= 0.0: return
	t += dt; var x := clampf(t / T, 0, 1); var s := mj(x); var u := 1.0 - x
	# sisa offset: kuintik yang meneruskan kecepatan awal
	var off := o0 * (1.0 - s) + ov * T * x * u * u * u * (1.0 + 3.0 * x)
	off.y += lift * sin(PI * s) * (1.0 - .3 * s)
	if len_ > .12: off += dir * .012 * sin(PI * clampf(x / .22, 0, 1)) * (1.0 - x)       # ancang-ancang kecil ke arah berlawanan
	var np := tp + off; var nv := (np - pos) / dt; var a := (nv - vel).length() / dt
	snap = maxf(snap, (np - pos).length()); amax = a; peak = maxf(peak, nv.length()); vel = vel.lerp(nv, .6); pos = np
	var sr := mj((t - T * .10) / (T * .98)); rot = (tr * r0.slerp(Quaternion.IDENTITY, sr)).normalized()   # rotasi menyusul posisi
	var after := t - T
	if after > 0.0 and after < .5 and len_ > .10: rot = (rot * Quaternion(Vector3(1, 0, 0), .045 * minf(len_ * 2.0, 1.0) * exp(-after * 9.0) * sin(after * 19.0))).normalized()

func done() -> bool: return t >= T
