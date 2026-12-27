extends Node
## AudioManager: pustaka audio dapur (assets/sfx, dari Real_Cooking_Simulator_Audio_Library_v1) + beberapa bunyi UI sintetis.
## Bunyi hanya dipicu kejadian nyata (bilah menyentuh talenan, cairan mengalir, api menyala). Tanpa musik.
const BUS := {"Kitchen_Ambience":0.0, "Water":-3.0, "Preparation":0.0, "Cooking":-2.0, "Equipment":-2.0, "UI":-3.0}
const ROUTE := {"chop_carrot":"Preparation","chop_onion":"Preparation","chop_chili":"Preparation","chop_garlic":"Preparation","chop_meat":"Preparation","mince":"Preparation","peel":"Preparation","knife":"Equipment","spatula":"Cooking","pan_set":"Equipment","plate_set":"Equipment","plating":"Equipment","rice":"Preparation","fridge":"Equipment","drawer":"Equipment","ignite":"Cooking","steam":"Cooking","sizzle":"Cooking","saute":"Cooking","boil":"Cooking","faucet":"Water","rinse":"Water","splash":"Water","pour_pot":"Water","pour_sauce":"Water","grind":"Preparation","crack":"Preparation","put":"Preparation"}
const SYNTH := {"grind":.22,"click":.03,"put":.12,"ding":.5,"crack":.12}      # tidak ada di pustaka audio: tetap disintesis
## bahan potong -> karakter bunyi
const CHOP := {"b_putih":"garlic","b_merah":"onion","b_bombay":"onion","kol":"onion","paprika_segar":"onion","tomat":"onion","brokoli":"onion","kembang_kol":"onion","jamur":"onion","stroberi":"onion","alpukat":"onion","pisang":"onion","tahu":"onion","jeruk":"onion","jeruk_nipis":"onion","lemon":"onion","cabai":"chili","cabai_rawit":"chili","daun_bawang":"chili","serai":"chili","timun":"chili"}
const SOFT := ["tomat","pisang","tahu","stroberi","alpukat","jamur"]
const SR := 22050
var idx := {}; var _s := {}; var _loops := {}; var _p3: Array = []; var _pu: Array = []; var _last := {}; var _when := {}; var log_on := false; var history: Array = []

func _ready() -> void:
	for b in BUS:
		if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), BUS[b])
	idx = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sfx/index.json")); log_on = OS.has_environment("SFXLOG")
	for i in 7: var p := AudioStreamPlayer3D.new(); p.unit_size = 1.6; p.max_distance = 12.0; p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.panning_strength = .55; add_child(p); _p3.append(p)
	for i in 3: var q := AudioStreamPlayer.new(); q.bus = "UI"; add_child(q); _pu.append(q)

func _stream(n: String, looped := false) -> AudioStream:
	if not _s.has(n):
		if SYNTH.has(n): _s[n] = _gen(n)
		else: var o := AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/sfx/%s.ogg" % n)); o.loop = looped; _s[n] = o
	return _s[n]

func play(n: String, vol := 1.0, pos = null) -> void:
	## sekali bunyi; variasi berganti, tidak pernah mengulang yang sama dua kali berturut-turut
	var now := Time.get_ticks_msec()
	if now - _when.get(n, -999) < 45: return      # cegah tumpang tindih bunyi yang sama
	_when[n] = now; var f := n
	if idx.has(n) and idx[n] > 0: var c := int(idx[n]); var k: int = (int(_last.get(n, -1)) + 1 + (randi() % maxi(c - 1, 1) if c > 2 else 0)) % c; _last[n] = k; f = "%s_%d" % [n, k]
	if log_on: history.append(n)
	var db := linear_to_db(maxf(vol * G.s.vol, .0001)); var pt := randf_range(.97, 1.03)
	if pos is Vector3: var p: AudioStreamPlayer3D = _p3.pop_front(); _p3.append(p); p.stream = _stream(f); p.bus = ROUTE.get(n, "Preparation"); p.position = pos; p.volume_db = db + 3.0; p.pitch_scale = pt; p.play()
	else: var q: AudioStreamPlayer = _pu.pop_front(); _pu.append(q); q.stream = _stream(f); q.bus = ROUTE.get(n, "UI"); q.volume_db = db; q.pitch_scale = pt; q.play()

func chop(id: String, f: String, pos: Vector3) -> void:
	## dipanggil hanya saat bilah menyentuh talenan
	var meat: bool = Db.ing[id].cat in ["Daging", "Makanan laut"]; var n: String = "mince" if f == "c" or Db.ing[id].shape in ["greens"] or id in ["basil", "daun_ketumbar"] else ("chop_meat" if meat else "chop_" + CHOP.get(id, "carrot")); play(n, .5 if id in SOFT else .85, pos)

func loop(n: String, vol: float, pos = null, pitch := 1.0) -> void:
	## sasaran volume; naik-turun halus di _process supaya tidak ada bunyi "klik"
	if not _loops.has(n):
		if vol < .02: return
		var p := AudioStreamPlayer3D.new(); p.unit_size = 1.6; p.max_distance = 12.0; p.panning_strength = .55; p.bus = ROUTE.get(n, "Cooking"); add_child(p); p.stream = _stream(n, true); _loops[n] = {"p":p, "v":0.0, "t":0.0}; if log_on: history.append(n)
	var L: Dictionary = _loops[n]; L.t = vol
	if pos is Vector3: L.p.position = pos
	L.p.pitch_scale = lerpf(L.p.pitch_scale, pitch, .2)

func _process(dt: float) -> void:
	for n in _loops:
		var L: Dictionary = _loops[n]; L.v = move_toward(L.v, L.t, dt * (4.0 if L.t > L.v else 3.0))
		if L.v < .004:
			if L.p.playing: L.p.stop()
			continue
		L.p.volume_db = linear_to_db(maxf(L.v * G.s.vol, .0001)) + 3.0
		if not L.p.playing: L.p.play()

func quiet() -> void: for k in _loops: _loops[k].t = 0.0

func _gen(n: String) -> AudioStreamWAV:
	var L: float = SYNTH[n]; var N := int(SR * L); var d := PackedByteArray(); d.resize(N * 2); var rng := RandomNumberGenerator.new(); rng.seed = 7; var lp := 0.0
	for i in N:
		var t := float(i) / SR; var w := rng.randf_range(-1, 1); var x := 0.0
		match n:
			"grind": lp += (w - lp) * .18; x = lp * sin(PI * t / L) * 1.6
			"click": lp += (w - lp) * .4; x = lp * exp(-t * 200) * .7
			"put": x = sin(TAU * 130 * t) * exp(-t * 38) * .6 + w * exp(-t * 90) * .25
			"ding": x = (sin(TAU * 1320 * t) + .5 * sin(TAU * 2640 * t)) * exp(-t * 9) * .22
			"crack": x = w * (exp(-t * 90) + (.7 * exp(-(t - .04) * 120) if t > .04 else 0.0)) * .5
		d.encode_s16(i * 2, int(clampf(x, -1, 1) * 30000))
	var a := AudioStreamWAV.new(); a.format = AudioStreamWAV.FORMAT_16_BITS; a.mix_rate = SR; a.data = d; return a
