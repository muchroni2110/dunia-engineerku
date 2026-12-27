extends RefCounted
## Simulasi panas satu alat masak (wajan, panci, oven). Deterministik, tanpa angka acak.
## Satuan: gram, derajat Celsius, detik simulasi, Watt.
var kind := "pan"
var level := 0.0            # 0..6 (oven: 0..6 => 0..260 C)
var T := 28.0
var water := 0.0
var oil := 0.0
var batches: Array = []
var stir_age := 999.0
var smoke := 0.0
var smoke_time := 0.0
var boil := 0.0             # 0..1 kekuatan didih
var sizzle := 0.0
var peak_oil := 0.0
var emul := 0.0
var time := 0.0
var had := {}               # semua bahan yang pernah masuk

func _init(k := "pan") -> void: kind = k

func power() -> float:
	return level / 6.0 * {"pan":1560.0,"pot":1950.0,"oven":0.0}[kind]

func solids() -> float:
	var s := 0.0
	for b in batches: if not b.d.k in ["q","l","o","w"]: s += b.g
	return s

func total() -> float:
	var s := water + oil
	for b in batches: s += b.g
	return s

func bath() -> bool: return kind != "oven" and water > maxf(40.0, solids() * 0.12)
func deep() -> bool: return kind != "oven" and oil >= 200.0

func find(id: String) -> Dictionary:
	for b in batches: if b.id == id: return b
	return {}

func add(it: Dictionary) -> void:
	if it.has("mix"):
		for b in it.mix: batches.append(b); had[b.id] = had.get(b.id, 0.0) + b.g
		return
	var d: Dictionary = Db.ing[it.id]
	had[it.id] = had.get(it.id, 0.0) + it.g
	var t0: float = it.get("T", 8.0 if d.st == "f" else 26.0)
	var c := total() * 3.6 + mass_c()
	if d.k in ["w","l"]:
		T = (T * c + t0 * it.g * 4.0) / (c + it.g * 4.0)
	if d.k == "w": water += it.g; return
	if d.k == "o": oil += it.g
	if d.k == "l": water += it.g * d.p / 100.0
	if it.id == "santan": oil += it.g * 0.18
	var g: float = it.g * (1.0 - d.p / 100.0) if d.k == "l" else it.g
	for b in batches:
		if b.id == it.id and b.f == it.f and b.b < 0.2 and b.c < 0.3:
			b.g += g; b.raw += it.g; return
	batches.append({"id":it.id,"f":it.f,"g":g,"raw":it.g,"T":t0,"Tm":t0,"c":0.0,"b":0.0,"m":1.0,"over":0.0,"even":it.get("even",1.0),"d":d,"seed":batches.size()})

func mass_c() -> float: return {"pan":700.0,"pot":900.0,"oven":3000.0}[kind]

func stir() -> void:
	stir_age = 0.0
	if not find("mentega").is_empty(): emul += 0.02 if water > 10.0 and boil < 0.4 and T < 100.5 else 0.004

func thick(b: Dictionary) -> float:
	return minf(Db.THICK.get(b.f, b.d.th), maxf(b.d.th, 1.0)) if b.f != "" else b.d.th

func tau(b: Dictionary) -> float:
	var th := thick(b)
	return maxf(0.9 * th * th, 4.0)

func step(dt: float) -> void:
	while dt > 0.0:
		var h := minf(dt, 1.0)
		_sub(h); dt -= h

