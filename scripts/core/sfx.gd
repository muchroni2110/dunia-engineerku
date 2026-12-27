extends Node
## AudioManager: semua suara dapur disintesis (tanpa musik).
var _s := {}
var _loops := {}
var _pool: Array = []
const SR := 22050

func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new(); add_child(p); _pool.append(p)

func _gen(n: String) -> AudioStreamWAV:
	var L := {"chop":.09,"grind":.22,"click":.03,"put":.12,"ding":.5,"door":.22,"pour":.7,"plate":.25,"crack":.12,"sizzle":1.6,"boil":1.8,"water":1.2}[n] as float
	var N := int(SR * L); var d := PackedByteArray(); d.resize(N * 2)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var lp := 0.0; var hp := 0.0; var lp2 := 0.0; var pop := 0.0; var ph := 0.0; var pf := 400.0; var loop := n in ["sizzle","boil","water"]
	for i in N:
		var t := float(i) / SR; var w := rng.randf_range(-1, 1); var x := 0.0
		match n:
			"chop": lp += (w - lp) * .5; x = lp * exp(-t * 70) * .9 + sin(TAU * 170 * t) * exp(-t * 45) * .6
			"grind": lp += (w - lp) * .18; x = lp * sin(PI * t / L) * 1.6
			"click": lp += (w - lp) * .4; x = lp * exp(-t * 200) * .7
			"put": x = sin(TAU * 130 * t) * exp(-t * 38) * .6 + w * exp(-t * 90) * .25
			"ding": x = (sin(TAU * 1320 * t) + .5 * sin(TAU * 2640 * t)) * exp(-t * 9) * .22
			"door": lp += (w - lp) * .06; x = lp * exp(-t * 14) * 2.6
			"plate": x = (sin(TAU * 2100 * t) * .5 + sin(TAU * 3370 * t) * .35) * exp(-t * 26) * .4 + w * exp(-t * 140) * .2
			"crack": x = w * (exp(-t * 90) + (.7 * exp(-(t - .04) * 120) if t > .04 else 0.0)) * .5
			"pour", "water": lp += (w - lp) * .35; hp += (lp - hp) * .05; lp2 += ((lp - hp) - lp2) * .5; x = lp2 * (1.5 + .4 * sin(t * 40.0)) * (sin(PI * t / L) if n == "pour" else .8)
			"sizzle":
				hp += (w - hp) * .45; if rng.randf() < .0016: pop = 1.0
				pop *= .985; x = (w - hp) * (.30 + pop * .8)
			"boil":
				if rng.randf() < .0011: pop = 1.0; pf = rng.randf_range(180, 520); ph = 0
				pop *= .9975; pf *= 1.00012; ph += TAU * pf / SR; lp += (w - lp) * .04; x = sin(ph) * pop * .38 + lp * .9
		if loop: x *= minf(1.0, minf(t, L - t) * 60.0 + .55)
		d.encode_s16(i * 2, int(clampf(x, -1, 1) * 30000))
	var a := AudioStreamWAV.new(); a.format = AudioStreamWAV.FORMAT_16_BITS; a.mix_rate = SR; a.data = d
	if loop: a.loop_mode = AudioStreamWAV.LOOP_FORWARD; a.loop_end = N
	return a

func play(n: String, vol := 1.0) -> void:
	if not _s.has(n): _s[n] = _gen(n)
	var p: AudioStreamPlayer = _pool.pop_front(); _pool.append(p)
	p.stream = _s[n]; p.volume_db = linear_to_db(maxf(vol * G.s.vol, .0001)); p.pitch_scale = randf_range(.94, 1.06); p.play()

func loop(n: String, vol: float) -> void:
	vol *= G.s.vol
	if vol < .02 and not _loops.has(n): return
	if not _loops.has(n):
		var p := AudioStreamPlayer.new(); add_child(p); p.stream = _gen(n); _loops[n] = p
	var q: AudioStreamPlayer = _loops[n]
	if vol < .02:
		if q.playing: q.stop()
		return
	q.volume_db = linear_to_db(vol)
	if not q.playing: q.play()

func quiet() -> void:
	for k in _loops: _loops[k].stop()
