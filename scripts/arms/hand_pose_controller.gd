extends RefCounted
## HandPoseController: pustaka pose dan campuran per jari (tiap jari mulai sedikit berbeda waktu).
const POSE := {
	"idle":[[.22,.30,.18,0.0],[.28,.36,.2,0.0],[.34,.42,.22,0.0],[.40,.46,.24,0.0],[.08,.18,.16,.12,.05]],
	"open":[[.05,.16,.08,.06],[.06,.18,.08,.02],[.08,.2,.1,-.03],[.1,.22,.1,-.08],[.0,.08,.05,.05,-.2]],
	"flat":[[.08,.10,.05,0.0],[.08,.10,.05,0.0],[.10,.12,.05,0.0],[.12,.14,.06,0.0],[.05,.15,.1,.15,.1]],
	"fist":[[1.3,1.6,.9,0.0],[1.35,1.6,.9,0.0],[1.4,1.6,.9,0.0],[1.4,1.6,.9,0.0],[.3,.6,.8,.7,.3]],
	"claw":[[.62,1.25,.55,0.0],[.58,1.3,.6,0.0],[.66,1.3,.6,0.0],[.75,1.3,.6,0.0],[.15,.45,.5,.55,.35]],
	"pinch":[[.75,.75,.35,0.0],[.8,.85,.4,0.0],[.6,.7,.3,0.0],[.5,.6,.3,0.0],[.2,.45,.45,.75,.2]],
	"cup":[[.35,.5,.3,.03],[.35,.5,.3,.01],[.38,.52,.3,-.02],[.42,.55,.3,-.05],[.1,.3,.25,.45,.0]]}
var cur: Array; var want: Array; var rate := 11.0; var seed_ := 0.0; var press := 0.0

func _init(s: float) -> void: cur = POSE.idle.duplicate(true); want = POSE.idle; seed_ = s

func to(p, r := 11.0) -> void: want = POSE[p] if p is String else p; rate = r

func tick(dt: float, t: float) -> Array:
	var o: Array = []
	for f in 5:
		var k := 1.0 - exp(-rate * [1.12, 1.0, .9, .8, 1.05][f] * dt); var row: Array = []
		for j in cur[f].size():
			cur[f][j] = lerpf(cur[f][j], want[f][j], k)
			var w: float = .012 * sin(t * (1.1 + f * .23) + f * 1.9 + seed_ * 3.0) if j < 3 else 0.0   # penyesuaian kecil jari
			row.append(cur[f][j] + w * (1.0 - press))
		o.append(row)
	return o