func _sub(dt: float) -> void:
	time += dt; stir_age += dt
	sizzle = 0.0
	if kind == "oven":
		T += ((28.0 + level / 6.0 * 232.0) - T) * dt / 170.0
	else:
		var cv := mass_c() + water * 4.18 + oil * 2.1
		var loss := (4.5 if kind == "pan" else 4.0) * (T - 28.0)
		T += (power() - loss) * dt / cv
	var wet := bath(); var dp := deep()
	var cap := 35.0
	if wet or dp: cap = 170.0
	elif kind == "oven": cap = 60.0
	elif stir_age < 25.0: cap = 48.0
	var ks := 0.0
	for b in batches: if b.d.th > 0.0: ks += b.g * 3.5 / tau(b)
	var sc := minf(1.0, cap / maxf(ks, 0.01))
	var cv2 := mass_c() + water * 4.18 + oil * 2.1
	for b in batches:
		var d: Dictionary = b.d
		if d.th > 0.0:
			var lim = 101.0 + (1.0 - b.m) * 60.0
			var dT: float = (minf(T, lim) - b.T) * minf(sc * dt / tau(b), 0.9)
			b.T += dT
			if kind != "oven": T -= dT * b.g * 3.5 / cv2
			b.Tm = maxf(b.Tm, b.T)
			if not wet and T > 100.0:
				var ev: float = minf(b.g * 0.0009 * (T - 100.0) / 60.0 * dt * minf(1.0, 60.0 / b.g + 0.35), b.g * 0.6 * b.m)
				b.m = maxf(0.0, b.m - ev / (b.g * 0.6))
				if kind != "oven": T -= ev * 2257.0 / cv2
				sizzle += b.g * b.m
		else: b.T = T
		_react(b, dt, wet, dp)
	if water > 0.0 and T > 100.0 and kind != "oven":
		var c3 := mass_c() + water * 4.18 + oil * 2.1
		var ev2 := (T - 100.0) * c3 / 2257.0
		boil = lerpf(boil, clampf(ev2 / dt / 0.55, 0.0, 1.0), 0.15)
		water = maxf(0.0, water - ev2); T = 100.0
	else: boil = lerpf(boil, 0.0, 0.1)
	sizzle = clampf(sizzle / 120.0 * clampf((T - 100.0) / 60.0, 0.0, 1.0), 0.0, 1.0)
	if oil > 5.0 and not wet:
		peak_oil = maxf(peak_oil, T)
		if T > 225.0: smoke_time += dt
	smoke = clampf((T - 215.0) / 50.0, 0.0, 1.0) if oil > 5.0 or batches.size() > 0 else 0.0
	for b in batches: if b.b > 1.7: smoke = maxf(smoke, 0.5)

func _react(b: Dictionary, dt: float, wet: bool, dp: bool) -> void:
	var d: Dictionary = b.d
	match d.k:
		"p":
			b.c = maxf(b.c, clampf((b.Tm - 35.0) / (d.p - 35.0), 0.0, 1.0))
			if b.T > d.p + 14.0: b.over += dt / (1400.0 if b.id in ["sapi","paha"] else 620.0)
		"a","v","r","s":
			if d.p > 0.0 and b.T > 60.0:
				var ok := true
				if d.k == "s" and kind != "oven": ok = water > 0.0 or b.c > 0.5
				if ok:
					var dc: float = dt / d.p * pow(2.0, (minf(b.T, 125.0) - 100.0) / (20.0 if d.k in ["a","r"] else 10.0))
					b.c += dc
					if d.k == "s" and kind != "oven" and b.c < 1.2: water = maxf(0.0, water - dc * b.raw * 1.05)
	if wet or d.br <= 0.0 or d.k in ["o","w","q"]: return
	var ts: float = T - (15.0 if dp else 25.0) * b.m
	if kind == "oven": ts = 100.0 + (T - 100.0) * 0.42 - 10.0 * b.m
	if ts < 100.0: return
	var face := 0.8 if dp or kind == "oven" else (0.6 if stir_age < 30.0 else 1.25)
	b.b += dt / 300.0 * pow(2.0, (minf(ts, 260.0) - 150.0) / 14.0) * d.br * face

static func state(b: Dictionary) -> String:
	if b.b > 1.8: return "Gosong"
	if b.d.k in ["q","l","o","w"]: return ""
	if b.d.p <= 0.0: return "Siap"
	if b.over > 1.0 or (b.d.k in ["v","s"] and b.c > 2.6): return "Terlalu matang"
	if b.c >= 1.0: return "Matang"
	if b.c > 0.55: return "Setengah matang"
	if b.c > 0.12: return "Mulai matang"
	return "Mentah"

func take_solids() -> Dictionary:
	## Saringan: angkat semua bahan padat, cairan dan bumbu larut tertinggal.
	var out: Array = []; var keep: Array = []
	for b in batches:
		if b.d.k in ["q","l","o","w"]: keep.append(b)
		else: out.append(b)
	batches = keep
	return {"mix":out} if out.size() > 0 else {}

func take_all() -> Dictionary:
	var r := {"mix":batches.duplicate(),"water":water,"oil":oil}
	batches = []; water = 0.0; oil = 0.0
	return r

func clear() -> void:
	batches = []; water = 0.0; oil = 0.0; had = {}; emul = 0.0; smoke_time = 0.0; peak_oil = 0.0; T = minf(T, 60.0)

static func taste_of(bs: Array, extra: float) -> Array:
	var t := [0.0,0.0,0.0,0.0,0.0]; var m := extra
	for b in bs:
		m += b.g
		for i in 5: t[i] += b.d.tv[i] * b.raw / 100.0
	for i in 5: t[i] = t[i] / maxf(m, 1.0) * 100.0
	return t
